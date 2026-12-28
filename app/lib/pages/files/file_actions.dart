import 'dart:async';
import 'dart:io';

import 'package:fscrcpy/core/errors/failure_message.dart';
import 'package:fscrcpy/core/errors/request_failure.dart';
import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:fscrcpy/core/devices/models/device_snapshot.dart';
import 'package:fscrcpy/core/files/file_local_directories.dart';
import 'package:fscrcpy/core/files/file_paths.dart';
import 'package:fscrcpy/core/files/saved_copies.dart';
import 'package:fscrcpy/core/files/file_transfers.dart';
import 'package:fscrcpy/core/files/models/file_catalog_entry.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:fscrcpy/core/devices/device_readiness_provider.dart';
import 'package:fscrcpy/core/files/file_capabilities_provider.dart';
import 'package:fscrcpy/core/settings/preferences_notifier.dart';
import 'package:fscrcpy/pages/transfers/transfer_feedback.dart';
import 'package:fscrcpy/router/app_router.dart';
import 'package:fscrcpy/router/navigation.dart';
import 'package:fscrcpy/widgets/dialogs.dart';
import 'package:fscrcpy/widgets/documents/document_picker.dart';
import 'package:fscrcpy/widgets/documents/system_file_share_form.dart';
import 'package:fscrcpy/widgets/file_browser.dart';
import 'package:fscrcpy/widgets/media_cache_blocker.dart';
import 'package:fscrcpy/styles/locale.dart';

/// 一个可取回的条目；[canOpen] 为假时整批都不提交。
typedef RetrievableFile = ({String? path, String name, bool canOpen});

RetrievableFile retrievable(FileCatalogEntry file) =>
    (path: file.path, name: file.name, canOpen: fileCanOpen(file));

/// 用本机应用打开或分享：先取一份到私有暂存，完成后交给系统。
Future<void> openRemoteFile(
  BuildContext context,
  WidgetRef ref,
  DeviceSnapshot device,
  FileCatalogEntry file, {
  bool share = false,
}) async {
  if (share && !supportsSystemFileShare) {
    feedback(context, context.l10n.filesShareUnsupported);
    return;
  }
  if (!fileCanOpen(file)) {
    feedback(context, fileUnavailableReason(file));
    return;
  }
  final session = _RetrieveSession(context, ref, device);
  if (!session.ready()) return;
  final directory = (await receivedDirectory()).path;
  if (!context.mounted || !session.ready()) return;
  final result = await _pull(
    context,
    session,
    [retrievable(file)],
    directory,
    destination: .privateCache,
  );
  final transferId = result?.transferId;
  if (transferId == null || transferId.isEmpty) return;
  if (!context.mounted || !session.current()) return;
  unawaited(
    ReceiveContentRoute(
      taskId: transferId,
      share: share,
      $extra: share ? null : true,
    ).push<void>(context),
  );
}

/// 把原件存到本机：默认进「下载」，提交后留在原页，结束时提示位置和下一步。
///
/// [chooseLocation] 只改这一次的位置，仅桌面提供。
Future<bool> retrieveFiles(
  BuildContext context,
  WidgetRef ref,
  DeviceSnapshot device,
  List<RetrievableFile> files, {
  bool chooseLocation = false,
  bool waitForTransfer = false,
  bool Function()? canSubmit,
  bool canReduceSelection = false,
}) async {
  if (files.isEmpty) return false;
  final session = _RetrieveSession(context, ref, device, canSubmit: canSubmit);
  if (!session.ready()) return false;
  if (files.any((file) => !file.canOpen || file.path?.isNotEmpty != true)) {
    feedback(context, context.l10n.filesSomeCantOpen);
    return false;
  }
  final String directory;
  if (!SavedCopies.direct) {
    directory = (await receivedDirectory()).path;
  } else {
    String? target;
    if (!chooseLocation) {
      try {
        target = await SavedCopies.directory(
          ref.read(preferencesProvider).values.saveDirectory,
        );
      } on RequestFailure {
        // 系统没有「下载」目录时改为让用户选，不让取回停在这里。
      }
      if (!context.mounted) return false;
    }
    target ??= await DocumentPicker.pickLocalDirectory(
      dialogTitle: context.l10n.filesChooseSaveLocation,
    );
    if (target == null) return false;
    directory = target;
  }
  if (!context.mounted || !session.ready()) return false;
  // 枚举目录期间用户可以离页。提交成功后仍须把原件交给系统。
  final notices = TransferNotices.of(context);
  final result = await _pull(
    context,
    session,
    files,
    directory,
    destination: SavedCopies.direct ? .localPath : .privateCache,
    canReduceSelection: canReduceSelection,
  );
  if (result == null) return false;
  final finished = notices.follow(
    result,
    direction: .pull,
    count: files.length,
    folder: savedFolderLabel(directory),
  );
  // 预览页等待同一批次完成再开放取回操作。文件列表在提交后即可退出选择。
  if (waitForTransfer) {
    await finished;
  } else {
    unawaited(finished);
  }
  return true;
}

/// 没有指定目录时，发到手机的「下载」：手机上的文件应用和浏览器都从这里找。
const phoneDownloads = '/sdcard/Download';

/// 本机可以整个文件夹发送的平台；iOS 的系统选择器不给出文件夹路径。
bool get supportsFolderSend => !Platform.isIOS;
bool get reviewsFolderBeforeSending => Platform.isAndroid;

/// 选文件并发到手机的 [destination]，提交后留在原页。[folder] 改为选一个文件夹。
Future<void> pickAndSend(
  BuildContext context,
  WidgetRef ref,
  DeviceSnapshot device, {
  String destination = phoneDownloads,
  bool folder = false,
}) async {
  if (folder && reviewsFolderBeforeSending) {
    // Android 只给文件夹授权，要先读进本机暂存并让用户核对内容。
    await DocumentImportRoute(
      deviceId: device.id,
      destination: destination,
    ).push<bool>(context);
    return;
  }
  final List<String> paths;
  if (folder) {
    final chosen = await DocumentPicker.pickLocalDirectory(
      dialogTitle: context.l10n.filesChooseFolderToSend,
    );
    if (chosen == null) return;
    paths = [chosen];
  } else {
    final chosen = await FilePicker.pickFiles();
    if (chosen.isEmpty) return;
    paths = [for (final file in chosen) ?file.path];
  }
  if (!context.mounted) return;
  await sendPaths(context, ref, device, paths, destination: destination);
}

/// 把本机的文件或文件夹发到手机；选择器、拖放和菜单栏共用。
Future<bool> sendPaths(
  BuildContext context,
  WidgetRef ref,
  DeviceSnapshot device,
  List<String> paths, {
  String destination = phoneDownloads,
}) async {
  final transfers = ref.read(fileTransfersProvider);
  if (!ref.read(deviceReadinessProvider(device.id)).ready) {
    feedback(context, context.l10n.filesSendDisconnected);
    return false;
  }
  if (paths.isEmpty) {
    feedback(context, context.l10n.filesSelectedUnreadable);
    return false;
  }
  final notices = TransferNotices.of(context);
  try {
    final submission = await transfers.startTransfer(
      FileTransferPlan(
        deviceId: device.id,
        direction: .push,
        items: [
          for (final path in paths)
            FileTransferSelection(
              source: path,
              destination: p.posix.join(
                destination,
                FilePaths.name(p.basename(p.normalize(path))),
              ),
            ),
        ],
      ),
    );
    unawaited(
      notices.follow(
        submission,
        direction: .push,
        count: paths.length,
        folder: fileDirectoryLabel(destination),
      ),
    );
    return true;
  } catch (error) {
    if (context.mounted) {
      feedback(
        context,
        failureMessage(error, fallback: context.l10n.filesSendFailed),
        tone: BannerTone.error,
      );
    }
    return false;
  }
}

/// 一次取回认定的设备连接和能力；等待选位置期间换过就不再提交。
final class _RetrieveSession {
  _RetrieveSession(this._context, this._ref, this.device, {this._canSubmit})
    : transfers = _ref.read(fileTransfersProvider),
      _admission = _ref.read(deviceReadinessProvider(device.id));

  final BuildContext _context;
  final WidgetRef _ref;
  final DeviceSnapshot device;
  final FileTransfers transfers;
  final DeviceReadiness _admission;
  final bool Function()? _canSubmit;

  bool current() =>
      _context.mounted &&
      identical(_ref.read(fileTransfersProvider), transfers);

  bool ready() {
    if (!current()) return false;
    final readiness = _ref.read(deviceReadinessProvider(device.id));
    if (!readiness.ready || readiness != _admission) {
      // 断开或换了连接要说明原因，不让按钮看起来毫无反应。
      feedback(_context, _context.l10n.filesRetrieveDisconnected);
      return false;
    }
    return _canSubmit?.call() ?? true;
  }
}

Future<FileTransferSubmission?> _pull(
  BuildContext context,
  _RetrieveSession session,
  List<RetrievableFile> files,
  String directory, {
  required FileTransferDestination destination,
  bool canReduceSelection = false,
}) async {
  try {
    return await session.transfers.startTransfer(
      FileTransferPlan(
        deviceId: session.device.id,
        direction: .pull,
        // 和浏览器下载一样，同名时另取新名字，不打断也不覆盖。
        conflict: .keepBoth,
        items: [
          for (final file in files)
            FileTransferSelection(
              source: file.path!,
              destination: p.join(directory, file.name),
            ),
        ],
        destination: destination,
      ),
    );
  } catch (error) {
    if (context.mounted && session.current()) {
      if (isMediaCacheAdmissionFailure(error)) {
        await showMediaCacheAdmissionFailure(
          context,
          error,
          canReduceSelection: canReduceSelection,
          onOpenPhone: () {
            if (context.mounted && session.current()) {
              openRemoteRoute(context, deviceId: session.device.id);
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
