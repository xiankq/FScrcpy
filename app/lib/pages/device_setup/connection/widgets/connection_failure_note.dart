import 'package:material_ui/material_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:scrcpy_connect/styles/locale.dart';
import 'package:scrcpy_connect/core/errors/request_failure.dart';
import 'package:scrcpy_connect/core/errors/failure_message.dart';
import 'package:scrcpy_connect/styles/theme.dart';
import 'package:scrcpy_connect/widgets/state_note.dart';

/// 保留原始请求失败，同时提供可操作的表单反馈。
class ConnectionFailureNote extends StatelessWidget {
  const ConnectionFailureNote({
    super.key,
    required this.failure,
    required this.pairing,
    required this.legacyTcp,
  });

  final Object failure;
  final bool pairing;
  final bool legacyTcp;

  @override
  Widget build(BuildContext context) => StateNote(
    connectionFailureMessage(failure, pairing: pairing, legacyTcp: legacyTcp),
    icon: LucideIcons.circleAlert,
    color: AppColors.of(context).error,
  );
}

bool connectionAuthorizationRejected(Object? failure) =>
    failure is RequestFailure &&
    // 原生 ADB 以 auth_failed 报告手机未接受本机密钥（含 TLS 证书被拒）。
    (failure.code == 'auth_failed' ||
        failure.code == 'authorization_required' ||
        RegExp(
          r'received fatal alert: (CertificateRequired|BadCertificate|CertificateUnknown|UnknownCA)\b',
        ).hasMatch(failure.message));

String connectionFailureMessage(
  Object failure, {
  required bool pairing,
  required bool legacyTcp,
}) {
  if (!pairing && connectionAuthorizationRejected(failure)) {
    return legacyTcp ? l10n.setupAuthRejectedLegacy : l10n.setupAuthRejected;
  }
  if (failure is RequestFailure && failure.code == 'timeout') {
    return pairing ? l10n.setupPairingTimeout : l10n.setupConnectTimeout;
  }
  if (pairing &&
      failure is RequestFailure &&
      failure.message.toLowerCase().contains('pairing authentication failed')) {
    return l10n.setupPairingAuthFailed;
  }
  if (pairing &&
      failure is RequestFailure &&
      (failure.code == 'disconnected' ||
          RegExp(
            r'\b(eof|end of file)\b',
            caseSensitive: false,
          ).hasMatch(failure.message))) {
    return l10n.setupPairingInterrupted;
  }
  return failureMessage(
    failure,
    fallback: pairing ? l10n.setupPairingFailed : l10n.setupConnectFailed,
  );
}
