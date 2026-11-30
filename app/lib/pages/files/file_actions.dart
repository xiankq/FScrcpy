import 'dart:io';

import 'package:fscrcpy/core/errors/failure_message.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:fscrcpy/core/devices/models/device_snapshot.dart';
import 'package:fscrcpy/core/files/file_local_directories.dart';
import 'package:fscrcpy/core/files/file_transfers.dart';
import 'package:fscrcpy/core/files/models/file_catalog_entry.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:fscrcpy/core/devices/device_readiness_provider.dart';
import 'package:fscrcpy/core/files/file_capabilities_provider.dart';
import 'package:fscrcpy/router/app_router.dart';
import 'package:fscrcpy/router/navigation.dart';
import 'package:fscrcpy/widgets/dialogs.dart';
import 'package:fscrcpy/widgets/documents/document_picker.dart';
import 'package:fscrcpy/widgets/documents/system_file_share_form.dart';
import 'package:fscrcpy/widgets/file_browser.dart';
import 'package:fscrcpy/widgets/media_cache_blocker.dart';
import 'package:fscrcpy/styles/locale.dart';

Future<void> retrieveFile(
  BuildContext context,
  WidgetRef ref,
  DeviceSnapshot device,
  FileCatalogEntry file, {
  bool share = false,
  bool openAfterTransfer = false,
}) async {
  final transfers = ref.read(fileTransfersProvider);
  final admission = ref.read(deviceReadinessProvider(device.id));
  bool current() =>
      context.mounted && identical(ref.read(fileTransfersProvider), transfers);
  bool ready() =>
      current() &&
      ref.read(deviceReadinessProvider(device.id)).ready &&
      ref.read(deviceReadinessProvider(device.id)) == admission;
  if (share && !supportsSystemFileShare) {
    feedback(context, context.l10n.filesShareUnsupported);
    return;
  }
  if (!ready()) {
    feedback(context, context.l10n.filesRetrieveDisconnected);
    return;
  }
  if (!fileCanOpen(file)) {
    feedback(context, fileUnavailableReason(file));
    return;
  }
  String? directory;
  final privateCache =
      share || openAfterTransfer || Platform.isAndroid || Platform.isIOS;
  if (!privateCache) {
    directory = await DocumentPicker.pickLocalDirectory(
      dialogTitle: context.l10n.filesChooseSaveLocation,
    );
  }
  if (!privateCache && directory == null) return;
  directory ??= (await receivedDirectory()).path;
  if (!context.mounted) return;
  if (!ready()) {
    // 选目录期间断开或换了连接：说明原因，不让按钮看起来毫无反应。
    if (current()) feedback(context, context.l10n.filesRetrieveDisconnected);
    return;
  }
  final result = await _pull(
    context,
    transfers,
    FileTransferPlan(
      deviceId: device.id,
      direction: .pull,
      items: [
        FileTransferSelection(
          source: file.path!,
          destination: p.join(directory, file.name),
        ),
      ],
      destination: privateCache ? .privateCache : .localPath,
    ),
    current: current,
  );
  if (result == null || !context.mounted || !current()) return;
  final transferId = result.transferId;
  if (privateCache && transferId != null && transferId.isNotEmpty) {
    ReceiveContentRoute(
      taskId: transferId,
      share: share,
      $extra: openAfterTransfer ? true : null,
    ).push<void>(context);
    return;
  }
  feedback(
    context,
    share
        ? context.l10n.filesRetrievingForShare
        : privateCache
        ? context.l10n.filesRetrievingToCache
        : context.l10n.filesTransferStarted,
  );
  TransferCenterRoute().push<void>(context);
}

Future<void> retrieveSelection(
  BuildContext context,
  WidgetRef ref,
  DeviceSnapshot device,
  List<({String? path, String name, bool canOpen})> files, {
  bool Function()? canSubmit,
  bool canReduceSelection = false,
}) async {
  if (files.isEmpty) return;
  final transfers = ref.read(fileTransfersProvider);
  final admission = ref.read(deviceReadinessProvider(device.id));
  bool current() =>
      context.mounted && identical(ref.read(fileTransfersProvider), transfers);
  bool ready() =>
      current() &&
      ref.read(deviceReadinessProvider(device.id)).ready &&
      ref.read(deviceReadinessProvider(device.id)) == admission &&
      (canSubmit?.call() ?? true);
  if (!ready()) {
    // 相册的取回按钮不随连接禁用；断开时说明原因，不能毫无反应。
    // 文件页另有不可提交的原因，由它的批量栏显示。
    if (current() && !ref.read(deviceReadinessProvider(device.id)).ready) {
      feedback(context, context.l10n.filesRetrieveDisconnected);
    }
    return;
  }
  if (files.any((file) => !file.canOpen || file.path?.isNotEmpty != true)) {
    feedback(context, context.l10n.filesSomeCantOpen);
    return;
  }
  final privateCache = Platform.isAndroid || Platform.isIOS;
  final directory = privateCache
      ? (await receivedDirectory()).path
      : await DocumentPicker.pickLocalDirectory(
          dialogTitle: context.l10n.filesSaveOriginalsTitle(files.length),
        );
  if (directory == null || !context.mounted) return;
  if (!ready()) {
    if (current() &&
        ref.read(deviceReadinessProvider(device.id)) != admission) {
      feedback(context, context.l10n.filesRetrieveDisconnected);
    }
    return;
  }
  final result = await _pull(
    context,
    transfers,
    FileTransferPlan(
      deviceId: device.id,
      direction: .pull,
      items: [
        for (final file in files)
          FileTransferSelection(
            source: file.path!,
            destination: p.join(directory, file.name),
          ),
      ],
      destination: privateCache ? .privateCache : .localPath,
    ),
    canReduceSelection: canReduceSelection,
    current: current,
  );
  if (result != null && context.mounted && current()) {
    TransferCenterRoute().push<void>(context);
  }
}

Future<FileTransferSubmission?> _pull(
  BuildContext context,
  FileTransfers transfers,
  FileTransferPlan plan, {
  bool canReduceSelection = false,
  required bool Function() current,
}) async {
  try {
    return await transfers.startTransfer(plan);
  } catch (error) {
    if (context.mounted && current()) {
      if (isMediaCacheAdmissionFailure(error)) {
        await showMediaCacheAdmissionFailure(
          context,
          error,
          canReduceSelection: canReduceSelection,
          onOpenPhone: () {
            if (context.mounted && current()) {
              openRemoteRoute(context, deviceId: plan.deviceId);
            }
          },
        );
      } else {
        feedback(
          context,
          failureMessage(
            error,
            fallback: context.l10n.filesRetrieveStartFailed,
          ),
        );
      }
    }
    return null;
  }
}
