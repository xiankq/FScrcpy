import Cocoa
import FlutterMacOS
import UniformTypeIdentifiers

/// 把手机上的文件拖到访达等应用。文件先以承诺的形式交出去，放下后才由 Dart 写到目标位置。
final class DesktopDragOut: NSObject, NSDraggingSource {
  private static let iconSize: CGFloat = 64

  private weak var mainWindow: NSWindow?
  private let channel: FlutterMethodChannel
  private var pressMonitor: Any?
  /// 鼠标按住期间最近一次的事件。Dart 的请求晚于事件到达，拖放会话又必须由鼠标事件发起。
  private var press: NSEvent?
  private var session: String?

  init(mainWindow: NSWindow, messenger: FlutterBinaryMessenger) {
    self.mainWindow = mainWindow
    channel = FlutterMethodChannel(
      name: "com.fscrcpy.app/desktop_drag_out", binaryMessenger: messenger)
    super.init()
    pressMonitor = NSEvent.addLocalMonitorForEvents(
      matching: [.leftMouseDown, .leftMouseDragged, .leftMouseUp]
    ) { [weak self] event in
      self?.press = event.type == .leftMouseUp ? nil : event
      return event
    }
    channel.setMethodCallHandler { [weak self] call, result in
      guard let self, call.method == "start" else {
        result(FlutterMethodNotImplemented)
        return
      }
      guard let arguments = call.arguments as? [String: Any],
        let address = arguments["window"] as? Int,
        let id = arguments["id"] as? String,
        let name = arguments["name"] as? String,
        let directory = arguments["directory"] as? Bool
      else {
        result(FlutterError(code: "bad_args", message: "Invalid drag item", details: nil))
        return
      }
      let window = address == 0 ? self.mainWindow : NSApp.window(at: address)
      result(self.start(from: window, id: id, name: name, directory: directory))
    }
  }

  deinit {
    channel.setMethodCallHandler(nil)
    if let pressMonitor { NSEvent.removeMonitor(pressMonitor) }
  }

  /// 请求到达前鼠标已经松开时返回假，不开始拖放。
  private func start(from window: NSWindow?, id: String, name: String, directory: Bool) -> Bool {
    guard let window, let press, press.window === window,
      let controller = window.contentViewController
    else { return false }
    let view = controller.view
    let type =
      directory
      ? UTType.folder : UTType(filenameExtension: (name as NSString).pathExtension) ?? .data
    let file = PromisedFile(id: id, name: name, channel: channel)
    let provider = NSFilePromiseProvider(fileType: type.identifier, delegate: file)
    // 目标应用在拖放结束后才来取文件，而 delegate 是弱引用；让剪贴板持有的 provider 留住它。
    provider.userInfo = file
    let item = NSDraggingItem(pasteboardWriter: provider)
    let point = view.convert(press.locationInWindow, from: nil)
    item.setDraggingFrame(
      NSRect(
        x: point.x - Self.iconSize / 2, y: point.y - Self.iconSize / 2,
        width: Self.iconSize, height: Self.iconSize),
      contents: NSWorkspace.shared.icon(for: type))
    view.beginDraggingSession(with: [item], event: press, source: self)
    session = id
    self.press = nil
    // 拖放会话接管鼠标后 Flutter 收不到松开事件，会一直当作按住；补一次松开结束这次按下。
    if let release = NSEvent.mouseEvent(
      with: .leftMouseUp, location: press.locationInWindow, modifierFlags: press.modifierFlags,
      timestamp: ProcessInfo.processInfo.systemUptime, windowNumber: press.windowNumber,
      context: nil, eventNumber: press.eventNumber, clickCount: 1, pressure: 0)
    {
      controller.mouseUp(with: release)
    }
    return true
  }

  func draggingSession(
    _ session: NSDraggingSession, sourceOperationMaskFor context: NSDraggingContext
  ) -> NSDragOperation {
    context == .outsideApplication ? .copy : []
  }

  func draggingSession(
    _ session: NSDraggingSession, endedAt screenPoint: NSPoint, operation: NSDragOperation
  ) {
    guard let id = self.session else { return }
    self.session = nil
    channel.invokeMethod("end", arguments: ["id": id, "accepted": !operation.isEmpty])
  }
}

private final class PromisedFile: NSObject, NSFilePromiseProviderDelegate {
  private let id: String
  private let name: String
  private let channel: FlutterMethodChannel

  init(id: String, name: String, channel: FlutterMethodChannel) {
    self.id = id
    self.name = name
    self.channel = channel
  }

  func filePromiseProvider(
    _ filePromiseProvider: NSFilePromiseProvider, fileNameForType fileType: String
  ) -> String {
    name
  }

  // 平台通道只能在主线程调用。
  func operationQueue(for filePromiseProvider: NSFilePromiseProvider) -> OperationQueue { .main }

  func filePromiseProvider(
    _ filePromiseProvider: NSFilePromiseProvider, writePromiseTo url: URL,
    completionHandler: @escaping (Error?) -> Void
  ) {
    channel.invokeMethod("write", arguments: ["id": id, "path": url.path]) { reply in
      guard let reply else {
        completionHandler(nil)
        return
      }
      completionHandler(
        CocoaError(
          .fileWriteUnknown,
          userInfo: [
            NSURLErrorKey: url,
            NSLocalizedFailureReasonErrorKey: (reply as? FlutterError)?.message ?? "",
          ]))
    }
  }
}
