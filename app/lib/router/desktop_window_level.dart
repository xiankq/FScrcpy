// Flutter 3.50 desktop windowing is experimental; the native handles are only
// reachable through its internal controllers.
// ignore_for_file: implementation_imports, invalid_use_of_internal_member

import 'dart:ffi';
import 'dart:io';

import 'package:flutter/src/widgets/_window.dart';
import 'package:flutter/src/widgets/_window_linux.dart';
import 'package:flutter/src/widgets/_window_macos.dart';
import 'package:flutter/src/widgets/_window_win32.dart';

/// 系统窗口句柄，交给原生代码认窗口。
int? windowHandle(WindowController controller) => controller.isDestroyed
    ? null
    : switch (controller) {
        final WindowControllerMacOS window when Platform.isMacOS =>
          window.windowHandle.address,
        final WindowControllerWin32 window when Platform.isWindows =>
          window.windowHandle.address,
        final WindowControllerLinux window when Platform.isLinux =>
          window.windowHandle.address,
        _ => null,
      };

/// 让窗口保持在其他应用上方。窗口接口没有提供置顶，直接用各平台的系统调用。
void setWindowOnTop(WindowController controller, bool onTop) {
  if (controller.isDestroyed) return;
  switch (controller) {
    case final WindowControllerMacOS window when Platform.isMacOS:
      _setLevel(
        window.windowHandle,
        _selector('setLevel:'),
        onTop ? _floatingWindowLevel : _normalWindowLevel,
      );
    case final WindowControllerWin32 window when Platform.isWindows:
      _setWindowPos(
        window.windowHandle.cast(),
        onTop ? _hwndTopmost : _hwndNotTopmost,
        0,
        0,
        0,
        0,
        _swpNoSize | _swpNoMove | _swpNoActivate,
      );
    case final WindowControllerLinux window when Platform.isLinux:
      _setKeepAbove(window.windowHandle, onTop ? 1 : 0);
    default:
  }
}

const _normalWindowLevel = 0;
const _floatingWindowLevel = 3;
const _hwndTopmost = -1;
const _hwndNotTopmost = -2;
const _swpNoSize = 0x1;
const _swpNoMove = 0x2;
const _swpNoActivate = 0x10;

final _setLevel = DynamicLibrary.process()
    .lookupFunction<
      Void Function(Pointer<Void>, Pointer<Void>, IntPtr),
      void Function(Pointer<Void>, Pointer<Void>, int)
    >('objc_msgSend');

final _registerSelector = DynamicLibrary.process()
    .lookupFunction<
      Pointer<Void> Function(Pointer<Uint8>),
      Pointer<Void> Function(Pointer<Uint8>)
    >('sel_registerName');

final _allocate = DynamicLibrary.process()
    .lookupFunction<
      Pointer<Uint8> Function(IntPtr, IntPtr),
      Pointer<Uint8> Function(int, int)
    >('calloc');

final _release = DynamicLibrary.process()
    .lookupFunction<
      Void Function(Pointer<Uint8>),
      void Function(Pointer<Uint8>)
    >('free');

Pointer<Void> _selector(String name) {
  final text = _allocate(name.length + 1, 1);
  text.asTypedList(name.length).setAll(0, name.codeUnits);
  try {
    return _registerSelector(text);
  } finally {
    _release(text);
  }
}

final _setWindowPos = DynamicLibrary.open('user32.dll')
    .lookupFunction<
      Int32 Function(Pointer<Void>, IntPtr, Int32, Int32, Int32, Int32, Uint32),
      int Function(Pointer<Void>, int, int, int, int, int, int)
    >('SetWindowPos');

final _setKeepAbove = DynamicLibrary.process()
    .lookupFunction<
      Void Function(Pointer<Void>, Int32),
      void Function(Pointer<Void>, int)
    >('gtk_window_set_keep_above');
