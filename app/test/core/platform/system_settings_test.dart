import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:json_annotation/json_annotation.dart';
import 'package:scrcpy_connect/core/errors/request_failure.dart';
import 'package:scrcpy_connect/core/platform/models/background_status.dart';
import 'package:scrcpy_connect/core/platform/system_settings.dart';

void main() {
  test('Android 通过平台通道打开指定设置页，并如实返回系统是否接受', () async {
    final requests = <String>[];
    final settings = SystemSettings(
      request: (command, params) async {
        requests.add('$command ${params['page']}');
        return {'opened': params['page'] == 'batteryOptimization'};
      },
      launch: (_) async => fail('Android 不走 URL'),
      operatingSystem: 'android',
    );

    final battery = await settings.open(.batteryOptimization);
    final autostart = await settings.open(.autostart);

    expect(battery, isTrue);
    expect(autostart, isFalse);
    expect(requests, [
      'settings.open batteryOptimization',
      'settings.open autostart',
    ]);
  });

  test('平台通道报错时保留错误代码，不当成「没打开」', () async {
    final settings = SystemSettings(
      request: (_, _) async =>
          throw PlatformException(code: 'platform_error', message: 'boom'),
      launch: (_) async => false,
      operatingSystem: 'android',
    );

    expect(
      settings.open(.batteryOptimization),
      throwsA(
        isA<RequestFailure>().having((e) => e.code, 'code', 'platform_error'),
      ),
    );
  });

  test('本地网络权限在 macOS 打开隐私设置，在 Android 不提供入口', () async {
    final launched = <Uri>[];
    Future<bool> launch(Uri uri) async {
      launched.add(uri);
      return true;
    }

    final mac = SystemSettings(
      request: (_, _) async => fail('macOS 不走平台通道'),
      launch: launch,
      operatingSystem: 'macos',
    );
    final android = SystemSettings(
      request: (_, _) async => fail('Android 没有本地网络设置页'),
      launch: launch,
      operatingSystem: 'android',
    );

    expect(await mac.open(.localNetwork), isTrue);
    expect(android.canOpen(.localNetwork), isFalse);
    expect(await android.open(.localNetwork), isFalse);
    expect(launched.single.scheme, 'x-apple.systempreferences');
  });

  test('后台状态读取停止原因与电池限制，未知停止原因视为无效回执', () {
    final status = BackgroundStatus.fromJson({
      'supported': true,
      'stopped': true,
      'stopReason': 'system',
      'batteryRestricted': true,
      'autostartSettings': true,
    });

    expect(status.stopReason, BackgroundStopReason.system);
    expect(status.batteryRestricted, isTrue);
    expect(status.autostartSettings, isTrue);
    expect(
      () => BackgroundStatus.fromJson({'stopReason': 'killed'}),
      throwsA(isA<CheckedFromJsonException>()),
    );
  });
}
