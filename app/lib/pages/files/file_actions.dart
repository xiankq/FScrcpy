import 'dart:io';

import 'package:scrcpy_connect/core/errors/failure_message.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:scrcpy_connect/core/devices/models/device_snapshot.dart';
import 'package:scrcpy_connect/core/files/file_local_directories.dart';
import 'package:scrcpy_connect/core/files/file_transfers.dart';
import 'package:scrcpy_connect/core/files/models/file_catalog_entry.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:scrcpy_connect/core/devices/device_readiness_provider.dart';
import 'package:scrcpy_connect/core/files/file_capabilities_provider.dart';
import 'package:scrcpy_connect/router/app_router.dart';
import 'package:scrcpy_connect/router/navigation.dart';
import 'package:scrcpy_connect/widgets/dialogs.dart';
import 'package:scrcpy_connect/widgets/documents/document_picker.dart';
import 'package:scrcpy_connect/widgets/documents/system_file_share_form.dart';
import 'package:scrcpy_connect/widgets/file_browser.dart';
import 'package:scrcpy_connect/widgets/media_cache_blocker.dart';
import 'package:scrcpy_connect/styles/locale.dart';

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
  if (!ready()) return;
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
  if (!ready()) return;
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
  if (!ready()) return;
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
