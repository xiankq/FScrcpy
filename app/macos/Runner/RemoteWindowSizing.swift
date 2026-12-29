import Cocoa

/// 在 AppKit 应用拖动前约束提议尺寸。改动已落地的 frame 会移动用户正拖的边。
final class RemoteWindowSizing: NSObject, NSWindowDelegate {
  private static var key: UInt8 = 0
  private weak var original: NSWindowDelegate?
  private var aspect: CGFloat = 1
  private var navigation: CGFloat = 0
  private var minimumExtent: CGFloat = 0
  private enum Drag { case side, vertical, corner }
  private var drag: Drag?

  static func install(on window: NSWindow, aspect: CGFloat, navigation: CGFloat, minimum: CGFloat) {
    let sizing: RemoteWindowSizing
    if let existing = window.delegate as? RemoteWindowSizing {
      sizing = existing
    } else {
      sizing = RemoteWindowSizing()
      sizing.original = window.delegate
      // NSWindow 弱引用代理。窗口释放时一起移除，不持有 Flutter 的窗口所有者。
      objc_setAssociatedObject(window, &key, sizing, .OBJC_ASSOCIATION_RETAIN_NONATOMIC)
      window.delegate = sizing
    }
    sizing.aspect = aspect
    sizing.navigation = navigation
    sizing.minimumExtent = minimum
  }

  // 焦点、关闭、尺寸通知和 Flutter 自有的窗口操作仍交给引擎。
  override func responds(to selector: Selector!) -> Bool {
    super.responds(to: selector) || original?.responds(to: selector) == true
  }

  override func forwardingTarget(for selector: Selector!) -> Any? {
    original?.responds(to: selector) == true ? original : super.forwardingTarget(for: selector)
  }

  func windowWillStartLiveResize(_ notification: Notification) {
    drag = nil
    original?.windowWillStartLiveResize?(notification)
  }

  func windowDidEndLiveResize(_ notification: Notification) {
    drag = nil
    original?.windowDidEndLiveResize?(notification)
  }

  func windowWillResize(_ sender: NSWindow, to proposed: NSSize) -> NSSize {
    let frame = sender.frame
    guard !sender.styleMask.contains(.fullScreen), proposed != frame.size else { return proposed }
    let content = sender.contentRect(forFrameRect: frame)
    let extraWidth = frame.width - content.width
    let extraHeight = frame.height - content.height + navigation
    let width = proposed.width - extraWidth
    let height = proposed.height - extraHeight
    // 只看本次拖动第一次改变了哪条边。拖角经过起始宽度或高度时仍按拖角处理。
    let direction: Drag
    if let drag {
      direction = drag
    } else if proposed.height == frame.height {
      direction = .side
    } else if proposed.width == frame.width {
      direction = .vertical
    } else {
      direction = .corner
    }
    drag = direction
    let requested: CGFloat
    switch direction {
    case .side: requested = width / aspect
    case .vertical: requested = height
    case .corner:
      // 取离指针最近的等比尺寸。
      requested = (aspect * width + height) / (aspect * aspect + 1)
    }
    let minimum = minimumExtent / max(1, aspect)
    var fitted = max(minimum, requested)
    if let visible = sender.screen?.visibleFrame {
      fitted = min(fitted, (visible.width - extraWidth) / aspect, visible.height - extraHeight)
    }
    return NSSize(
      width: (fitted * aspect).rounded() + extraWidth,
      height: fitted.rounded() + extraHeight)
  }
}
