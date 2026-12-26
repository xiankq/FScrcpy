#include "desktop_drop.h"

#include <commctrl.h>
#include <flutter/method_result_functions.h>
#include <flutter/standard_method_codec.h>
#include <ole2.h>
#include <shellapi.h>
#include <shlobj.h>
#include <wrl/client.h>

#include <optional>
#include <string>
#include <utility>
#include <vector>

#include "utils.h"

namespace {

using Channel = flutter::MethodChannel<flutter::EncodableValue>;
using Value = flutter::EncodableValue;
using Microsoft::WRL::ComPtr;
constexpr UINT_PTR kDropSubclass = 4;

FORMATETC FileFormat() {
  return {CF_HDROP, nullptr, DVASPECT_CONTENT, -1, TYMED_HGLOBAL};
}

std::vector<std::string> ReadPaths(IDataObject* data) {
  std::vector<std::string> paths;
  FORMATETC format = FileFormat();
  STGMEDIUM medium{};
  if (FAILED(data->GetData(&format, &medium))) return paths;
  const HDROP files = static_cast<HDROP>(medium.hGlobal);
  const UINT count = DragQueryFileW(files, 0xFFFFFFFF, nullptr, 0);
  for (UINT i = 0; i < count; i++) {
    std::wstring path(DragQueryFileW(files, i, nullptr, 0), L'\0');
    DragQueryFileW(files, i, path.data(), static_cast<UINT>(path.size() + 1));
    // 文件名含无效 UTF-16 时转换结果为空，Dart 也无法用它打开文件。
    std::string utf8 = Utf8FromUtf16(path.c_str());
    if (!utf8.empty()) paths.push_back(std::move(utf8));
  }
  ReleaseStgMedium(&medium);
  return paths;
}

class FileDropTarget final : public IDropTarget {
 public:
  FileDropTarget(HWND window, int64_t id, std::shared_ptr<Channel> channel)
      : window_(window), id_(id), channel_(std::move(channel)) {
    // 由系统画出被拖文件的缩略图；创建失败时只是没有缩略图。
    CoCreateInstance(CLSID_DragDropHelper, nullptr, CLSCTX_INPROC_SERVER,
                     IID_PPV_ARGS(&image_));
  }

  IFACEMETHODIMP QueryInterface(REFIID iid, void** object) override {
    if (iid != IID_IUnknown && iid != IID_IDropTarget) {
      *object = nullptr;
      return E_NOINTERFACE;
    }
    *object = static_cast<IDropTarget*>(this);
    AddRef();
    return S_OK;
  }
  IFACEMETHODIMP_(ULONG) AddRef() override { return ++references_; }
  IFACEMETHODIMP_(ULONG) Release() override {
    const ULONG references = --references_;
    if (references == 0) delete this;
    return references;
  }

  IFACEMETHODIMP DragEnter(IDataObject* data, DWORD, POINTL point,
                           DWORD* effect) override {
    FORMATETC format = FileFormat();
    has_files_ = data->QueryGetData(&format) == S_OK;
    Hover(point, effect);
    POINT screen{point.x, point.y};
    if (image_) image_->DragEnter(window_, data, &screen, *effect);
    return S_OK;
  }

  IFACEMETHODIMP DragOver(DWORD, POINTL point, DWORD* effect) override {
    Hover(point, effect);
    POINT screen{point.x, point.y};
    if (image_) image_->DragOver(&screen, *effect);
    return S_OK;
  }

  IFACEMETHODIMP DragLeave() override {
    if (image_) image_->DragLeave();
    Leave();
    return S_OK;
  }

  IFACEMETHODIMP Drop(IDataObject* data, DWORD, POINTL point,
                      DWORD* effect) override {
    const bool accepted = accepted_ && (*effect & DROPEFFECT_COPY) != 0;
    *effect = accepted ? DROPEFFECT_COPY : DROPEFFECT_NONE;
    POINT screen{point.x, point.y};
    if (image_) image_->Drop(data, &screen, *effect);
    flutter::EncodableList paths;
    if (accepted) {
      for (auto& path : ReadPaths(data)) paths.emplace_back(std::move(path));
    }
    if (paths.empty()) {
      *effect = DROPEFFECT_NONE;
      Leave();
      return S_OK;
    }
    auto arguments = Arguments(ToClient(point));
    arguments[Value("paths")] = Value(std::move(paths));
    position_.reset();
    accepted_ = false;
    channel_->InvokeMethod("drop",
                           std::make_unique<Value>(std::move(arguments)));
    return S_OK;
  }

 private:
  ~FileDropTarget() = default;

  // Flutter 视图铺满客户区，客户区坐标就是它的物理像素坐标。
  POINT ToClient(POINTL point) const {
    POINT client{point.x, point.y};
    ScreenToClient(window_, &client);
    return client;
  }

  flutter::EncodableMap Arguments(POINT client) const {
    const double scale =
        static_cast<double>(GetDpiForWindow(window_)) / USER_DEFAULT_SCREEN_DPI;
    return {{Value("window"), Value(id_)},
            {Value("x"), Value(client.x / scale)},
            {Value("y"), Value(client.y / scale)}};
  }

  void Hover(POINTL point, DWORD* effect) {
    if (!has_files_) {
      *effect = DROPEFFECT_NONE;
      return;
    }
    const POINT client = ToClient(point);
    if (!position_ || position_->x != client.x || position_->y != client.y) {
      position_ = client;
      // 答复到达时窗口可能已销毁，回调自己持有一份引用。
      channel_->InvokeMethod(
          "over", std::make_unique<Value>(Arguments(client)),
          std::make_unique<flutter::MethodResultFunctions<Value>>(
              [self = ComPtr<FileDropTarget>(this)](const Value* answer) {
                if (!self->position_) return;
                const auto* accepted =
                    answer ? std::get_if<bool>(answer) : nullptr;
                self->accepted_ = accepted && *accepted;
              },
              nullptr, nullptr));
    }
    // 系统要求当场给出结果，用 Dart 最近一次的答复；答复到达后的下一次回调就会更新光标。
    *effect = accepted_ ? (*effect & DROPEFFECT_COPY) : DROPEFFECT_NONE;
  }

  void Leave() {
    if (!position_) return;
    position_.reset();
    accepted_ = false;
    channel_->InvokeMethod(
        "leave", std::make_unique<Value>(flutter::EncodableMap{
                     {Value("window"), Value(id_)}}));
  }

  const HWND window_;
  const int64_t id_;
  const std::shared_ptr<Channel> channel_;
  ComPtr<IDropTargetHelper> image_;
  ULONG references_ = 1;
  bool has_files_ = false;
  bool accepted_ = false;
  // 上次报给 Dart 的客户区位置；没有文件停在窗口上时为空。
  std::optional<POINT> position_;
};

LRESULT CALLBACK DropProc(HWND window, UINT message, WPARAM wparam,
                          LPARAM lparam, UINT_PTR id, DWORD_PTR) {
  if (message == WM_DESTROY) {
    RevokeDragDrop(window);
    RemoveWindowSubclass(window, DropProc, id);
  }
  return DefSubclassProc(window, message, wparam, lparam);
}

std::optional<int64_t> WindowArgument(const Value* arguments) {
  const auto* map =
      arguments ? std::get_if<flutter::EncodableMap>(arguments) : nullptr;
  if (!map) return std::nullopt;
  const auto window = map->find(Value("window"));
  if (window == map->end()) return std::nullopt;
  return window->second.TryGetLongValue();
}

// OLE 从鼠标下的子窗口往上找登记过的窗口，登记顶层窗口即可覆盖 Flutter 视图。
HRESULT RegisterWindow(HWND window, int64_t id,
                       const std::shared_ptr<Channel>& channel) {
  ComPtr<IDropTarget> target;
  target.Attach(new FileDropTarget(window, id, channel));
  const HRESULT result = RegisterDragDrop(window, target.Get());
  if (SUCCEEDED(result)) SetWindowSubclass(window, DropProc, kDropSubclass, 0);
  return result;
}

}  // namespace

DesktopDrop::DesktopDrop(flutter::BinaryMessenger* messenger, HWND main_window)
    : channel_(std::make_shared<Channel>(
          messenger, "com.fscrcpy.app/desktop_drop",
          &flutter::StandardMethodCodec::GetInstance())) {
  RegisterWindow(main_window, 0, channel_);
  channel_->SetMethodCallHandler([this](const auto& call, auto result) {
    if (call.method_name() != "register") {
      result->NotImplemented();
      return;
    }
    const auto id = WindowArgument(call.arguments());
    if (!id) {
      result->Error("bad_args", "Missing window");
      return;
    }
    const HRESULT registered =
        RegisterWindow(reinterpret_cast<HWND>(*id), *id, channel_);
    // 重复登记不起作用；请求到达前窗口也可能已经关闭。
    if (SUCCEEDED(registered) || registered == DRAGDROP_E_ALREADYREGISTERED ||
        registered == DRAGDROP_E_INVALIDHWND) {
      result->Success();
    } else {
      result->Error("register_failed", "RegisterDragDrop failed",
                    Value(static_cast<int64_t>(registered)));
    }
  });
}

DesktopDrop::~DesktopDrop() { channel_->SetMethodCallHandler(nullptr); }
