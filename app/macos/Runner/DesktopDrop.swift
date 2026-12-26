import Cocoa
import FlutterMacOS

extension NSApplication {
  /// 按地址找 Dart 登记的窗口。请求到达时窗口可能已经关闭，所以只与现有窗口比对，不直接解引用。
  func window(at address: Int) -> NSWindow? {
    windows.first { Int(bitPattern: Unmanaged.passUnretained($0).toOpaque()) == address }
  }
}

/// 接收从访达等应用拖进窗口的本地文件和文件夹，是否接收由 Dart 决定。
/// 主窗口对 Dart 报告为 0；手机窗口由 Dart 用 NSWindow 地址登记。
final class DesktopDrop {
  private let channel: FlutterMethodChannel

  init(mainWindow: NSWindow, messenger: FlutterBinaryMessenger) {
    channel = FlutterMethodChannel(
      name: "com.fscrcpy.app/desktop_drop", binaryMessenger: messenger)
    FileDropView.install(in: mainWindow, id: 0, channel: channel)
    channel.setMethodCallHandler { [weak self] call, result in
      guard let self, call.method == "register" else {
        result(FlutterMethodNotImplemented)
        return
      }
      guard let id = (call.arguments as? [String: Any])?["window"] as? Int else {
        result(FlutterError(code: "bad_args", message: "Missing window", details: nil))
        return
      }
      if let window = NSApp.window(at: id) {
        FileDropView.install(in: window, id: id, channel: self.channel)
      }
      result(nil)
    }
  }

  deinit {
    channel.setMethodCallHandler(nil)
  }
}

/// 盖在 Flutter 视图上的透明视图，随窗口内容一起释放。
/// AppKit 按登记的拖放类型找目标，不经过 hitTest；这里让 hitTest 落空，鼠标和触控板事件照常交给 Flutter。
private final class FileDropView: NSView {
  private let id: Int
  private let channel: FlutterMethodChannel
  /// 上次报给 Dart 的位置；没有文件停在窗口上时为空。
  private var position: NSPoint?
  /// Dart 最近一次的答复。系统回调要求当场给出结果，所以用它决定下一次回调的光标。
  private var accepted = false

  static func install(in window: NSWindow, id: Int, channel: FlutterMethodChannel) {
    guard let content = window.contentView,
      !content.subviews.contains(where: { $0 is FileDropView })
    else { return }
    content.addSubview(FileDropView(frame: content.bounds, id: id, channel: channel))
  }

  private init(frame: NSRect, id: Int, channel: FlutterMethodChannel) {
    self.id = id
    self.channel = channel
    super.init(frame: frame)
    autoresizingMask = [.width, .height]
    registerForDraggedTypes([.fileURL])
  }

  @available(*, unavailable)
  required init?(coder: NSCoder) { fatalError("init(coder:) is not supported") }

  // 与 Flutter 一样从左上角量起，换算出的点就是 Flutter 的逻辑坐标。
  override var isFlipped: Bool { true }

  override func hitTest(_ point: NSPoint) -> NSView? { nil }

  override func draggingEntered(_ sender: NSDraggingInfo) -> NSDragOperation { hover(sender) }

  override func draggingUpdated(_ sender: NSDraggingInfo) -> NSDragOperation { hover(sender) }

  override func draggingExited(_ sender: NSDraggingInfo?) { leave() }

  // 松手后没读到路径而放弃时，系统只发结束，不发离开。
  override func draggingEnded(_ sender: NSDraggingInfo) { leave() }

  override func prepareForDragOperation(_ sender: NSDraggingInfo) -> Bool { accepted }

  override func performDragOperation(_ sender: NSDraggingInfo) -> Bool {
    // 访达给的可能是按文件编号的引用地址，先换成路径。
    let paths = (sender.draggingPasteboard.readObjects(
      forClasses: [NSURL.self], options: [.urlReadingFileURLsOnly: true]) ?? [])
      .compactMap { ($0 as? NSURL)?.filePathURL?.path }
    guard accepted, !paths.isEmpty else { return false }
    var arguments = self.arguments(at: convert(sender.draggingLocation, from: nil))
    arguments["paths"] = paths
    position = nil
    accepted = false
    channel.invokeMethod("drop", arguments: arguments)
    return true
  }

  private func hover(_ sender: NSDraggingInfo) -> NSDragOperation {
    let point = convert(sender.draggingLocation, from: nil)
    if point != position {
      position = point
      channel.invokeMethod("over", arguments: arguments(at: point)) { [weak self] answer in
        guard let self, self.position != nil else { return }
        self.accepted = answer as? Bool ?? false
      }
    }
    return accepted ? .copy : []
  }

  private func leave() {
    guard position != nil else { return }
    position = nil
    accepted = false
    channel.invokeMethod("leave", arguments: ["window": id])
  }

  private func arguments(at point: NSPoint) -> [String: Any] {
    ["window": id, "x": Double(point.x), "y": Double(point.y)]
  }
}
