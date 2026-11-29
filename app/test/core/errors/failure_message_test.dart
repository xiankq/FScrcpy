import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:scrcpy_connect/core/errors/failure_message.dart';
import 'package:scrcpy_connect/core/errors/request_failure.dart';
import 'package:scrcpy_connect/core/files/file_failure.dart';

void main() {
  const fallback = '无法读取手机相册。请检查连接后重试。';

  test('未知失败和旧记录使用当前操作的提示', () {
    for (final error in [
      StateError('SocketException on /private/album'),
      const FormatException('Unexpected token'),
      '旧设备上 /private/album 的原始失败信息',
      PlatformException(code: 'internal', message: '无法读取 /private/album'),
    ]) {
      expect(failureMessage(error, fallback: fallback), fallback);
    }
  });

  test('用稳定的错误代码说明可采取的下一步', () {
    expect(
      failureMessage(
        const RequestFailure('disconnected', 'transport fd 17 closed'),
        fallback: fallback,
      ),
      '手机连接已断开。重新连接后再试。',
    );
    expect(
      failureMessage(
        PlatformException(code: 'storage_full'),
        fallback: fallback,
      ),
      '本机存储空间不足。腾出空间后再试。',
    );
  });

  test('写入和取消结果未知时先查看结果', () {
    expect(
      failureCodeMessage('result_unknown', fallback: fallback),
      '暂时无法确认操作是否完成。请先检查结果，再决定是否重试。',
    );
  });

  // 防回归：电话页打开手机电话被伴生程序拒绝时，只显示「系统没有允许这项操作」，
  // 用户分不清是本机还是手机拒绝、该去哪台设备处理。
  test('权限拒绝按来源说明是哪台设备拒绝', () {
    final cases = <(Object, String)>[
      (
        PlatformException(code: 'permission_denied'),
        '本机系统没有允许安卓互联这样做。请在系统弹窗或系统设置里允许后再试。',
      ),
      (
        const RequestFailure('device_permission_denied', 'SecurityException'),
        '手机系统拒绝了这项操作。请解锁手机后再试，或在手机画面里直接操作。',
      ),
      (
        const FileFailure('permission_denied', '/sdcard/Android/data'),
        '没有权限访问这个位置。请换一个位置后再试。',
      ),
    ];
    for (final (error, message) in cases) {
      expect(failureMessage(error, fallback: fallback), message);
    }
  });
}
