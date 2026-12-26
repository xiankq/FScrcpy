import 'dart:io';

import 'package:flutter/services.dart';

/// 从访达、资源管理器等把本地文件和文件夹拖进应用窗口。
///
/// 位置是相对该窗口 Flutter 视图左上角的逻辑坐标。
abstract final class DesktopDrop {
  // 运行器没有这条通道时调用不做任何事，例如测试环境。
  static const _channel = OptionalMethodChannel('com.fscrcpy.app/desktop_drop');

  static bool get supported =>
      Platform.isMacOS || Platform.isWindows || Platform.isLinux;

  /// 注册一个手机窗口；主窗口由运行器登记，句柄为 0。
  ///
  /// [window] 是系统窗口句柄的地址。重复注册不起作用，窗口销毁时自动注销。
  static Future<void> register(int window) async {
    if (!supported) return;
    await _channel.invokeMethod<void>('register', {'window': window});
  }

  /// 接收三类拖放事件。[over] 在进入和移动时调用，返回这里是否接收；
  /// 系统当场就要结果，所以答复从下一次移动起才反映到光标上。
  /// 一次拖放以 [leave] 或 [drop] 之一结束。
  static void listen({
    required bool Function(int window, Offset position) over,
    required void Function(int window) leave,
    required void Function(int window, Offset position, List<String> paths)
    drop,
  }) {
    if (!supported) return;
    _channel.setMethodCallHandler((call) async {
      final arguments = call.arguments as Map<Object?, Object?>;
      final window = arguments['window']! as int;
      switch (call.method) {
        case 'over':
          return over(window, _position(arguments));
        case 'leave':
          leave(window);
        case 'drop':
          drop(
            window,
            _position(arguments),
            (arguments['paths']! as List<Object?>).cast<String>(),
          );
        default:
          throw MissingPluginException();
      }
      return null;
    });
  }

  static Offset _position(Map<Object?, Object?> arguments) =>
      Offset(arguments['x']! as double, arguments['y']! as double);
}
