import Cocoa
import FlutterMacOS

@main
class AppDelegate: FlutterAppDelegate, NSMenuDelegate {
  let tray = DesktopTray()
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

  override func applicationDockMenu(_ sender: NSApplication) -> NSMenu? {
    let menu = NSMenu()
    menu.items = tray.menuItems()
    return menu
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
    // 菜单栏文字跟随系统语言，取自各语言的 Localizable.strings；没有对应语言时用英文。
    item.button?.toolTip = NSLocalizedString(
      "status_item.tooltip", value: "FScrcpy", comment: "Menu bar icon tooltip: app name")
    let menu = NSMenu()
    menu.delegate = self
    item.menu = menu
    statusItem = item
  }

  // 菜单栏菜单每次打开前调用。
  func menuNeedsUpdate(_ menu: NSMenu) {
    let show = NSMenuItem(
      title: NSLocalizedString(
        "status_item.show", value: "Show FScrcpy", comment: "Menu bar item: bring back the main window"),
      action: #selector(showMainWindow), keyEquivalent: "")
    show.target = self
    let quit = NSMenuItem(
      title: NSLocalizedString(
        "status_item.quit", value: "Quit FScrcpy", comment: "Menu bar item: quit the app"),
      action: #selector(quit), keyEquivalent: "q")
    quit.target = self
    let devices = tray.menuItems()
    menu.items =
      [show, .separator()] + devices + (devices.isEmpty ? [] : [.separator()]) + [quit]
  }

  /// 菜单栏用的单色模板图：与应用图标同一套实心形状（designs/assets/app-icon.svg），
  /// 系统按浅色或深色菜单栏着色。
  private static func statusImage() -> NSImage {
    let image = NSImage(size: NSSize(width: 18, height: 18), flipped: true) { rect in
      // 图标坐标系 1024；取标志外接框居中缩放到 16 点。
      let bounds = NSRect(x: 210, y: 248, width: 602, height: 540)
      let scale = 16 / max(bounds.width, bounds.height)
      let transform = NSAffineTransform()
      transform.translateX(
        by: rect.midX - bounds.midX * scale, yBy: rect.midY - bounds.midY * scale)
      transform.scale(by: scale)

      let screen = NSBezierPath()
      screen.move(to: NSPoint(x: 314, y: 248))
      screen.line(to: NSPoint(x: 602, y: 248))
      screen.appendArc(
        withCenter: NSPoint(x: 602, y: 352), radius: 104, startAngle: -90, endAngle: 0,
        clockwise: false)
      screen.line(to: NSPoint(x: 706, y: 400))
      screen.line(to: NSPoint(x: 652, y: 400))
      screen.appendArc(
        withCenter: NSPoint(x: 652, y: 508), radius: 108, startAngle: -90, endAngle: -180,
        clockwise: true)
      screen.line(to: NSPoint(x: 544, y: 664))
      screen.line(to: NSPoint(x: 314, y: 664))
      screen.appendArc(
        withCenter: NSPoint(x: 314, y: 560), radius: 104, startAngle: 90, endAngle: 180,
        clockwise: false)
      screen.line(to: NSPoint(x: 210, y: 352))
      screen.appendArc(
        withCenter: NSPoint(x: 314, y: 352), radius: 104, startAngle: 180, endAngle: 270,
        clockwise: false)
      screen.close()
      let phone = NSBezierPath(
        roundedRect: NSRect(x: 564, y: 420, width: 248, height: 368), xRadius: 88, yRadius: 88)

      NSColor.black.set()
      for path in [screen, phone] {
        path.transform(using: transform as AffineTransform)
        path.fill()
      }
      return true
    }
    image.isTemplate = true
    return image
  }
}
