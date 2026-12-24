import 'package:fscrcpy/core/settings/locale_format.dart';
import 'package:fscrcpy/styles/locale.dart';
import 'package:fscrcpy/core/errors/failure_message.dart';
import 'package:fscrcpy/core/files/models/file_kind.dart';

import 'models/file_browser.dart';

export 'models/file_browser.dart';

import 'package:fscrcpy/core/files/models/file_catalog_entry.dart';
import 'package:fscrcpy/core/settings/models/preferences.dart' show FileSortKey;

export 'package:fscrcpy/core/files/models/file_kind.dart';
export 'package:fscrcpy/core/settings/models/preferences.dart'
    show FileViewMode, FileSortKey;

DirectoryListing buildDirectoryListing({
  required List<FileCatalogEntry> entries,
  required FileTypeFilter typeFilter,
  required FileSortKey sortKey,
  required bool ascending,
}) {
  // 分类和名称归一化只做一次，比较器按预先算好的键排序。
  List<FileCatalogEntry> sorted(
    Iterable<FileCatalogEntry> source,
    FileSortKey key,
  ) {
    final rows = source.map((entry) {
      final name = entry.name.toLowerCase();
      final int? value = switch (key) {
        .name => null,
        .size => entry.size,
        .modified => entry.modified,
        .type => switch (fileKindOf(entry)) {
          FileKind.other => null,
          final kind => kind.index,
        },
      };
      return (entry: entry, name: name, value: value);
    }).toList();
    rows.sort((a, b) {
      final left = a.value, right = b.value;
      // 无论升降序，缺失的元数据都排在有值的项目后面。
      if (left == null && right != null) return 1;
      if (left != null && right == null) return -1;
      final order = key == FileSortKey.name
          ? a.name.compareTo(b.name)
          : left == null
          ? 0
          : left.compareTo(right!);
      if (order != 0) return ascending ? order : -order;
      final name = a.name.compareTo(b.name);
      return name != 0
          ? name
          : (a.entry.path ?? '').compareTo(b.entry.path ?? '');
    });
    return [for (final row in rows) row.entry];
  }

  final folders = sorted(
    entries.where((e) => e.isDirectory),
    sortKey == FileSortKey.type ? FileSortKey.name : sortKey,
  );
  final files = sorted(
    entries.where((e) => !e.isDirectory && fileMatchesType(e, typeFilter)),
    sortKey,
  );
  return DirectoryListing(folders: folders, files: files);
}

bool fileMatchesType(FileCatalogEntry entry, FileTypeFilter filter) =>
    switch (filter) {
      FileTypeFilter.all => true,
      FileTypeFilter.documents => fileKindOf(entry) == FileKind.documents,
      FileTypeFilter.images => fileKindOf(entry) == FileKind.images,
      FileTypeFilter.videos => fileKindOf(entry) == FileKind.videos,
      FileTypeFilter.audio => fileKindOf(entry) == FileKind.audio,
    };

FileKind fileKindOf(FileCatalogEntry entry) =>
    FileKind.classify(name: entry.name, mime: entry.mime);

List<FileBreadcrumb> fileBreadcrumbs(String path) {
  final normalized = path == '/' ? path : path.replaceFirst(RegExp(r'/$'), '');
  if (normalized == '/sdcard' || normalized.startsWith('/sdcard/')) {
    final crumbs = [(label: l10n.commonInternalStorage, path: '/sdcard')];
    for (final segment
        in normalized
            .substring('/sdcard'.length)
            .split('/')
            .where((part) => part.isNotEmpty)) {
      final previous = crumbs.last.path;
      crumbs.add((label: segment, path: '$previous/$segment'));
    }
    return crumbs;
  }
  if (normalized == '/') {
    return [(label: l10n.commonDeviceRoot, path: '/')];
  }
  final crumbs = <FileBreadcrumb>[(label: l10n.commonDeviceFiles, path: '/')];
  for (final segment
      in normalized.split('/').where((part) => part.isNotEmpty)) {
    crumbs.add((
      label: segment,
      path: '${crumbs.last.path}/$segment'.replaceFirst('//', '/'),
    ));
  }
  return crumbs;
}

String? fileParentPath(String path) {
  final normalized = path == '/' ? path : path.replaceFirst(RegExp(r'/$'), '');
  if (normalized == '/' || normalized == '/sdcard') return null;
  final separator = normalized.lastIndexOf('/');
  return separator <= 0 ? '/' : normalized.substring(0, separator);
}

String fileModifiedLabel(FileCatalogEntry entry) {
  final seconds = entry.modified;
  if (seconds == null || seconds <= 0) return '';
  final date = DateTime.fromMillisecondsSinceEpoch(
    (seconds * 1000).round(),
    isUtc: true,
  ).toLocal();
  return formatDate(date);
}

String fileRecentModifiedLabel(FileCatalogEntry entry) {
  final seconds = entry.modified;
  if (seconds == null || seconds <= 0) return '';
  final date = DateTime.fromMillisecondsSinceEpoch(
    (seconds * 1000).round(),
    isUtc: true,
  ).toLocal();
  return formatMonthDay(date);
}

String fileSizeLabel(Object? input) => bytes(input, decimals: 2);

String fileDirectoryLabel(String path) {
  if (path == '/sdcard') return l10n.commonInternalStorageRoot;
  final crumbs = fileBreadcrumbs(path);
  return crumbs.isEmpty ? path : crumbs.last.label;
}

bool fileCanOpen(FileCatalogEntry file) =>
    file.path?.isNotEmpty == true && file.canOpen;
bool fileCanManage(FileCatalogEntry file) =>
    file.path?.isNotEmpty == true && file.canManage;
String fileUnavailableReason(FileCatalogEntry file) =>
    failureCodeMessage(file.errorCode, fallback: l10n.commonFileUnavailable);
