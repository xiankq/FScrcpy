import Cocoa
import FlutterMacOS

@main
class AppDelegate: FlutterAppDelegate {
  private var statusItem: NSStatusItem?

  // FlutterAppDelegate 只在有插件登记时才声明响应生命周期回调，AppKit 因此不会调用本类实现的重新打开回调。
  override func responds(to selector: Selector!) -> Bool {
    if selector == #selector(applicationShouldHandleReopen(_:hasVisibleWindows:)) {
      return true
    }
    return super.responds(to: selector)
  }

  override func awakeFromNib() {
    super.awakeFromNib()
    // MainMenu.xib 载入时调用一次；比启动完成回调更早且一定会执行。
    if statusItem == nil { installStatusItem() }
  }

  // 关闭主窗口只是隐藏，应用在菜单栏继续运行；从菜单栏或 Dock 菜单退出才结束。
  override func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
    return false
  }

  override func applicationShouldHandleReopen(
    _ sender: NSApplication, hasVisibleWindows flag: Bool
  ) -> Bool {
    // 点 Dock 图标时找回关掉的主窗口。
    showMainWindow()
    return true
  }

  override func applicationSupportsSecureRestorableState(_ app: NSApplication) -> Bool {
    return true
  }

  @objc private func showMainWindow() {
    guard let window = mainFlutterWindow else { return }
    if window.isMiniaturized { window.deminiaturize(nil) }
    window.makeKeyAndOrderFront(nil)
    NSApp.activate(ignoringOtherApps: true)
  }

  @objc private func quit() {
    NSApp.terminate(nil)
  }

  private func installStatusItem() {
    let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
    item.button?.image = Self.statusImage()
    item.button?.toolTip = "邻接"
    let menu = NSMenu()
    let show = NSMenuItem(title: "显示邻接", action: #selector(showMainWindow), keyEquivalent: "")
    show.target = self
    let quit = NSMenuItem(title: "退出邻接", action: #selector(quit), keyEquivalent: "q")
    quit.target = self
    menu.items = [show, .separator(), quit]
    item.menu = menu
    statusItem = item
  }

  /// 菜单栏用的单色模板图：与应用图标同一套轮廓（designs/assets/app-icon.svg），
  /// 系统按浅色或深色菜单栏着色。
  private static func statusImage() -> NSImage {
    let image = NSImage(size: NSSize(width: 18, height: 18), flipped: true) { rect in
      // 图标坐标系 1024；取标志外接框（含描边）居中缩放到 16 点。
      let bounds = NSRect(x: 210, y: 248, width: 602, height: 540)
      let scale = 16 / max(bounds.width, bounds.height)
      let transform = NSAffineTransform()
      transform.translateX(
        by: rect.midX - bounds.midX * scale, yBy: rect.midY - bounds.midY * scale)
      transform.scale(by: scale)

      let screen = NSBezierPath()
      screen.move(to: NSPoint(x: 314, y: 280))
      screen.line(to: NSPoint(x: 602, y: 280))
      screen.appendArc(
        withCenter: NSPoint(x: 602, y: 352), radius: 72, startAngle: -90, endAngle: 0,
        clockwise: false)
      screen.line(to: NSPoint(x: 674, y: 368))
      screen.line(to: NSPoint(x: 652, y: 368))
      screen.appendArc(
        withCenter: NSPoint(x: 652, y: 508), radius: 140, startAngle: -90, endAngle: -180,
        clockwise: true)
      screen.line(to: NSPoint(x: 512, y: 632))
      screen.line(to: NSPoint(x: 314, y: 632))
      screen.appendArc(
        withCenter: NSPoint(x: 314, y: 560), radius: 72, startAngle: 90, endAngle: 180,
        clockwise: false)
      screen.line(to: NSPoint(x: 242, y: 352))
      screen.appendArc(
        withCenter: NSPoint(x: 314, y: 352), radius: 72, startAngle: 180, endAngle: 270,
        clockwise: false)
      screen.close()
      let phone = NSBezierPath(
        roundedRect: NSRect(x: 596, y: 452, width: 184, height: 304), xRadius: 56, yRadius: 56)
      let dot = NSBezierPath(ovalIn: NSRect(x: 656, y: 572, width: 64, height: 64))

      NSColor.black.set()
      for path in [screen, phone] {
        path.transform(using: transform as AffineTransform)
        path.lineWidth = 64 * scale
        path.lineJoinStyle = .round
        path.stroke()
      }
      dot.transform(using: transform as AffineTransform)
      dot.fill()
      return true
    }
    image.isTemplate = true
    return image
  }
}
