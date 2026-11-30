import 'package:fscrcpy/core/errors/failure_message.dart';
import 'package:fscrcpy/core/devices/models/device_snapshot.dart';
import 'package:fscrcpy/core/files/models/file_transfer_plan.dart';
import 'package:fscrcpy/core/files/models/file_transfer_snapshot.dart';
import 'package:fscrcpy/core/settings/locale_format.dart';
import 'package:fscrcpy/widgets/device_labels.dart';
import 'package:fscrcpy/styles/locale.dart';

FileTransferSnapshot transferView(
  Iterable<DeviceSnapshot> devices,
  FileTransferSnapshot task,
) {
  final matches = devices.where((device) => device.id == task.deviceId);
  final name = matches.isEmpty
      ? task.deviceName ?? l10n.commonControlledDevice
      : deviceName(matches.first);
  final pulling = task.direction == FileTransferDirection.pull;
  final status = task.kind == .directory && task.status == .completed
      ? !task.treeVerified
            ? FileTransferStatus.finalizing
            : !task.canExport
            ? FileTransferStatus.partial
            : task.status
      : task.status;
  return task.copyWith(
    status: status,
    totalBytes: task.totalBytes ?? task.total,
    completedBytes: task.completedBytes ?? task.transferred,
    sourceLabel: task.sourceLabel ?? (pulling ? name : l10n.commonThisDevice),
    destinationLabel:
        task.destinationLabel ??
        (pulling
            ? task.destinationScope == .privateCache
                  ? l10n.commonLocalCache
                  : task.destination
            : name),
    localPath: pulling && task.status == .completed && task.canExport
        ? task.localPath ?? task.destination
        : null,
  );
}

bool transferStatusHasIssue(FileTransferStatus status) => switch (status) {
  .failed || .partialFailure || .partial || .interrupted || .paused => true,
  .unknown ||
  .queued ||
  .running ||
  .finalizing ||
  .cancelling ||
  .conflict ||
  .completed ||
  .skipped ||
  .cancelled ||
  .completedWithSkips => false,
};

/// 列表只显示远端设备，暂存位置的细节在详情页说明。
String transferListDirection(FileTransferSnapshot task, String deviceName) =>
    task.direction == .push
    ? l10n.commonTransferListPush(deviceName)
    : l10n.commonTransferListPull(deviceName);

/// 详情保留两端位置，并区分仍需保存到系统位置的私有暂存。
String transferDetailDirection(FileTransferSnapshot task, String deviceName) {
  if (task.direction == .push) {
    return l10n.commonTransferDetailPush(deviceName);
  }
  if (task.destinationScope == .privateCache) {
    return l10n.commonTransferDetailPullCache(deviceName);
  }
  return l10n.commonTransferDetailPull(deviceName);
}

String transferByteSummary(FileTransferSnapshot task) {
  final completed = (task.completedBytes ?? task.transferred);
  final total = (task.totalBytes ?? task.total);
  if ((total == null || total <= 0) && completed <= 0) return '';
  if (total == null || total <= 0) return bytes(completed);
  final share = ((completed / total) * 100).clamp(0, 100).floor();
  return '${bytes(completed)} / ${bytes(total)} · ${percent(share)}';
}

String transferResultSize(FileTransferSnapshot task) {
  final completed = (task.completedBytes ?? task.transferred);
  final total = (task.totalBytes ?? task.total) ?? 0;
  final actual = completed > 0 ? completed : total;
  return actual > 0 ? bytes(actual) : '';
}

/// Details can provide guidance without repeating native or persisted text.
String transferIssueMessage(FileTransferSnapshot task) {
  if (task.cleanupPending || task.errorCode == 'result_unknown') {
    return l10n.commonTransferUnknownResult;
  }
  return failureCodeMessage(
    task.errorCode,
    fallback: switch (task.status) {
      .paused => l10n.commonTransferPausedHint,
      .interrupted => l10n.commonTransferInterruptedHint,
      .partial || .partialFailure => l10n.commonTransferPartialHint,
      _ => l10n.commonTransferFailedHint,
    },
  );
}

/// 状态行统一呈现进度与结果；结束后显示实际字节，执行中补充进度条对应的百分比。
String transferStatusDescription(FileTransferSnapshot task) {
  if (task.errorCode == 'result_unknown' || task.cleanupPending) {
    return l10n.commonTransferResultPending;
  }
  final status = task.status;
  final progress = transferByteSummary(task);
  switch (status) {
    case .failed:
      return l10n.commonTransferFailed;
    case .interrupted:
      return transferAwaitsReconnect(status, task.errorCode)
          ? l10n.commonTransferAwaitingReconnect
          : l10n.commonTransferInterruptedKept;
    case .cancelled:
      return l10n.commonTransferStoppedKept;
    case .completed:
      final size = transferResultSize(task);
      return size.isEmpty
          ? statusText(status.name)
          : l10n.commonTransferCompletedSize(size);
    case .completedWithSkips:
      final size = transferResultSize(task);
      return size.isEmpty
          ? l10n.commonTransferCompletedSkipped
          : l10n.commonTransferCompletedSkippedSize(size);
    case .partial:
      return progress.isEmpty
          ? l10n.commonTransferPartialCheck
          : l10n.commonTransferPartialProgress(progress);
    case .partialFailure:
      return progress.isEmpty
          ? l10n.commonTransferPartialFailureCheck
          : l10n.commonTransferPartialFailureProgress(progress);
    case .queued:
    case .running:
    case .finalizing:
    case .cancelling:
      return progress.isEmpty
          ? statusText(status.name)
          : '${statusText(status.name)} · $progress';
    default:
      return progress.isEmpty
          ? statusText(status.name)
          : '${statusText(status.name)} · $progress';
  }
}
