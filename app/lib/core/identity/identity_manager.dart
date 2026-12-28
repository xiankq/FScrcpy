import 'package:adb/adb.dart' show AdbException;
import 'package:fscrcpy/core/devices/models/device_record.dart'
    show DeviceRecordsFailure;
import 'package:fscrcpy/core/errors/request_failure.dart' show RequestFailure;
import 'package:fscrcpy/core/identity/adb_identity_service.dart';
import 'package:fscrcpy/core/settings/app_locale.dart';

export 'package:fscrcpy/core/identity/models/authorization_identity.dart';

/// 应用允许修改全局主控身份；已配对设备的专属身份继续由连接尝试管理。
abstract interface class IdentityManagement {
  Set<String> get globalDeviceIds;
  Future<AuthorizationIdentity> readGlobal();
  Future<AuthorizationIdentity> importGlobal(String privateKeyPem);
  Future<AuthorizationIdentity> resetGlobal();
}

/// 先排空使用全局身份的连接尝试，再持有重连暂停直到变更及状态核对结束。
final class IdentityManager implements IdentityManagement {
  IdentityManager({
    required this.keys,
    required this.prepareChange,
    required this.pauseReconnect,
    required this.publishDevices,
    required this.isDisposed,
  });

  final AdbIdentityService keys;
  final Future<void> Function() prepareChange;
  final Future<void> Function() Function() pauseReconnect;
  final void Function() publishDevices;
  final bool Function() isDisposed;

  void _requireActive() {
    if (isDisposed()) {
      throw RequestFailure('disposed', l10n.sysIdentityOwnerClosed);
    }
  }

  @override
  Set<String> get globalDeviceIds {
    _requireActive();
    return keys.globalDeviceIds;
  }

  @override
  Future<AuthorizationIdentity> readGlobal() async {
    _requireActive();
    return _withSdkFailures(keys.read);
  }

  @override
  Future<AuthorizationIdentity> importGlobal(String privateKeyPem) async {
    _requireActive();
    if (privateKeyPem.isEmpty || privateKeyPem.contains('\u0000')) {
      throw RequestFailure(
        'invalid_argument',
        l10n.sysIdentityKeyTextInvalidShort,
      );
    }
    return _change(() => keys.importKey(privateKeyPem));
  }

  @override
  Future<AuthorizationIdentity> resetGlobal() => _change(keys.resetGlobal);

  Future<AuthorizationIdentity> _change(
    Future<AuthorizationIdentity> Function() work,
  ) async {
    _requireActive();
    await prepareChange();
    _requireActive();
    final resume = pauseReconnect();
    try {
      return await _withSdkFailures(work);
    } finally {
      try {
        publishDevices();
      } finally {
        await resume();
      }
    }
  }

  Future<AuthorizationIdentity> _withSdkFailures(
    Future<AuthorizationIdentity> Function() work,
  ) async {
    try {
      return await work();
    } on AdbException catch (error, stack) {
      Error.throwWithStackTrace(
        RequestFailure(error.code, error.message),
        stack,
      );
    } on DeviceRecordsFailure catch (error, stack) {
      Error.throwWithStackTrace(
        RequestFailure(error.code, error.message, error.details),
        stack,
      );
    }
  }
}
