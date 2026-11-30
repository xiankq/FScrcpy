import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fscrcpy/core/errors/failure_message.dart';
import 'package:fscrcpy/core/errors/request_failure.dart';
import 'package:fscrcpy/core/files/file_failure.dart';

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

  // 防回归：状态核对期间点连接只提示「连接失败」，用户不知道这是正在核对、稍后会自动继续。
  test('状态核对期间被拒绝的操作说明正在核对并会自动继续', () {
    expect(
      failureCodeMessage('state_unverified', fallback: fallback),
      '正在核对手机的连接状态，完成后会自动继续，请稍后再试。',
    );
  });

  // 防回归：断网后旧连接还在收尾时，重连或断开只提示「上一次操作还没有完全结束」，用户不知道该做什么。
  test('旧连接或画面收尾超时说明原因并告知会自动处理', () {
    expect(
      failureMessage(
        const RequestFailure('connection_cleanup_unconfirmed', 'drain'),
        fallback: fallback,
      ),
      '上一条连接还在收尾，手机可能暂时连不上。会自动重试，手机恢复后即可连接。',
    );
    expect(
      failureMessage(
        const RequestFailure('stop_unconfirmed', 'stop'),
        fallback: fallback,
      ),
      '画面没能及时停止，可能是连接已断开。窗口已关闭，手机重新连上后会自动清理。',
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
        '本机系统没有允许 FScrcpy 这样做。请在系统弹窗或系统设置里允许后再试。',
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
