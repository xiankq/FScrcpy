import 'dart:convert';
import 'dart:ffi';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:fscrcpy/core/platform/desktop_window.dart';

/// 把 PNG 文件放进桌面系统的剪贴板，可以直接粘贴到聊天和文档里。
///
/// Flutter 的剪贴板只支持文字。返回是否成功；手机和平板不支持，返回假。
Future<bool> copyImageToClipboard(String path) async {
  if (Platform.isLinux) return _copyLinux(path);
  final png = await File(path).readAsBytes();
  if (Platform.isMacOS) return _copyMacOS(png);
  if (Platform.isWindows) {
    final dib = await _dib(png);
    final handle = await DesktopWindow.channel.invokeMethod<int>(
      'clipboardOwner',
    );
    if (handle == null || handle == 0) return false;
    return _copyWindows(png, dib, Pointer<Void>.fromAddress(handle));
  }
  return false;
}

typedef _Pointer = Pointer<Void>;

// macOS：NSPasteboard。

bool _copyMacOS(Uint8List png) {
  final process = DynamicLibrary.process();
  final allocate = process
      .lookupFunction<_Pointer Function(IntPtr), _Pointer Function(int)>(
        'malloc',
      );
  final release = process
      .lookupFunction<Void Function(_Pointer), void Function(_Pointer)>('free');
  T text<T>(String value, T Function(Pointer<Uint8>) use) {
    final memory = allocate(value.length + 1).cast<Uint8>();
    memory.asTypedList(value.length + 1)
      ..setAll(0, value.codeUnits)
      ..[value.length] = 0;
    try {
      return use(memory);
    } finally {
      release(memory.cast());
    }
  }

  final getClass = process
      .lookupFunction<
        _Pointer Function(Pointer<Uint8>),
        _Pointer Function(Pointer<Uint8>)
      >('objc_getClass');
  final getSelector = process
      .lookupFunction<
        _Pointer Function(Pointer<Uint8>),
        _Pointer Function(Pointer<Uint8>)
      >('sel_registerName');
  final send = process
      .lookupFunction<
        _Pointer Function(_Pointer, _Pointer),
        _Pointer Function(_Pointer, _Pointer)
      >('objc_msgSend');
  final sendText = process
      .lookupFunction<
        _Pointer Function(_Pointer, _Pointer, Pointer<Uint8>),
        _Pointer Function(_Pointer, _Pointer, Pointer<Uint8>)
      >('objc_msgSend');
  final sendBytes = process
      .lookupFunction<
        _Pointer Function(_Pointer, _Pointer, _Pointer, IntPtr),
        _Pointer Function(_Pointer, _Pointer, _Pointer, int)
      >('objc_msgSend');
  final sendPair = process
      .lookupFunction<
        Bool Function(_Pointer, _Pointer, _Pointer, _Pointer),
        bool Function(_Pointer, _Pointer, _Pointer, _Pointer)
      >('objc_msgSend');
  _Pointer cls(String name) => text(name, getClass.call);
  _Pointer selector(String name) => text(name, getSelector.call);

  final board = send(cls('NSPasteboard'), selector('generalPasteboard'));
  final type = text(
    'public.png',
    (name) =>
        sendText(cls('NSString'), selector('stringWithUTF8String:'), name),
  );
  final memory = allocate(png.length);
  memory.cast<Uint8>().asTypedList(png.length).setAll(0, png);
  try {
    // dataWithBytes 会复制一份，返回后就可以释放自己的内存。
    final data = sendBytes(
      cls('NSData'),
      selector('dataWithBytes:length:'),
      memory,
      png.length,
    );
    send(board, selector('clearContents'));
    return sendPair(board, selector('setData:forType:'), data, type);
  } finally {
    release(memory);
  }
}

// Windows：同时放 DIB（所有程序都认）和 PNG（保留原始压缩数据）。

const _cfDib = 8;
const _gmemMoveable = 0x2;

/// BITMAPINFOHEADER 加自下而上的 BGRA 像素。
Future<Uint8List> _dib(Uint8List png) async {
  final codec = await ui.instantiateImageCodec(png);
  try {
    final image = (await codec.getNextFrame()).image;
    try {
      final rgba = (await image.toByteData())!;
      final width = image.width, height = image.height;
      const header = 40;
      final out = ByteData(header + width * height * 4)
        ..setUint32(0, header, Endian.little)
        ..setInt32(4, width, Endian.little)
        ..setInt32(8, height, Endian.little)
        ..setUint16(12, 1, Endian.little)
        ..setUint16(14, 32, Endian.little)
        ..setUint32(20, width * height * 4, Endian.little);
      for (var y = 0; y < height; y++) {
        final target = header + (height - 1 - y) * width * 4;
        for (var x = 0; x < width; x++) {
          final from = (y * width + x) * 4, to = target + x * 4;
          out
            ..setUint8(to, rgba.getUint8(from + 2))
            ..setUint8(to + 1, rgba.getUint8(from + 1))
            ..setUint8(to + 2, rgba.getUint8(from))
            ..setUint8(to + 3, 0xff);
        }
      }
      return out.buffer.asUint8List();
    } finally {
      image.dispose();
    }
  } finally {
    codec.dispose();
  }
}

bool _copyWindows(Uint8List png, Uint8List dib, _Pointer owner) {
  final user = DynamicLibrary.open('user32.dll');
  final kernel = DynamicLibrary.open('kernel32.dll');
  final open = user
      .lookupFunction<Int32 Function(_Pointer), int Function(_Pointer)>(
        'OpenClipboard',
      );
  final empty = user.lookupFunction<Int32 Function(), int Function()>(
    'EmptyClipboard',
  );
  final close = user.lookupFunction<Int32 Function(), int Function()>(
    'CloseClipboard',
  );
  final set = user
      .lookupFunction<
        _Pointer Function(Uint32, _Pointer),
        _Pointer Function(int, _Pointer)
      >('SetClipboardData');
  final register = user
      .lookupFunction<
        Uint32 Function(Pointer<Uint8>),
        int Function(Pointer<Uint8>)
      >('RegisterClipboardFormatA');
  final allocate = kernel
      .lookupFunction<
        _Pointer Function(Uint32, IntPtr),
        _Pointer Function(int, int)
      >('GlobalAlloc');
  final lock = kernel
      .lookupFunction<_Pointer Function(_Pointer), _Pointer Function(_Pointer)>(
        'GlobalLock',
      );
  final unlock = kernel
      .lookupFunction<Int32 Function(_Pointer), int Function(_Pointer)>(
        'GlobalUnlock',
      );
  final free = kernel
      .lookupFunction<_Pointer Function(_Pointer), _Pointer Function(_Pointer)>(
        'GlobalFree',
      );
  _Pointer global(Uint8List bytes) {
    final handle = allocate(_gmemMoveable, bytes.length);
    if (handle == nullptr) return handle;
    final memory = lock(handle);
    if (memory == nullptr) {
      free(handle);
      return nullptr;
    }
    memory.cast<Uint8>().asTypedList(bytes.length).setAll(0, bytes);
    unlock(handle);
    return handle;
  }

  /// 交给系统后由系统释放；没交成时自己收回。
  bool put(int format, Uint8List bytes) {
    final handle = global(bytes);
    if (handle == nullptr) return false;
    if (set(format, handle) != nullptr) return true;
    free(handle);
    return false;
  }

  // EmptyClipboard 会把所有权交给打开剪贴板的窗口，没有窗口时不能清空。
  if (owner == nullptr || open(owner) == 0) return false;
  try {
    if (empty() == 0) return false;
    final name = global(Uint8List.fromList([...'PNG'.codeUnits, 0]));
    if (name != nullptr) {
      final memory = lock(name);
      final format = memory == nullptr ? 0 : register(memory.cast());
      if (memory != nullptr) unlock(name);
      free(name);
      if (format != 0) put(format, png);
    }
    return put(_cfDib, dib);
  } finally {
    close();
  }
}

// Linux：GTK 剪贴板。

bool _copyLinux(String path) {
  final process = DynamicLibrary.process();
  final allocate = process
      .lookupFunction<_Pointer Function(IntPtr), _Pointer Function(int)>(
        'malloc',
      );
  final release = process
      .lookupFunction<Void Function(_Pointer), void Function(_Pointer)>('free');
  final load = process
      .lookupFunction<
        _Pointer Function(Pointer<Uint8>, _Pointer),
        _Pointer Function(Pointer<Uint8>, _Pointer)
      >('gdk_pixbuf_new_from_file');
  final atom = process
      .lookupFunction<
        _Pointer Function(Pointer<Uint8>, Int32),
        _Pointer Function(Pointer<Uint8>, int)
      >('gdk_atom_intern');
  final clipboard = process
      .lookupFunction<_Pointer Function(_Pointer), _Pointer Function(_Pointer)>(
        'gtk_clipboard_get',
      );
  final setImage = process
      .lookupFunction<
        Void Function(_Pointer, _Pointer),
        void Function(_Pointer, _Pointer)
      >('gtk_clipboard_set_image');
  final store = process
      .lookupFunction<Void Function(_Pointer), void Function(_Pointer)>(
        'gtk_clipboard_store',
      );
  final unref = process
      .lookupFunction<Void Function(_Pointer), void Function(_Pointer)>(
        'g_object_unref',
      );
  T text<T>(String value, T Function(Pointer<Uint8>) use) {
    final bytes = Uint8List.fromList([...utf8.encode(value), 0]);
    final memory = allocate(bytes.length);
    memory.cast<Uint8>().asTypedList(bytes.length).setAll(0, bytes);
    try {
      return use(memory.cast());
    } finally {
      release(memory);
    }
  }

  final image = text(path, (name) => load(name, nullptr));
  if (image == nullptr) return false;
  final target = clipboard(text('CLIPBOARD', (name) => atom(name, 0)));
  setImage(target, image);
  store(target);
  unref(image);
  return true;
}
