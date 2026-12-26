import Cocoa
import FlutterMacOS

/// 菜单栏和程序坞菜单里按设备分组的条目，内容由 Dart 给出。
/// 选中后只告诉 Dart，要不要显示主窗口由它决定。
final class DesktopTray: NSObject {
  private struct Group {
    let title: String
    let items: [(id: String, title: String)]
  }

  private var channel: FlutterMethodChannel?
  private var groups: [Group] = []

  func connect(messenger: FlutterBinaryMessenger) {
    let channel = FlutterMethodChannel(
      name: "com.fscrcpy.app/desktop_tray", binaryMessenger: messenger)
    channel.setMethodCallHandler { [weak self] call, result in
      switch call.method {
      case "update":
        guard let groups = Self.decode(call.arguments) else {
          result(FlutterError(code: "bad_args", message: "Invalid tray groups", details: nil))
          return
        }
        self?.groups = groups
        result(nil)
      default:
        result(FlutterMethodNotImplemented)
      }
    }
    self.channel = channel
  }

  /// 每次打开菜单时重新生成：菜单开着时到达的更新不会打断正在进行的选择。
  func menuItems() -> [NSMenuItem] {
    groups.map { group in
      let submenu = NSMenu(title: group.title)
      submenu.items = group.items.map { item in
        if item.id.isEmpty && item.title == "-" { return .separator() }
        let entry = NSMenuItem(title: item.title, action: #selector(select), keyEquivalent: "")
        entry.target = self
        entry.representedObject = item.id
        return entry
      }
      let entry = NSMenuItem(title: group.title, action: nil, keyEquivalent: "")
      entry.submenu = submenu
      return entry
    }
  }

  @objc private func select(_ sender: NSMenuItem) {
    guard let id = sender.representedObject as? String else { return }
    channel?.invokeMethod("select", arguments: ["id": id])
  }

  private static func decode(_ arguments: Any?) -> [Group]? {
    guard let groups = (arguments as? [String: Any])?["groups"] as? [[String: Any]] else {
      return nil
    }
    var decoded: [Group] = []
    for group in groups {
      guard let title = group["title"] as? String,
        let items = group["items"] as? [[String: String]]
      else { return nil }
      decoded.append(
        Group(title: title, items: items.map { (id: $0["id"] ?? "", title: $0["title"] ?? "") }))
    }
    return decoded
  }
}
