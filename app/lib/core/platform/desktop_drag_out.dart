import 'dart:io';

import 'package:flutter/services.dart';

/// 把手机上的文件拖到访达等应用。放下后才按目标位置写入文件。
abstract final class DesktopDragOut {
  // 运行器没有这条通道时调用不做任何事，例如测试环境。
  static const _channel = OptionalMethodChannel(
    'com.fscrcpy.app/desktop_drag_out',
  );

  static final _writers = <String, Future<void> Function(String path)>{};

  /// 仅 macOS：其他系统没有放下后再写文件的统一做法。
  static bool get supported => Platform.isMacOS;

  /// 用当前按住的鼠标开始系统拖放，拖放开始后返回；鼠标已经松开时什么也不做。
  ///
  /// [window] 是系统窗口句柄的地址，主窗口为 0。目标应用接收后调用一次 [write]，
  /// 由它在给定路径上建立文件或文件夹；它失败时目标应用得知写入失败。
  static Future<void> start({
    required int window,
    required String id,
    required String name,
    required bool directory,
    required Future<void> Function(String path) write,
  }) async {
    if (!supported) return;
    _channel.setMethodCallHandler(_handle);
    _writers[id] = write;
    var started = false;
    try {
      started =
          await _channel.invokeMethod<bool>('start', {
            'window': window,
            'id': id,
            'name': name,
            'directory': directory,
          }) ??
          false;
    } finally {
      if (!started) _writers.remove(id);
    }
  }

  static Future<void> _handle(MethodCall call) async {
    final arguments = call.arguments as Map<Object?, Object?>;
    final id = arguments['id']! as String;
    switch (call.method) {
      case 'write':
        final write = _writers.remove(id);
        if (write == null) throw StateError('No drag in progress for $id');
        await write(arguments['path']! as String);
      case 'end':
        // 目标接收后可能在拖放结束之后才来取文件，只有被拒绝时才能丢掉。
        if (arguments['accepted'] != true) _writers.remove(id);
      default:
        throw MissingPluginException();
    }
  }
}
