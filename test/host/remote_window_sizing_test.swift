import Cocoa

private final class Owner: NSObject, NSWindowDelegate {
  var resized = 0
  func windowShouldClose(_ sender: NSWindow) -> Bool { false }
  func windowDidResize(_ notification: Notification) { resized += 1 }
}

@main struct RemoteWindowSizingTest {
  @MainActor static func main() {
    NSApplication.shared.setActivationPolicy(.prohibited)
    let window = NSWindow(
      contentRect: NSRect(x: 80, y: 100, width: 270, height: 648),
      styleMask: [.titled, .closable, .resizable], backing: .buffered, defer: false)
    window.isReleasedWhenClosed = false
    defer { window.close() }
    let owner = Owner()
    window.delegate = owner
    let chrome = window.frame.height - 648
    func drag(_ proposals: [NSSize]) -> [NSSize] {
      let delegate = window.delegate!
      delegate.windowWillStartLiveResize?(
        Notification(name: NSWindow.willStartLiveResizeNotification, object: window))
      defer {
        delegate.windowDidEndLiveResize?(
          Notification(name: NSWindow.didEndLiveResizeNotification, object: window))
      }
      return proposals.map { proposal in
        let frame = NSSize(width: proposal.width, height: proposal.height + chrome)
        let before = window.frame
        let result = delegate.windowWillResize!(window, to: frame)
        precondition(window.frame == before, "交给系统提交前不能移动窗口")
        window.setFrame(NSRect(origin: before.origin, size: result), display: false)
        return NSSize(width: result.width, height: result.height - chrome)
      }
    }

    RemoteWindowSizing.install(on: window, aspect: 0.45, navigation: 48, minimum: 360)
    let side = drag([NSSize(width: 225, height: 648)])
    precondition(side == [NSSize(width: 225, height: 548)])
    let bottom = drag([NSSize(width: 225, height: 648)])
    precondition(bottom == [NSSize(width: 270, height: 648)])

    // 指针拖角回到起始高度时，曾被误判为只拖侧边，移动一点让高度跳变几十点。
    let corner = drag((-4...4).map { NSSize(width: 235, height: 648 + CGFloat($0)) })
    for (first, next) in zip(corner, corner.dropFirst()) {
      precondition(abs(next.height - first.height) <= 1, "拖角跳动 \(corner)")
      precondition(abs(next.width - (next.height - 48) * 0.45) <= 1)
    }
    let far = drag([NSSize(width: 4000, height: corner.last!.height)]).first!
    precondition(far.height + chrome <= window.screen!.visibleFrame.height)
    precondition(abs(far.width - (far.height - 48) * 0.45) <= 1)

    RemoteWindowSizing.install(on: window, aspect: 2, navigation: 0, minimum: 360)
    let rotated = drag([NSSize(width: 600, height: far.height)])
    precondition(rotated == [NSSize(width: 600, height: 300)])
    precondition(window.delegate?.windowShouldClose?(window) == false)
    let count = owner.resized
    NotificationCenter.default.post(name: NSWindow.didResizeNotification, object: window)
    precondition(owner.resized == count + 1, "Flutter 仍须收到原窗口通知")
    print("PASS: AppKit 远控窗口拖边、拖角、屏幕边界、旋转和代理转发")
  }
}
