import 'package:scrcpy_connect/core/identity/adb_private_key_file_failure.dart';

import 'dart:convert';

import 'package:scrcpy_connect/core/settings/app_locale.dart';

const maxAdbPrivateKeyBytes = 32 * 1024;

String normalizeAdbPrivateKeyPem(String input) => input
    .replaceFirst(RegExp(r'^\uFEFF'), '')
    .replaceAll('\r\n', '\n')
    .replaceAll('\r', '\n')
    .trim();

/// 此处只验证 PEM 包装与规范 Base64；替换身份前由后端验证 RSA 结构、位数和指数。
String? validateAdbPrivateKeyPem(String? input) {
  final raw = input ?? '';
  if (raw.length > maxAdbPrivateKeyBytes ||
      utf8.encode(raw).length > maxAdbPrivateKeyBytes) {
    return l10n.sysIdentityKeyTooLarge;
  }
  final text = normalizeAdbPrivateKeyPem(raw);
  if (text.isEmpty) return l10n.sysIdentityEnterPem;
  if (text.contains('ENCRYPTED PRIVATE KEY') ||
      text.contains('Proc-Type: 4,ENCRYPTED')) {
    return l10n.sysIdentityEncryptedKey;
  }
  if (text.contains('PUBLIC KEY-----')) return l10n.sysIdentityPublicKeyGiven;
  final match = RegExp(
    r'^-----BEGIN (RSA PRIVATE KEY|PRIVATE KEY)-----\n([A-Za-z0-9+/= \t\n]+)\n-----END \1-----$',
  ).firstMatch(text);
  if (match == null) return l10n.sysIdentityPemInvalid;
  final payload = match.group(2)!.replaceAll(RegExp(r'[ \t\n]'), '');
  if (payload.isEmpty ||
      !RegExp(
        r'^(?:[A-Za-z0-9+/]{4})*(?:[A-Za-z0-9+/]{2}==|[A-Za-z0-9+/]{3}=)?$',
      ).hasMatch(payload)) {
    return l10n.sysIdentityPemInvalid;
  }
  try {
    final bytes = base64.decode(payload);
    if (bytes.isEmpty || base64.encode(bytes) != payload) {
      return l10n.sysIdentityPemInvalid;
    }
  } on FormatException {
    return l10n.sysIdentityPemInvalid;
  }
  return null;
}

String decodeAdbPrivateKeyFile(List<int> bytes) {
  if (bytes.length > maxAdbPrivateKeyBytes) {
    throw AdbPrivateKeyFileFailure(l10n.sysIdentityKeyFileTooLarge);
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
    throw AdbPrivateKeyFileFailure(l10n.sysIdentityKeyFileUnreadable);
  }
}
