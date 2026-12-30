import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:fscrcpy/core/diagnostics/diagnostic_log_provider.dart';
import 'package:fscrcpy/core/diagnostics/models/diagnostic_record.dart';
import 'package:fscrcpy/core/files/file_capabilities_provider.dart';
import 'package:fscrcpy/core/platform/desktop_window.dart';
import 'package:fscrcpy/widgets/dialogs.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';

Future<bool>? _pending;

/// 还有文件在传时，退出前问一句。返回 false 表示用户改了主意。
///
/// 读不到传输状态时不拦：退出必须总能完成。问题还没回答时再次退出，等同一个答案。
Future<bool> confirmQuit(BuildContext? context, ProviderContainer container) =>
    _pending ??= _ask(context, container).whenComplete(() => _pending = null);

Future<bool> _ask(BuildContext? context, ProviderContainer container) async {
  final diagnostics = container.read(diagnosticLogProvider);
  void warn(String event, Object error) => diagnostics?.record(
    DiagnosticArea.app,
    event,
    level: LogLevel.warning,
    fields: {'errorType': error.runtimeType.toString()},
  );
  final int active;
  try {
    final history = await container
        .read(fileTransfersProvider)
        .readTransfers()
        .timeout(const Duration(seconds: 1));
    active =
        history.batches
            .where((batch) => batch.status.isActive)
            .fold(
              0,
              (total, batch) => total + batch.itemCount - batch.completed,
            ) +
        history.transfers
            .where((item) => item.batchId == null && item.parentId == null)
            .where((item) => item.status.isActive)
            .length;
  } catch (error) {
    warn('app.quit.transfers.failed', error);
    return true;
  }
  if (active <= 0 || context == null || !context.mounted) return true;
  // 主窗口可能收在托盘里，让它出来，问题才看得见；平台不回应也照样能问、能退出。
  unawaited(
    DesktopWindow.command('activate').catchError((Object error) {
      warn('app.quit.activate.failed', error);
    }),
  );
  return confirm(
    context,
    (l10n) => l10n.commonQuitTransfersTitle(active),
    (l10n) => l10n.commonQuitTransfersMessage,
    action: (l10n) => l10n.commonQuitAnyway,
    danger: true,
  );
}
