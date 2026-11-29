import 'package:adb/adb.dart';
import 'package:flutter/services.dart';
import 'package:scrcpy/scrcpy.dart';
import 'package:scrcpy_connect/core/content/content_cache_failure.dart';
import 'package:scrcpy_connect/core/devices/models/device_setup_receipt.dart';
import 'package:scrcpy_connect/core/files/file_failure.dart';
import 'package:scrcpy_connect/core/settings/preference_schema.dart';

import 'request_failure.dart';

import 'package:scrcpy_connect/core/settings/app_locale.dart';

/// Converts a failure at the point where it is shown. The caller supplies copy
/// for the action in progress. Native messages and persisted error text can
/// contain system details and must not become visible by default.
String failureMessage(Object? error, {required String fallback}) {
  final code = switch (error) {
    RequestFailure(:final code) ||
    FileFailure(:final code) ||
    ContentCacheFailure(:final code) ||
    PlatformException(:final code) ||
    AdbException(:final code) ||
    ScrcpyException(:final code) ||
    PreferenceFailure(:final code) ||
    SetupIssue(:final code) => code,
    LocalFileException(:final code) => code.name,
    _ => null,
  };
  // 主控平台通道报出的拒绝是本机系统拒绝；其余 permission_denied 都是读写某个文件位置被拒绝。
  if (code == 'permission_denied' && error is PlatformException) {
    return l10n.sysErrorHostPermissionDenied;
  }
  return failureCodeMessage(code, fallback: fallback);
}

/// Used when a saved result has a code but no exception object.
String failureCodeMessage(String? code, {required String fallback}) =>
    switch (code) {
      'disconnected' ||
      'device_unavailable' ||
      'stale_connection' => l10n.sysErrorPhoneDisconnected,
      'connection_changed' => l10n.sysErrorConnectionChanged,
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
      final String code when code.endsWith('_cleanup_unconfirmed') =>
        l10n.sysErrorCleanupUnconfirmed,
      _ => fallback,
    };
