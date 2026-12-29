import 'package:adb/adb.dart';
import 'package:flutter/services.dart';
import 'package:scrcpy/scrcpy.dart';
import 'package:fscrcpy/core/content/content_cache_failure.dart';
import 'package:fscrcpy/core/devices/models/device_setup_receipt.dart';
import 'package:fscrcpy/core/devices/models/device_record.dart';
import 'package:fscrcpy/core/files/file_failure.dart';
import 'package:fscrcpy/core/settings/preference_schema.dart';

import 'request_failure.dart';

import 'package:fscrcpy/core/settings/app_locale.dart';
import 'package:fscrcpy/core/settings/app_text.dart';

/// Converts a failure at the point where it is shown. The caller supplies copy
/// for the action in progress. Native messages and persisted error text can
/// contain system details and must not become visible by default.
String failureMessage(Object? error, {required String fallback}) =>
    _failureMessage(l10n, error, fallback);

/// 保存在状态里的失败说明：显示时按当时的界面语言生成，切换语言后跟着换。
AppText failureText(Object? error, {required AppText fallback}) => AppText(
  'failure',
  (localizations) =>
      _failureMessage(localizations, error, fallback.of(localizations)),
  [_failureCode(error), error is PlatformException, fallback],
);

bool requiresStorageUpdate(Object error) =>
    _failureCode(error) == 'storage_version';

String? _failureCode(Object? error) => switch (error) {
  RequestFailure(:final code) ||
  FileFailure(:final code) ||
  ContentCacheFailure(:final code) ||
  PlatformException(:final code) ||
  AdbException(:final code) ||
  ScrcpyException(:final code) ||
  DeviceRecordsFailure(:final code) ||
  PreferenceFailure(:final code) ||
  SetupIssue(:final code) => code,
  LocalFileException(:final code) => code.name,
  _ => null,
};

String _failureMessage(AppLocalizations l10n, Object? error, String fallback) {
  final code = _failureCode(error);
  // 主控平台通道报出的拒绝是本机系统拒绝；其余 permission_denied 都是读写某个文件位置被拒绝。
  if (code == 'permission_denied' && error is PlatformException) {
    return l10n.sysErrorHostPermissionDenied;
  }
  return _codeMessage(l10n, code, fallback);
}

/// Used when a saved result has a code but no exception object.
String failureCodeMessage(String? code, {required String fallback}) =>
    _codeMessage(l10n, code, fallback);

String _codeMessage(AppLocalizations l10n, String? code, String fallback) =>
    switch (code) {
      'display_removed' ||
      'displays_unavailable' ||
      'invalid_display' => l10n.controlDisplayUnavailable,
      'desktop_unsupported' => l10n.controlDesktopRequires,
      'restart_required' => l10n.controlReopenWindow,
      'video_send_timeout' ||
      'media_stall' ||
      'renderer_timeout' ||
      'media_decoder' => l10n.controlStreamInterrupted,
      'state_unverified' => l10n.sysDeviceStateVerifying,
      'disconnected' ||
      'device_unavailable' ||
      'stale_connection' => l10n.sysErrorPhoneDisconnected,
      'connection_changed' => l10n.sysErrorConnectionChanged,
      'device_disconnected' => l10n.coreTransferDeviceDisconnected,
      'device_identity_mismatch' => l10n.sysErrorWrongPhone,
      'self_device' => l10n.sysErrorSelfDevice,
      'missing_share' => l10n.sysErrorShareEnded,
      'share_importing' => l10n.sysErrorShareImporting,
      'share_empty_selection' => l10n.sysErrorShareEmptySelection,
      'missing_directory' => l10n.sysErrorMissingDirectory,
      'metadata_file_too_large' => l10n.sysErrorMetadataFileTooLarge,
      'identity_result_invalid' => l10n.sysErrorIdentityResultInvalid,
      'authorization_required' ||
      'unauthorized' => l10n.sysErrorAuthorizationRequired,
      'duplicate_name' ||
      'duplicate_destination' ||
      'conflict' => l10n.sysErrorNameConflict,
      'source_changed' ||
      'sourceChanged' ||
      'target_changed' ||
      'targetChanged' => l10n.sysErrorSelectionChanged,
      'not_a_file' => l10n.sysErrorNotAFile,
      'not_a_directory' || 'not_directory' => l10n.sysErrorNotAFolder,
      'not_found' ||
      'notFound' ||
      'device_not_found' ||
      'missing_file' => l10n.sysErrorNotFound,
      'invalid_filename' => l10n.sysErrorInvalidFilename,
      'storage_full' => l10n.sysErrorStorageFull,
      'cache_full' ||
      'cache_budget_exceeded' ||
      'cache_capacity' ||
      'document_cache_full' ||
      'share_cache_full' => l10n.sysErrorCacheFull,
      'cache_evicted' || 'cache_unavailable' => l10n.sysErrorCacheUnavailable,
      'atomic_save_unavailable' => l10n.sysErrorAtomicSaveUnavailable,
      'permission_denied' => l10n.sysErrorPermissionDenied,
      // 伴生程序在被控手机上调用系统接口被拒绝。
      'device_permission_denied' => l10n.sysErrorDevicePermissionDenied,
      'activity_start_rejected' => l10n.sysErrorActivityStartRejected,
      'phone_app_unavailable' => l10n.sysErrorPhoneAppUnavailable,
      'storage_version' => l10n.sysErrorStorageVersion,
      'expired' => l10n.sysErrorExpired,
      'usb_unsupported' => l10n.sysErrorUsbUnsupported,
      'desktop_adb_missing' => l10n.sysErrorDesktopAdbMissing,
      'adb_server_unavailable' => l10n.sysErrorAdbServerUnavailable,
      'audio_focus_denied' => l10n.sysErrorAudioFocusDenied,
      'clipboard_not_text' => l10n.sysErrorClipboardNotText,
      'clipboard_locked' => l10n.sysErrorClipboardLocked,
      'invalid_pairing_code' => l10n.sysErrorInvalidPairingCode,
      'invalid_port' => l10n.sysErrorInvalidPort,
      'result_unknown' ||
      'resultUnknown' ||
      'preferences_apply_unknown' ||
      'share_submission_unknown' ||
      'close_failed' ||
      'cleanupUnconfirmed' => l10n.sysErrorResultUnknown,
      'connection_cleanup_unconfirmed' => l10n.sysErrorOldConnectionClosing,
      'stop_unconfirmed' => l10n.sysControlStopTimedOut,
      final String code when code.endsWith('_cleanup_unconfirmed') =>
        l10n.sysErrorCleanupUnconfirmed,
      _ => fallback,
    };
