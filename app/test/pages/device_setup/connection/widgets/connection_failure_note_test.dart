import 'package:flutter_test/flutter_test.dart';
import 'package:scrcpy_connect/core/errors/request_failure.dart';
import 'package:scrcpy_connect/pages/device_setup/connection/widgets/connection_failure_note.dart';

void main() {
  // 防回归：原生 ADB 用 auth_failed 报告手机未授权，页面只认 authorization_required，
  // 结果把「手机上没点允许」说成网络问题。
  test('手机未授权本机时按连接方式给出授权提示，而不是网络提示', () {
    const rejected = RequestFailure(
      'auth_failed',
      'device authorization is required',
    );
    expect(
      connectionFailureMessage(rejected, pairing: false, legacyTcp: false),
      '手机未授权本机，请重新配对。',
    );
    expect(
      connectionFailureMessage(rejected, pairing: false, legacyTcp: true),
      contains('允许'),
    );
  });
}
