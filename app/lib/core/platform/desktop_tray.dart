import 'dart:io';

import 'package:flutter/services.dart';

/// [id] 为空且 [title] 为 `-` 时是分隔线。
typedef TrayItem = ({String id, String title});

/// 菜单里的一项子菜单，[title] 是设备名。
typedef TrayGroup = ({String title, List<TrayItem> items});

/// 托盘或菜单栏图标的菜单里，「显示」与「退出」之间的条目；macOS 的程序坞菜单也会列出。
abstract final class DesktopTray {
  // 运行器没有托盘时调用不做任何事，例如没有 AppIndicator 的 Linux 桌面。
  static const _channel = OptionalMethodChannel('com.fscrcpy.app/desktop_tray');

  static bool get supported =>
      Platform.isMacOS || Platform.isWindows || Platform.isLinux;

  /// 替换全部条目，标题需已本地化。
  static Future<void> update(List<TrayGroup> groups) async {
    if (!supported) return;
    await _channel.invokeMethod<void>('update', {
      'groups': [
        for (final group in groups)
          {
            'title': group.title,
            'items': [
              for (final item in group.items)
                {'id': item.id, 'title': item.title},
            ],
          },
      ],
    });
  }

  /// 用户选中条目时调用。运行器不会因此显示主窗口。
  static void Function() listen(void Function(String id) select) {
    if (!supported) return () {};
    _channel.setMethodCallHandler((call) async {
      if (call.method != 'select') throw MissingPluginException();
      if (call.arguments case {'id': final String id}) {
        select(id);
      } else {
        throw PlatformException(code: 'invalid_argument');
      }
    });
    return () => _channel.setMethodCallHandler(null);
  }
}
