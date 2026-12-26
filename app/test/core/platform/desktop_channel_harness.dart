import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

TestDefaultBinaryMessenger get messenger =>
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

/// 模拟运行器调用 Dart，返回 Dart 的答复；Dart 抛出的错误成为 [PlatformException]。
Future<Object?> callFromRunner(
  MethodChannel channel,
  String method,
  Object? arguments,
) async {
  final reply = await messenger.handlePlatformMessage(
    channel.name,
    channel.codec.encodeMethodCall(MethodCall(method, arguments)),
    null,
  );
  return channel.codec.decodeEnvelope(reply!);
}
