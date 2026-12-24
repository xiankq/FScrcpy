import 'dart:async';

import 'package:fscrcpy/widgets/content_arrival.dart';
import 'package:fscrcpy/core/errors/failure_message.dart';
import 'package:material_ui/material_ui.dart';
import 'package:fscrcpy/widgets/glass/glass_tooltip.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart' as liquid;
import 'package:flutter/services.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:path/path.dart' as p;
import 'package:fscrcpy/core/devices/device_list_notifier.dart';
import 'package:fscrcpy/core/devices/device_query_provider.dart';
import 'package:fscrcpy/core/devices/device_readiness_provider.dart';
import 'package:fscrcpy/core/devices/models/device_snapshot.dart';
import 'package:fscrcpy/core/files/file_capabilities_provider.dart';
import 'package:fscrcpy/core/files/file_directory_notifier.dart';
import 'package:fscrcpy/core/files/file_mutations.dart';
import 'package:fscrcpy/core/files/models/file_catalog_entry.dart';
import 'package:fscrcpy/core/settings/models/preferences.dart';
import 'package:fscrcpy/core/settings/preferences_notifier.dart';
import 'package:fscrcpy/pages/files/file_actions.dart';
import 'package:fscrcpy/pages/files/file_actions_notifier.dart';
import 'package:fscrcpy/pages/files/widgets/file_breadcrumbs.dart';
import 'package:fscrcpy/pages/files/widgets/file_browser_entry.dart';
import 'package:fscrcpy/pages/files/widgets/file_entry_sliver.dart';
import 'package:fscrcpy/pages/files/widgets/file_selection_bar.dart';
import 'package:fscrcpy/pages/files/widgets/file_type_filter_grid.dart';
import 'package:fscrcpy/pages/files/widgets/file_view_menu.dart';
import 'package:fscrcpy/router/app_router.dart';
import 'package:fscrcpy/styles/generated/design_tokens.g.dart';
import 'package:fscrcpy/styles/theme.dart';
import 'package:fscrcpy/widgets/buttons.dart';
import 'package:fscrcpy/widgets/content.dart';
import 'package:fscrcpy/widgets/device_labels.dart';
import 'package:fscrcpy/widgets/devices/device_source_row.dart';
import 'package:fscrcpy/widgets/dialogs.dart';
import 'package:fscrcpy/widgets/file_browser.dart';
import 'package:fscrcpy/widgets/glass/glass_action_bar.dart';
import 'package:fscrcpy/widgets/glass/glass_menu.dart';
import 'package:fscrcpy/widgets/glass/glass_overlays.dart';
import 'package:fscrcpy/widgets/loading_skeleton.dart';
import 'package:fscrcpy/widgets/page_chrome.dart';
import 'package:fscrcpy/widgets/page_frame.dart';
import 'package:fscrcpy/widgets/section_title.dart';
import 'package:fscrcpy/widgets/state_note.dart';
import 'package:fscrcpy/styles/locale.dart';

class FilesPage extends HookConsumerWidget {
  const FilesPage({
    super.key,
    required this.device,
    this.initialPath = '/sdcard',
  });

  final DeviceSnapshot device;
  final String initialPath;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(
      preferencesProvider.select((state) => state.values),
    );
    final viewMode = settings.fileViewMode;
    final sortKey = settings.fileSortKey;
    final ascending = settings.fileSortAscending;
    final path = useState(initialPath);
    final selected = useState<Map<String, FileCatalogEntry>>({});
    final selecting = useState(false);
    final selectionMenu = useMemoized(liquid.GlassMenuController.new);
    final sourceId = device.id;
    final directorySource = ref.watch(fileDirectoriesProvider);
    final ancestors = useMemoized(() => <String>[], [
      sourceId,
      directorySource,
    ]);
    final mutations = ref.watch(fileMutationsProvider);
    final transfers = ref.watch(fileTransfersProvider);
    final owner = useMemoized(Object.new, [
      directorySource,
      mutations,
      transfers,
      device.id,
      device.guid,
      device.serial,
      path.value,
    ]);
    final currentOwner = useRef(owner)..value = owner;
    bool ownsView() => context.mounted && identical(currentOwner.value, owner);
    final currentDevice = ref.watch(
      deviceListProvider.select(
        (state) =>
            state.devices.where((item) => item.id == sourceId).firstOrNull,
      ),
    );
    final connected = ref.watch(deviceReadinessProvider(sourceId)).ready;
    final queryProvider = fileDirectoryProvider((
      deviceId: sourceId,
      path: path.value,
    ));
    final query = ref.watch(queryProvider);
    // 保留已经浏览过的祖先目录，随导航路径收拢并由页面释放。
    for (final ancestor in ancestors) {
      ref.listen(
        fileDirectoryProvider((deviceId: sourceId, path: ancestor)),
        (_, _) {},
      );
    }
    Future<void> refresh() => ref.read(queryProvider.notifier).refresh();
    final verified = connected && query.verified;
    bool selectionVerified() {
      final observed = {
        for (final entry in query.data?.entries ?? const <FileCatalogEntry>[])
          (entry.path ?? ''): entry,
      };
      return selected.value.keys.every((path) {
        final current = observed[path];
        final previous = selected.value[path];
        return current != null &&
            previous != null &&
            fileCanManage(current) &&
            _sameObservedFile(previous, current);
      });
    }

    bool canSubmit() {
      if (!ownsView() ||
          !identical(ref.read(fileDirectoriesProvider), directorySource) ||
          !identical(ref.read(fileMutationsProvider), mutations) ||
          !identical(ref.read(fileTransfersProvider), transfers)) {
        return false;
      }
      return ref.read(deviceReadinessProvider(sourceId)).ready &&
          ref.read(queryProvider).verified &&
          (!selecting.value || selectionVerified());
    }

    useEffect(() {
      selected.value = {};
      selecting.value = false;
      return null;
    }, [owner]);
    final actionScope = useMemoized(Object.new);
    final actionsProvider = fileActionsProvider((
      deviceId: sourceId,
      path: path.value,
    ), scope: actionScope);
    final actionState = ref.watch(actionsProvider);
    final actions = ref.read(actionsProvider.notifier);
    ref.listen(actionsProvider, (_, next) {
      if (next.error case final error?) {
        feedback(context, context.text(error));
      }
    });
    final busy = actionState.busy;
    final rootFilter = useState(FileTypeFilter.all);
    final atStorageRoot = path.value == '/sdcard';
    final capacity = atStorageRoot && connected
        ? ref
              .watch(
                sharedStorageCapacityProvider(
                  sourceId,
                  connectionId: currentDevice?.connectionId,
                ),
              )
              .asData
              ?.value
              .value
        : null;
    final capacityLabel = switch (capacity) {
      (totalBytes: final total?, availableBytes: final available?) =>
        context.l10n.filesStorageAvailable(
          fileSizeLabel(available),
          fileSizeLabel(total),
        ),
      _ => null,
    };
    final typeFilter = atStorageRoot ? rootFilter.value : FileTypeFilter.all;

    Future<bool> mutate(Future<bool> Function() action) async {
      if (!ownsView()) return false;
      if (!canSubmit()) {
        feedback(context, context.l10n.filesRefreshNeedsConnection);
        return false;
      }
      final completed = await action();
      if (!ownsView()) return false;
      if (completed) selected.value = {};
      return completed;
    }

    void openDirectory(String next) {
      final current = path.value;
      final goingUp = p.posix.isWithin(next, current);
      if (selecting.value || next == current || (!goingUp && !verified)) {
        return;
      }
      ancestors.removeWhere((ancestor) => !p.posix.isWithin(ancestor, next));
      if (p.posix.isWithin(current, next)) ancestors.add(current);
      path.value = next;
      selected.value = {};
    }

    Future<void> updateBrowserPreferences(PreferenceChanges patch) async {
      try {
        await ref.read(preferencesProvider.notifier).update(patch);
      } catch (error) {
        if (context.mounted) {
          feedback(
            context,
            failureMessage(
              error,
              fallback: context.l10n.filesOpenLocationFailed,
            ),
          );
        }
      }
    }

    Future<void> openSend() async {
      if (!canSubmit()) return;
      final sent = await FileSendRoute(
        deviceId: device.id,
        path: path.value,
      ).push<bool>(context);
      if (context.mounted && sent == true) {
        const TransferCenterRoute().push<void>(context);
      }
    }

    void toggleEntry(FileCatalogEntry entry) {
      if (!fileCanManage(entry)) return;
      final entryPath = (entry.path ?? '');
      selecting.value = true;
      final next = Map.of(selected.value);
      if (next.containsKey(entryPath)) {
        next.remove(entryPath);
      } else {
        next[entryPath] = entry;
      }
      selected.value = next;
    }

    Future<void> renameEntry(FileCatalogEntry entry) async {
      final name = await askText(
        context,
        title: context.l10n.filesRename,
        initial: entry.name,
      );
      if (name == null || !context.mounted) return;
      if (name.isEmpty || name.contains('/') || name == '.' || name == '..') {
        feedback(context, context.l10n.filesNameInvalidChars);
        return;
      }
      if (entry case FileCatalogEntry(
        path: final path?,
        sourceStamp: final expected?,
      )) {
        await mutate(
          () => actions.rename((path: path, expected: expected), name),
        );
      } else if (ownsView()) {
        feedback(context, context.l10n.filesSelectionMissing);
      }
    }

    void exitSelection() {
      if (selectionMenu.isOpen) {
        selectionMenu.close();
        return;
      }
      selected.value = {};
      selecting.value = false;
    }

    final data = query.data;

    final all = data?.entries ?? const <FileCatalogEntry>[];
    useEffect(() {
      if (!verified || data == null || selected.value.isEmpty) return null;
      final observed = {for (final entry in all) (entry.path ?? ''): entry};
      final complete = !data.hasMore && !data.truncated;
      final invalid = selected.value.keys.where((path) {
        final entry = observed[path];
        if (entry == null) return complete;
        final previous = selected.value[path];
        return !fileCanManage(entry) ||
            previous != null && !_sameObservedFile(previous, entry);
      }).toSet();
      if (invalid.isNotEmpty) {
        scheduleMicrotask(() {
          if (context.mounted) {
            selected.value = Map.of(selected.value)
              ..removeWhere((path, _) => invalid.contains(path));
          }
        });
      }
      return null;
    }, [all, verified]);
    final listing = useMemoized(
      () => buildDirectoryListing(
        entries: all,
        typeFilter: typeFilter,
        sortKey: sortKey,
        ascending: ascending,
      ),
      [all, typeFilter, sortKey, ascending],
    );
    final hasFilter = typeFilter != FileTypeFilter.all;
    final unavailableFiles = listing.files.isEmpty && hasFilter;

    final chosen = selected.value.values.toList();
    final visible = useMemoized(
      () => listing.entries.where(fileCanManage).toList(),
      [listing],
    );
    final allSelected =
        visible.isNotEmpty &&
        visible.every(
          (entry) => selected.value.containsKey((entry.path ?? '')),
        );
    final retrievable =
        verified &&
        selectionVerified() &&
        !busy &&
        chosen.isNotEmpty &&
        chosen.every(fileCanOpen);
    final parentPath = fileParentPath(path.value);
    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.escape): () {
          if (selecting.value) exitSelection();
        },
      },
      child: Focus(
        autofocus: true,
        child: PopScope(
          canPop: !selecting.value && parentPath == null,
          onPopInvokedWithResult: (popped, _) {
            if (popped) return;
            if (selecting.value) {
              exitSelection();
            } else if (parentPath != null) {
              openDirectory(parentPath);
            }
          },
          child: PageFrame(
            title: selecting.value
                ? context.l10n.filesSelectedCount(selected.value.length)
                : atStorageRoot
                ? context.l10n.filesTitle
                : p.posix.basename(path.value),
            leading: selecting.value
                ? AppTooltip(
                    message: context.l10n.filesExitSelection,
                    child: GlassToolbarIconButton(
                      semanticLabel: context.l10n.filesExitSelection,
                      onPressed: exitSelection,
                      icon: const Icon(AppIcons.close),
                    ),
                  )
                : null,
            onBack: selecting.value
                ? exitSelection
                : parentPath == null
                ? null
                : () => openDirectory(parentPath),
            actions: selecting.value
                ? [
                    GlassActionIcon(
                      tooltip: allSelected
                          ? context.l10n.filesDeselectAll
                          : context.l10n.filesSelectAll,
                      onPressed: () {
                        selected.value = allSelected
                            ? {}
                            : {
                                for (final entry in visible)
                                  (entry.path ?? ''): entry,
                              };
                      },
                      icon: Icon(
                        allSelected ? AppIcons.deselectAll : AppIcons.selectAll,
                      ),
                    ),
                  ]
                : [
                    GlassActionIcon(
                      tooltip: context.l10n.filesRefresh,
                      onPressed: busy || query.loading ? null : refresh,
                      icon: AppRefreshIcon(refreshing: query.loading),
                    ),
                    GlassActionIcon(
                      tooltip: atStorageRoot
                          ? context.l10n.filesSearchFiles
                          : context.l10n.filesSearchThisFolder,
                      onPressed: verified
                          ? () => FileSearchRoute(
                              deviceId: sourceId,
                              path: path.value,
                            ).push<void>(context)
                          : null,
                      icon: const Icon(AppIcons.search),
                    ),
                  ],
            bottom: selecting.value
                ? FileSelectionBar(
                    menuController: selectionMenu,
                    directory: fileDirectoryLabel(path.value),
                    onRetrieve: retrievable
                        ? () => retrieveSelection(
                            context,
                            ref,
                            device,
                            chosen
                                .map(
                                  (file) => (
                                    path: file.path,
                                    name: file.name,
                                    canOpen: fileCanOpen(file),
                                  ),
                                )
                                .toList(),
                            canSubmit: canSubmit,
                            canReduceSelection: true,
                          )
                        : null,
                    retrieveReason: !connected
                        ? context.l10n.filesRetrieveNeedsReconnect
                        : !verified
                        ? context.l10n.filesRefreshFolderFirst
                        : !selectionVerified()
                        ? context.l10n.filesSomeSelectedMissing
                        : chosen.isEmpty
                        ? context.l10n.filesSelectFilesFirst
                        : context.l10n.filesSelectionNotRetrievable,
                    onDelete:
                        !verified ||
                            !selectionVerified() ||
                            busy ||
                            chosen.isEmpty
                        ? null
                        : () async {
                            if (await confirm(
                                  context,
                                  (AppLocalizations l10n) =>
                                      l10n.filesDeleteTitle(chosen.length),
                                  (AppLocalizations l10n) =>
                                      l10n.filesDeleteMessage(
                                        deviceName(device),
                                        path.value,
                                      ),
                                  action: (AppLocalizations l10n) =>
                                      l10n.filesDeleteConfirm,
                                  danger: true,
                                ) &&
                                context.mounted) {
                              final sources = <FileMutationSelection>[
                                for (final entry in chosen)
                                  if (entry case FileCatalogEntry(
                                    path: final path?,
                                    sourceStamp: final expected?,
                                  ))
                                    (path: path, expected: expected),
                              ];
                              if (sources.length != chosen.length) {
                                if (ownsView()) {
                                  feedback(
                                    context,
                                    context.l10n.filesSelectionMissing,
                                  );
                                }
                                return;
                              }
                              await mutate(() => actions.delete(sources));
                            }
                          },
                    deleteReason: !connected
                        ? context.l10n.filesDeleteNeedsReconnect
                        : !selectionVerified()
                        ? context.l10n.filesSomeSelectedMissing
                        : context.l10n.filesSelectFilesFirst,
                    onRename:
                        verified &&
                            selectionVerified() &&
                            !busy &&
                            chosen.length == 1
                        ? () => renameEntry(chosen.single)
                        : null,
                    viewMode: viewMode,
                    onToggleView: () => unawaited(
                      updateBrowserPreferences(
                        PreferenceChanges(
                          fileViewMode: viewMode == FileViewMode.grid
                              ? FileViewMode.list
                              : FileViewMode.grid,
                        ),
                      ),
                    ),
                  )
                : GlassActionBar(
                    actions: [
                      GlassActionBarButton(
                        label: context.l10n.filesSend,
                        tooltip: context.l10n.filesSendToPhone,
                        icon: const Icon(AppIcons.send),
                        onPressed: !busy && verified ? openSend : null,
                      ),
                      FileViewMenuButton(
                        viewMode: viewMode,
                        sortKey: sortKey,
                        ascending: ascending,
                        onViewModeChanged: (next) => unawaited(
                          updateBrowserPreferences(
                            PreferenceChanges(fileViewMode: next),
                          ),
                        ),
                        onSortKeyChanged: (next) => unawaited(
                          updateBrowserPreferences(
                            PreferenceChanges(fileSortKey: next),
                          ),
                        ),
                        onAscendingChanged: (next) => unawaited(
                          updateBrowserPreferences(
                            PreferenceChanges(fileSortAscending: next),
                          ),
                        ),
                      ),
                      FileActionPopover(
                        label: context.l10n.filesMore,
                        tooltip: context.l10n.filesMoreActions,
                        icon: const Icon(AppIcons.more),
                        content: (_, close) => Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            for (final action in <GlassMenuAction>[
                              GlassMenuAction(
                                label: context.l10n.filesSelect,
                                icon: const Icon(AppIcons.selectMode),
                                onPressed: () => selecting.value = true,
                              ),
                              GlassMenuAction(
                                label: context.l10n.filesNewFolder,
                                icon: const Icon(LucideIcons.folderPlus),
                                onPressed: busy || !verified
                                    ? null
                                    : () async {
                                        final name = await askText(
                                          context,
                                          title: context.l10n.filesNewFolder,
                                          label: context.l10n.filesFolderName,
                                          action: context.l10n.filesCreate,
                                        );
                                        if (name == null || !context.mounted) {
                                          return;
                                        }
                                        if (name.isEmpty ||
                                            name.contains('/') ||
                                            name == '.' ||
                                            name == '..') {
                                          feedback(
                                            context,
                                            context
                                                .l10n
                                                .filesFolderNameInvalidChars,
                                          );
                                          return;
                                        }
                                        await mutate(
                                          () => actions.createDirectory(name),
                                        );
                                      },
                              ),
                            ])
                              liquid.GlassMenuItem(
                                title: action.label,
                                icon: action.icon,
                                enabled: action.onPressed != null,
                                onTap: () {
                                  close();
                                  action.onPressed?.call();
                                },
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
            child: data == null && !query.loading
                ? PageChromeBody(
                    child: EmptyContent(
                      icon: LucideIcons.folderX,

                      scene: EmptyScene.alert,
                      title: context.l10n.filesDirectoryReadFailedTitle,
                      message: failureMessage(
                        query.error,
                        fallback: context.l10n.filesFolderReadFailed,
                      ),
                      action: AppButton(
                        label: context.l10n.filesRecheck,
                        role: AppButtonRole.primary,
                        onPressed: () => unawaited(refresh()),
                      ),
                    ),
                  )
                : RefreshIndicator(
                    onRefresh: () async {
                      if (!selecting.value) await refresh();
                    },
                    child: CustomScrollView(
                      key: PageStorageKey((sourceId, path.value)),
                      physics: const AlwaysScrollableScrollPhysics(),
                      slivers: [
                        const PageChromeSliver(),
                        SliverToBoxAdapter(
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(
                              DesignTokens.componentPagePadding,
                              0,
                              DesignTokens.componentPagePadding,
                              _headerGap,
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                if (!connected)
                                  DeviceSourceRow(
                                    device: currentDevice ?? device,
                                    padding: const EdgeInsets.only(
                                      bottom: DesignTokens.spacingSm,
                                    ),
                                  ),
                                if (data != null &&
                                    (!connected || query.error != null))
                                  StateNote(
                                    !connected
                                        ? context
                                              .l10n
                                              .filesDisconnectedKeptState
                                        : context.l10n.filesRefreshFailedStale,
                                  ),
                                if (verified && !selectionVerified())
                                  StateNote(
                                    context.l10n.filesSelectionPartlyMissing,
                                  ),
                                if (!selecting.value && !atStorageRoot)
                                  FileBreadcrumbs(
                                    path: path.value,
                                    onSelected: openDirectory,
                                  ),
                                if (atStorageRoot) ...[
                                  FileTypeFilterGrid(
                                    selected: typeFilter,
                                    onSelected: selecting.value
                                        ? null
                                        : (next) => rootFilter.value = next,
                                  ),
                                  SectionTitle(
                                    context.l10n.filesPhoneStorage,
                                    action: capacityLabel == null
                                        ? null
                                        : Text(
                                            capacityLabel,
                                            textAlign: TextAlign.end,
                                            style: AppTypography.of(context)
                                                .footnote
                                                .copyWith(
                                                  color: AppColors.of(context)
                                                      .textSecondary,
                                                ),
                                          ),
                                  ),
                                ],
                                if (data != null &&
                                    (data.hasMore || data.truncated))
                                  StateNote(switch (data.total) {
                                    final total? =>
                                      context.l10n.filesLoadedScopeWithTotal(
                                        all.length,
                                        total,
                                      ),
                                    null => context.l10n.filesLoadedScope(
                                      all.length,
                                    ),
                                  }),
                                if (busy) ...[
                                  const SizedBox(
                                    height: DesignTokens.spacingSm,
                                  ),
                                  const ContentLoadingIndicator(),
                                ],
                              ],
                            ),
                          ),
                        ),
                        ContentArrival(
                          sliver: true,
                          state: data != null,
                          waiting: data == null,
                          child: SliverMainAxisGroup(
                            slivers: [
                              if (data == null)
                                SliverPadding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal:
                                        DesignTokens.componentPagePadding,
                                  ),
                                  sliver: SliverToBoxAdapter(
                                    child: viewMode == FileViewMode.list
                                        ? SkeletonRows(
                                            key: ValueKey(path.value),
                                            trailing: true,
                                          )
                                        : LoadingSkeleton(
                                            key: ValueKey(path.value),
                                            child: _FileGridSkeleton(
                                              columns: fileGridColumnCount(
                                                context,
                                              ),
                                            ),
                                          ),
                                  ),
                                )
                              else if (listing.isEmpty)
                                SliverFillRemaining(
                                  hasScrollBody: false,
                                  child: EmptyContent(
                                    icon: hasFilter
                                        ? LucideIcons.searchX
                                        : LucideIcons.folderOpen,
                                    title: hasFilter
                                        ? context.l10n.filesNoMatchesInFolder
                                        : all.isEmpty
                                        ? context.l10n.filesFolderEmpty
                                        : context.l10n.filesNothingToShow,
                                    message: hasFilter
                                        ? context.l10n.filesTypeFilterHint
                                        : context.l10n.filesEmptySendHint(
                                            path.value,
                                          ),
                                    action: AppButton(
                                      label: hasFilter
                                          ? context.l10n.filesClearFilter
                                          : context.l10n.filesSendFiles,
                                      role: AppButtonRole.primary,
                                      onPressed: selecting.value || !verified
                                          ? null
                                          : hasFilter
                                          ? () => rootFilter.value =
                                                FileTypeFilter.all
                                          : openSend,
                                    ),
                                  ),
                                )
                              else ...[
                                SliverPadding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal:
                                        DesignTokens.componentPagePadding,
                                  ),
                                  sliver: FileEntrySliver(
                                    entries: listing.entries,
                                    viewMode: viewMode,
                                    builder: (entry, grid) => FileBrowserEntry(
                                      key: entry.path == null
                                          ? null
                                          : ValueKey(entry.path!),
                                      device: device,
                                      entry: entry,
                                      grid: grid,
                                      selected: selected.value.containsKey(
                                        (entry.path ?? ''),
                                      ),
                                      selectionActive: selecting.value,
                                      enabled: verified,
                                      onBeginSelect: (entry) {
                                        selecting.value = true;
                                        final entryPath = (entry.path ?? '');
                                        selected.value = {
                                          ...selected.value,
                                          entryPath:
                                              selected.value[entryPath] ??
                                              entry,
                                        };
                                      },
                                      onSelect: toggleEntry,
                                      onOpenDirectory: openDirectory,
                                    ),
                                  ),
                                ),
                                if (unavailableFiles)
                                  SliverToBoxAdapter(
                                    child: Padding(
                                      padding: const EdgeInsets.fromLTRB(
                                        DesignTokens.componentPagePadding,
                                        DesignTokens.spacingSm,
                                        DesignTokens.componentPagePadding,
                                        DesignTokens.spacingMd,
                                      ),
                                      child: StateNote(
                                        context.l10n.filesNoFilesOfType(
                                          typeFilter.name,
                                        ),
                                        icon: LucideIcons.info,
                                      ),
                                    ),
                                  ),
                              ],
                              const SliverToBoxAdapter(
                                child: SizedBox(height: DesignTokens.spacingLg),
                              ),
                            ],
                          ),
                        ),
                        const PageChromeBottomSliver(),
                      ],
                    ),
                  ),
          ),
        ),
      ),
    );
  }
}

/// 搜索框、路径行与目录之间的间距（Ardot F2 2:1357 正文：间距 12）。
const _headerGap = DesignTokens.spacingMd;
const _gridSkeletonGap = DesignTokens.spacingSm;

bool _sameObservedFile(FileCatalogEntry previous, FileCatalogEntry current) {
  Object observed(FileCatalogEntry entry) => (
    identity: entry.sourceIdentity,
    mode: entry.mode,
    size: entry.size,
    modifiedSeconds: entry.modifiedSeconds,
    modified: entry.modified,
    kind: entry.kind,
    directory: entry.isDirectory,
  );
  return observed(previous) == observed(current);
}

class _FileGridSkeleton extends StatelessWidget {
  const _FileGridSkeleton({required this.columns});

  final int columns;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      for (var row = 0; row < 4; row++) ...[
        if (row > 0) const SizedBox(height: _gridSkeletonGap),
        Row(
          children: [
            for (var column = 0; column < columns; column++) ...[
              if (column > 0) const SizedBox(width: _gridSkeletonGap),
              const Expanded(
                child: Column(
                  children: [
                    AspectRatio(aspectRatio: 1, child: SkeletonBlock()),
                    SizedBox(height: DesignTokens.spacingXs),
                    SkeletonLine(fraction: 0.65, alignment: Alignment.center),
                  ],
                ),
              ),
            ],
          ],
        ),
      ],
    ],
  );
}
