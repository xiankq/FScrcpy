import 'dart:convert';

import 'package:scrcpy_connect/widgets/content_arrival.dart';
import 'package:scrcpy_connect/core/errors/failure_message.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:scrcpy_connect/core/devices/models/device_snapshot.dart';
import 'package:scrcpy_connect/core/files/file_search.dart';
import 'package:scrcpy_connect/core/files/file_search_notifier.dart';
import 'package:scrcpy_connect/core/files/models/file_catalog_entry.dart';
import 'package:scrcpy_connect/pages/files/search/widgets/file_search_controls.dart';
import 'package:scrcpy_connect/pages/files/search/widgets/file_search_result_row.dart';
import 'package:scrcpy_connect/router/app_router.dart';
import 'package:scrcpy_connect/styles/generated/design_tokens.g.dart';
import 'package:scrcpy_connect/widgets/grouped_list_segment.dart';
import 'package:scrcpy_connect/widgets/list_row.dart';
import 'package:scrcpy_connect/styles/theme.dart';
import 'package:scrcpy_connect/widgets/buttons.dart';
import 'package:scrcpy_connect/widgets/input_field.dart';
import 'package:scrcpy_connect/widgets/section_title.dart';
import 'package:scrcpy_connect/widgets/content.dart';
import 'package:scrcpy_connect/widgets/file_browser.dart';
import 'package:scrcpy_connect/widgets/loading_skeleton.dart';
import 'package:scrcpy_connect/widgets/page_chrome.dart';
import 'package:scrcpy_connect/widgets/page_frame.dart';
import 'package:scrcpy_connect/widgets/state_note.dart';
import 'package:scrcpy_connect/styles/locale.dart';

class FileSearchPage extends HookConsumerWidget {
  const FileSearchPage({
    super.key,
    required this.device,
    this.initialPath = '/sdcard',
    this.initialQuery = '',
  });
  final DeviceSnapshot device;
  final String initialPath;
  final String initialQuery;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final query = useTextEditingController(text: initialQuery);
    useListenable(query);
    final filter = useState(FileCatalogFilter.all);
    final entireStorage = useState(false);
    final scopePath = entireStorage.value ? '/sdcard' : initialPath;
    final scope = useMemoized(Object.new, [device.id]);
    final provider = fileSearchProvider(device.id, scope: scope);
    final operation = ref.read(provider.notifier);
    final searchState = ref.watch(provider);
    final result = searchState.result;
    final entries = result?.entries ?? const [];
    final issues = result?.issues ?? const [];
    final status = result?.status ?? FileSearchStatus.unknown;
    final dirty =
        result != null &&
        (result.query != query.text.trim() ||
            result.filter != filter.value ||
            result.path != scopePath);
    final tooLong = utf8.encode(query.text.trim()).length > 256;
    final canSearch =
        !tooLong && (query.text.trim().isNotEmpty || filter.value != .all);
    final running = searchState.running;
    Future<void> search() async {
      FocusScope.of(context).unfocus();
      await operation.start(query.text.trim(), filter.value, path: scopePath);
    }

    final colors = AppColors.of(context);
    final type = AppTypography.of(context);
    final note = type.footnote.copyWith(color: colors.textSecondary);
    final trailingCount =
        (result == null ? 0 : issues.length) +
        (result != null && entries.isEmpty && !running ? 1 : 0);
    return PageFrame(
      title: context.l10n.filesSearchFiles,
      bottom: AppButton(
        label: searchState.stopping
            ? context.l10n.filesStopping
            : searchState.starting
            ? context.l10n.filesSearchStarting
            : running
            ? context.l10n.filesStopSearch
            : context.l10n.filesSearch,
        role: AppButtonRole.primary,
        expand: true,
        onPressed: running
            ? (searchState.stopping ? null : operation.cancel)
            : (canSearch ? search : null),
      ),
      child: CustomScrollView(
        slivers: [
          const PageChromeSliver(),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: DesignTokens.componentPagePadding,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AppTextField(
                    label: context.l10n.filesFileName,
                    controller: query,
                    maxLength: 256,
                    textInputAction: TextInputAction.search,
                    onSubmitted: (_) {
                      if (canSearch && !running) search();
                    },
                    hintText: context.l10n.filesFileNameHint,
                    errorText: tooLong ? context.l10n.filesSearchTooLong : null,
                  ),
                  const SizedBox(height: _controlGap),
                  FileSearchScopeSelector(
                    entireStorage: entireStorage.value,
                    onChanged: (entire) => entireStorage.value = entire,
                  ),
                  const SizedBox(height: _chipRowGap),
                  FileSearchTypeField(
                    value: filter.value,
                    onChanged: (next) => filter.value = next,
                  ),
                  if (!entireStorage.value && initialPath != '/sdcard')
                    Padding(
                      padding: const EdgeInsets.only(
                        top: DesignTokens.spacingSm,
                      ),
                      child: Text(
                        _currentDirectoryLine(scopePath),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: note,
                      ),
                    ),
                  if (result != null) ...[
                    SectionTitle(_searchStatusTitle(status, entries.length)),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(
                        DesignTokens.componentListHeaderPadding,
                        0,
                        DesignTokens.componentListHeaderPadding,
                        DesignTokens.spacingSm,
                      ),
                      child: Text(
                        _checkedRangeLine(
                          result,
                          status,
                          issues,
                          scopeLabel: _submittedScopeLabel(result),
                        ),
                        style: note,
                      ),
                    ),
                  ],
                  if (dirty)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(
                        DesignTokens.componentListHeaderPadding,
                        0,
                        DesignTokens.componentListHeaderPadding,
                        DesignTokens.spacingSm,
                      ),
                      child: Text(_dirtyLine(result), style: note),
                    ),
                  if (searchState.error != null) ...[
                    StateNote(searchState.error!),
                    if (searchState.searchId != null)
                      AppButton(
                        label: context.l10n.filesRefreshSearchResults,
                        role: AppButtonRole.secondaryOnPage,
                        size: AppButtonSize.section,
                        onPressed: operation.refresh,
                      ),
                  ],
                ],
              ),
            ),
          ),
          ContentArrival(
            sliver: true,
            state: result != null,
            waiting: searchState.starting && result == null,
            child: SliverMainAxisGroup(
              slivers: [
                if (searchState.starting && result == null)
                  const SliverPadding(
                    padding: EdgeInsets.fromLTRB(
                      DesignTokens.componentPagePadding,
                      DesignTokens.componentListSectionGap,
                      DesignTokens.componentPagePadding,
                      0,
                    ),
                    sliver: SliverToBoxAdapter(
                      child: SkeletonRows(
                        height: DesignTokens.componentListRowHeight,
                        trailing: true,
                      ),
                    ),
                  )
                else if (result == null && searchState.error == null)
                  SliverFillRemaining(
                    hasScrollBody: false,
                    child: EmptyContent(
                      icon: AppIcons.search,

                      scene: EmptyScene.pulse,
                      title: context.l10n.filesSearchEmptyTitle,
                      message: context.l10n.filesSearchEmptyMessage,
                    ),
                  )
                else ...[
                  SliverPadding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: DesignTokens.componentPagePadding,
                    ),
                    sliver: SliverList.builder(
                      itemCount: entries.length,
                      itemBuilder: (context, index) {
                        final file = entries[index];
                        final path = file.path ?? '';
                        final folder = file.isDirectory;
                        return GroupedListSegment.at(
                          key: ValueKey(('search-result', path)),
                          index: index,
                          count: entries.length,
                          separatorIndent: tileRowSeparatorIndent,
                          child: FileSearchResultRow(
                            file: file,
                            folder: folder,
                            onTap: !file.canOpen || path.isEmpty
                                ? null
                                : () {
                                    if (folder) {
                                      FilesRoute(
                                        deviceId: device.id,
                                        path: path,
                                      ).push<void>(context);
                                    } else {
                                      FileDetailsRoute(
                                        deviceId: device.id,
                                        path: path,
                                      ).push<void>(context);
                                    }
                                  },
                            unavailableReason: file.canOpen && path.isNotEmpty
                                ? null
                                : fileUnavailableReason(file),
                          ),
                        );
                      },
                    ),
                  ),
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(
                      DesignTokens.componentPagePadding,
                      DesignTokens.spacingSm,
                      DesignTokens.componentPagePadding,
                      DesignTokens.spacingLg,
                    ),
                    sliver: SliverList.builder(
                      itemCount: trailingCount,
                      itemBuilder: (context, index) {
                        if (index < issues.length) {
                          final issue = issues[index];
                          return StateNote(
                            '${issue.path}\n${failureCodeMessage(issue.code, fallback: context.l10n.filesSearchLocationFailed)}',
                          );
                        }
                        return Padding(
                          padding: const EdgeInsets.symmetric(
                            vertical: DesignTokens.spacingLg,
                          ),
                          child: Text(
                            result?.status == .completed
                                ? context.l10n.filesNoMatchingFiles
                                : context.l10n.filesNoMatchesInScope,
                            textAlign: TextAlign.center,
                            style: note,
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ],
            ),
          ),
          const PageChromeBottomSliver(),
        ],
      ),
    );
  }
}

/// 名称输入框与条件 chip 之间、两行 chip 之间的间距（Ardot F3 2:1400）。
const _controlGap = DesignTokens.spacingMd;
const _chipRowGap = DesignTokens.spacingSm;

String _submittedScopeLabel(FileSearchSnapshot result) =>
    result.path == '/sdcard'
    ? l10n.filesInternalStorage
    : l10n.filesCurrentFolderAndSubfolders;

String _searchStatusTitle(FileSearchStatus status, int count) =>
    switch (status) {
      .completed => l10n.filesSearchCompleted(count),
      .partial => l10n.filesSearchPartial(count),
      .cancelled => l10n.filesSearchCancelled(count),
      .failed => l10n.filesSearchFailed(count),
      .unknown || .running => l10n.filesSearchRunning(count),
    };

String _checkedRangeLine(
  FileSearchSnapshot result,
  FileSearchStatus status,
  List<FileCatalogIssue> issues, {
  required String scopeLabel,
}) {
  final directories = result.visitedDirectories;
  final entries = result.visitedEntries;
  final skipped = issues
      .where((issue) => issue.code == 'permission_denied')
      .length;
  final base = l10n.filesSearchChecked(
    scopeLabel,
    _countLabel(directories),
    _countLabel(entries),
  );
  final current = result.currentDirectory;
  if (status == .running && current.isNotEmpty) {
    final checked = _currentDirectoryLabel(current);
    return checked.isEmpty
        ? base
        : '$base\n${l10n.filesSearchCheckingPath(checked)}';
  }
  if (issues.isEmpty) {
    return status == .running ? '$base\n${l10n.filesSearchResultsGrow}' : base;
  }
  if (skipped > 0 && (status == .cancelled || status == .partial)) {
    return '$base\n${l10n.filesSearchSkippedRestUnsearched(skipped)}';
  }
  if (skipped > 0) {
    return '$base\n${l10n.filesSearchSkippedIncomplete(skipped)}';
  }
  if (status == .cancelled || status == .partial) {
    return '$base\n${l10n.filesSearchRestUnsearched}';
  }
  return '$base\n${l10n.filesSearchIssues(issues.length)}';
}

String _countLabel(Object? value) {
  final text = value?.toString() ?? '0';
  final number = int.tryParse(text);
  if (number == null) return text;
  final digits = number.toString();
  final output = StringBuffer();
  for (var index = 0; index < digits.length; index++) {
    if (index > 0 && (digits.length - index) % 3 == 0) output.write(',');
    output.write(digits[index]);
  }
  return output.toString();
}

String _dirtyLine(FileSearchSnapshot? result) {
  final previous = result?.query.trim() ?? '';
  return previous.isEmpty
      ? l10n.filesSearchCriteriaChanged
      : l10n.filesSearchCriteriaChangedFrom(previous);
}

String _currentDirectoryLine(String path) {
  if (path == '/sdcard') return l10n.filesCurrentFolderStorageRoot;
  final crumbs = fileBreadcrumbs(path);
  final labels = path.startsWith('/sdcard/')
      ? crumbs.skip(1).map((crumb) => crumb.label)
      : crumbs.map((crumb) => crumb.label);
  return l10n.filesCurrentFolderPath(labels.join(' / '));
}

String _currentDirectoryLabel(String path) {
  if (path == '/sdcard') return l10n.filesInternalStorage;
  final crumbs = fileBreadcrumbs(path);
  if (path.startsWith('/sdcard/')) {
    return crumbs.skip(1).map((crumb) => crumb.label).join(' / ');
  }
  return crumbs.map((crumb) => crumb.label).join(' / ');
}
