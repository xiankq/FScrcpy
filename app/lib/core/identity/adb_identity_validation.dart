import 'package:fscrcpy/core/identity/adb_private_key_file_failure.dart';

import 'dart:convert';

import 'package:fscrcpy/core/settings/app_text.dart';

const maxAdbPrivateKeyBytes = 32 * 1024;

String normalizeAdbPrivateKeyPem(String input) => input
    .replaceFirst(RegExp(r'^\uFEFF'), '')
    .replaceAll('\r\n', '\n')
    .replaceAll('\r', '\n')
    .trim();

/// 此处只验证 PEM 包装与规范 Base64；替换身份前由后端验证 RSA 结构、位数和指数。
/// 返回给用户看的问题；没有问题时为 null。
AppText? validateAdbPrivateKeyPem(String? input) {
  final raw = input ?? '';
  if (raw.length > maxAdbPrivateKeyBytes ||
      utf8.encode(raw).length > maxAdbPrivateKeyBytes) {
    return AppText(
      'sysIdentityKeyTooLarge',
      (l10n) => l10n.sysIdentityKeyTooLarge,
    );
  }
  final text = normalizeAdbPrivateKeyPem(raw);
  if (text.isEmpty) {
    return AppText('sysIdentityEnterPem', (l10n) => l10n.sysIdentityEnterPem);
  }
  if (text.contains('ENCRYPTED PRIVATE KEY') ||
      text.contains('Proc-Type: 4,ENCRYPTED')) {
    return AppText(
      'sysIdentityEncryptedKey',
      (l10n) => l10n.sysIdentityEncryptedKey,
    );
  }
  if (text.contains('PUBLIC KEY-----')) {
    return AppText(
      'sysIdentityPublicKeyGiven',
      (l10n) => l10n.sysIdentityPublicKeyGiven,
    );
  }
  final match = RegExp(
    r'^-----BEGIN (RSA PRIVATE KEY|PRIVATE KEY)-----\n([A-Za-z0-9+/= \t\n]+)\n-----END \1-----$',
  ).firstMatch(text);
  if (match == null) {
    return AppText(
      'sysIdentityPemInvalid',
      (l10n) => l10n.sysIdentityPemInvalid,
    );
  }
  final payload = match.group(2)!.replaceAll(RegExp(r'[ \t\n]'), '');
  if (payload.isEmpty ||
      !RegExp(
        r'^(?:[A-Za-z0-9+/]{4})*(?:[A-Za-z0-9+/]{2}==|[A-Za-z0-9+/]{3}=)?$',
      ).hasMatch(payload)) {
    return AppText(
      'sysIdentityPemInvalid',
      (l10n) => l10n.sysIdentityPemInvalid,
    );
  }
  try {
    final bytes = base64.decode(payload);
    if (bytes.isEmpty || base64.encode(bytes) != payload) {
      return AppText(
        'sysIdentityPemInvalid',
        (l10n) => l10n.sysIdentityPemInvalid,
      );
    }
  } on FormatException {
    return AppText(
      'sysIdentityPemInvalid',
      (l10n) => l10n.sysIdentityPemInvalid,
    );
  }
  return null;
}

String decodeAdbPrivateKeyFile(List<int> bytes) {
  if (bytes.length > maxAdbPrivateKeyBytes) {
    throw AdbPrivateKeyFileFailure(
      AppText(
        'sysIdentityKeyFileTooLarge',
        (l10n) => l10n.sysIdentityKeyFileTooLarge,
      ),
    );
  }
  try {
    final text = utf8.decode(bytes);
    if (text.codeUnits.any(
      (c) => c < 32 && c != 9 && c != 10 && c != 13 || c == 127,
    )) {
      throw const FormatException();
    }
    return normalizeAdbPrivateKeyPem(text);
  } on FormatException {
    throw AdbPrivateKeyFileFailure(
      AppText(
        'sysIdentityKeyFileUnreadable',
        (l10n) => l10n.sysIdentityKeyFileUnreadable,
      ),
    );
  }
}
