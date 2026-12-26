import 'dart:async';

import 'package:uuid/uuid.dart';

import 'package:flutter/gestures.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:fscrcpy/core/devices/device_readiness_provider.dart';
import 'package:fscrcpy/core/errors/request_failure.dart';
import 'package:fscrcpy/core/files/file_capabilities_provider.dart';
import 'package:fscrcpy/core/files/file_transfers.dart';
import 'package:fscrcpy/core/files/models/file_catalog_entry.dart';
import 'package:fscrcpy/core/platform/desktop_drag_out.dart';
import 'package:fscrcpy/pages/transfers/transfer_feedback.dart';
import 'package:fscrcpy/styles/locale.dart';
import 'package:fscrcpy/widgets/dialogs.dart';
import 'package:fscrcpy/widgets/file_browser.dart';

/// 用鼠标把手机上的文件或文件夹拖到访达等应用，放下后才开始取回。
///
/// 只在系统支持先交出文件名、放下后再写内容时生效，其他平台原样显示 [child]。
class FileDragSource extends ConsumerWidget {
  const FileDragSource({
    super.key,
    required this.deviceId,
    required this.file,
    required this.child,
  });

  final String deviceId;
  final FileCatalogEntry file;
  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final path = file.path;
    if (!DesktopDragOut.supported || path == null || !fileCanOpen(file)) {
      return child;
    }

    Future<void> start() async {
      if (!ref.read(deviceReadinessProvider(deviceId)).ready) {
        feedback(context, context.l10n.filesRetrieveDisconnected);
        return;
      }
      final notices = TransferNotices.of(context);
      await DesktopDragOut.start(
        window: 0,
        id: const Uuid().v4(),
        name: file.name,
        directory: file.isDirectory,
        write: (target) => _retrieve(notices, path, target),
      );
    }

    return GestureDetector(
      supportedDevices: const {PointerDeviceKind.mouse},
      excludeFromSemantics: true,
      onPanStart: (_) => unawaited(start()),
      child: child,
    );
  }

  /// 目标应用等这里返回，才认为文件写好了。
  Future<void> _retrieve(
    TransferNotices notices,
    String source,
    String target,
  ) async {
    final submission = await notices.container
        .read(fileTransfersProvider)
        .startTransfer(
          FileTransferPlan(
            deviceId: deviceId,
            direction: .pull,
            conflict: .keepBoth,
            items: [FileTransferSelection(source: source, destination: target)],
            destination: .localPath,
          ),
        );
    if (!await notices.follow(submission, direction: .pull, count: 1)) {
      throw RequestFailure(
        'drag_out_unfinished',
        l10n.filesRetrieveStartFailed,
      );
    }
  }
}
