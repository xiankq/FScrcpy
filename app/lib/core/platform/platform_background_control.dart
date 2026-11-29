import 'dart:io';

import 'package:flutter/services.dart';
import 'package:json_annotation/json_annotation.dart'
    show CheckedFromJsonException;
import 'package:scrcpy_connect/core/errors/request_failure.dart';
import 'package:scrcpy_connect/core/platform/background_control.dart';
import 'package:scrcpy_connect/core/settings/app_locale.dart';

/// 系统后台保持协议的适配；产品偏好与媒体策略由 BackgroundPolicy 协调。
final class PlatformBackgroundControl implements BackgroundControl {
  PlatformBackgroundControl({required this._request, required this.isDisposed});
  final Future<Json> Function(String, Json) _request;
  final bool Function() isDisposed;
  bool get _disposed => isDisposed();

  @override
  Future<BackgroundStatus> readBackgroundStatus() =>
      _readBackground('background.status', const {});

  @override
  Future<BackgroundStatus> requestBackground({
    required bool enabled,
    bool automatic = false,
    bool askNotificationPermission = false,
  }) => _readBackground('background.request', {
    'enabled': enabled,
    'automatic': automatic,
    'askNotificationPermission': askNotificationPermission,
  });

  Future<BackgroundStatus> _readBackground(
    String method,
    Map<String, Object?> params,
  ) async {
    void check() {
      if (_disposed) throw RequestFailure('disposed', l10n.sysPlatformClosed);
    }

    check();
    if (!Platform.isAndroid) {
      return BackgroundStatus(
        platform: Platform.operatingSystem,
        title: Platform.isIOS
            ? l10n.sysBackgroundIosTitle
            : Platform.isMacOS || Platform.isWindows || Platform.isLinux
            ? l10n.sysBackgroundDesktopTitle
            : l10n.sysBackgroundUnknownTitle,
        reason: Platform.isIOS
            ? l10n.sysBackgroundIosReason
            : Platform.isMacOS
            ? l10n.sysBackgroundMacosReason
            : Platform.isWindows
            ? l10n.sysBackgroundWindowsReason
            : Platform.isLinux
            ? l10n.sysBackgroundLinuxReason
            : l10n.sysBackgroundUnknownReason,
      );
    }
    try {
      final result = await _request(method, params);
      check();
      return BackgroundStatus.fromJson(result);
    } on CheckedFromJsonException catch (_, stack) {
      Error.throwWithStackTrace(
        RequestFailure(
          'background_status_invalid',
          l10n.sysBackgroundStatusInvalidRetry,
        ),
        stack,
      );
    } on PlatformException catch (error, stack) {
      Error.throwWithStackTrace(
        RequestFailure(
          error.code,
          error.message ?? l10n.sysBackgroundActionIncomplete,
        ),
        stack,
      );
    }
  }
}
