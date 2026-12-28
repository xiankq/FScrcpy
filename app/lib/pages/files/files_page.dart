import 'dart:async';
import 'dart:math' as math;

import 'package:fscrcpy/widgets/content_arrival.dart';
import 'package:fscrcpy/widgets/list_row.dart';
import 'package:fscrcpy/widgets/single_line_text.dart';
import 'package:fscrcpy/core/errors/failure_message.dart';
import 'package:material_ui/material_ui.dart';
import 'package:fscrcpy/widgets/glass/glass_tooltip.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart' as liquid;
import 'package:flutter/foundation.dart';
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
import 'package:fscrcpy/core/files/saved_copies.dart';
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
import 'package:fscrcpy/widgets/documents/system_file_share_form.dart';
import 'package:fscrcpy/widgets/drag_select.dart';
import 'package:fscrcpy/widgets/content.dart';
import 'package:fscrcpy/widgets/device_labels.dart';
import 'package:fscrcpy/widgets/devices/device_source_row.dart';
import 'package:fscrcpy/widgets/dialogs.dart';
import 'package:fscrcpy/widgets/file_browser.dart';
import 'package:fscrcpy/widgets/file_drop.dart';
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
    // 连选的起点和键盘焦点所在的条目。
    final anchor = useRef<String?>(null);
    final focused = useRef<String?>(null);
    final pageFocus = useFocusNode(debugLabel: 'files');
    final entriesFocus = useFocusNode(
      debugLabel: 'file-entries',
      canRequestFocus: false,
      skipTraversal: true,
    );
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

    Future<void> openSend({bool folder = false}) async {
      if (!canSubmit()) return;
      await pickAndSend(
        context,
        ref,
        device,
        destination: path.value,
        folder: folder,
      );
    }

    void toggleEntry(FileCatalogEntry entry) {
      if (!fileCanManage(entry)) return;
      final entryPath = (entry.path ?? '');
      selecting.value = true;
      anchor.value = entryPath;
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
    final canRetrieve =
        verified &&
        selectionVerified() &&
        !busy &&
        chosen.isNotEmpty &&
        chosen.every(fileCanOpen);
    final parentPath = fileParentPath(path.value);

    void selectRange(FileCatalogEntry entry) {
      final paths = [for (final item in visible) item.path!];
      final end = paths.indexOf(entry.path ?? '');
      if (end < 0) return;
      final start = paths.indexOf(anchor.value ?? '');
      final from = start < 0 ? end : start;
      selecting.value = true;
      anchor.value = paths[from];
      selected.value = {
        for (final item in visible.sublist(
          math.min(from, end),
          math.max(from, end) + 1,
        ))
          item.path!: item,
      };
    }

    void selectAll() {
      if (visible.isEmpty) return;
      selecting.value = true;
      selected.value = {for (final entry in visible) entry.path!: entry};
    }

    bool actionable(List<FileCatalogEntry> entries) =>
        verified && !busy && entries.isNotEmpty;

    Future<void> retrieve(
      List<FileCatalogEntry> entries, {
      bool chooseLocation = false,
    }) async {
      final submitted = await retrieveFiles(
        context,
        ref,
        device,
        [for (final entry in entries) retrievable(entry)],
        chooseLocation: chooseLocation,
        canSubmit: canSubmit,
        canReduceSelection: entries.length > 1,
      );
      // 已经提交的不必再留着勾选；没提交成功时保留，方便重试。
      if (submitted && ownsView() && selecting.value) exitSelection();
    }

    Future<void> delete(List<FileCatalogEntry> entries) async {
      final directory = path.value;
      final names = entries.take(3).map((entry) => entry.name).join('\n');
      if (!await confirm(
            context,
            (l10n) => l10n.filesDeleteTitle(entries.length),
            (l10n) => [
              l10n.filesDeleteMessage(deviceName(device), directory),
              names,
              if (entries.length > 3) '…',
            ].join('\n'),
            action: (l10n) => l10n.filesDeleteConfirm(entries.length),
            danger: true,
          ) ||
          !context.mounted) {
        return;
      }
      final sources = <FileMutationSelection>[
        for (final entry in entries)
          if (entry case FileCatalogEntry(
            path: final path?,
            sourceStamp: final expected?,
          ))
            (path: path, expected: expected),
      ];
      if (sources.length != entries.length) {
        if (ownsView()) {
          feedback(context, context.l10n.filesSelectionMissing);
        }
        return;
      }
      await mutate(() => actions.delete(sources));
    }

    void openEntry(FileCatalogEntry entry) {
      final path = entry.path ?? '';
      if (entry.isDirectory) {
        openDirectory(path);
      } else if (fileKindOf(entry) == FileKind.images) {
        MediaPreviewRoute(
          deviceId: device.id,
          path: path,
          $extra: [
            for (final file in listing.files)
              if (fileKindOf(file) == FileKind.images && fileCanOpen(file))
                file,
          ],
        ).push<void>(context);
      } else {
        unawaited(openRemoteFile(context, ref, device, entry));
      }
    }

    void showEntryMenu(FileCatalogEntry entry, Offset position) {
      // 右键点在已选的条目上时，对整个选择生效，和系统文件管理器一致。
      final many = chosen.length > 1 && selected.value.containsKey(entry.path);
      final targets = many ? chosen : [entry];
      final ready = actionable(targets);
      final openable = ready && targets.every(fileCanOpen);
      final manageable = ready && targets.every(fileCanManage);
      unawaited(
        showGlassActionMenu(
          context: context,
          targetRect: position & const Size.square(1),
          actions: (menu) => [
            if (!many)
              GlassMenuAction(
                label: menu.l10n.filesOpen,
                icon: const Icon(LucideIcons.externalLink),
                onPressed: openable ? () => openEntry(entry) : null,
              ),
            GlassMenuAction(
              label: menu.l10n.filesRetrieveOriginal,
              icon: const Icon(AppIcons.download),
              onPressed: openable ? () => unawaited(retrieve(targets)) : null,
            ),
            if (SavedCopies.direct)
              GlassMenuAction(
                label: menu.l10n.filesRetrieveTo,
                icon: const Icon(LucideIcons.folderDown),
                onPressed: openable
                    ? () => unawaited(retrieve(targets, chooseLocation: true))
                    : null,
              ),
            if (!many && !entry.isDirectory && supportsSystemFileShare)
              GlassMenuAction(
                label: menu.l10n.filesShare,
                icon: const Icon(AppIcons.share),
                onPressed: openable
                    ? () => unawaited(
                        openRemoteFile(
                          context,
                          ref,
                          device,
                          entry,
                          share: true,
                        ),
                      )
                    : null,
              ),
            if (!many)
              GlassMenuAction(
                label: menu.l10n.filesRename,
                icon: const Icon(LucideIcons.squarePen),
                onPressed: manageable
                    ? () => unawaited(renameEntry(entry))
                    : null,
              ),
            if (!selecting.value)
              GlassMenuAction(
                label: menu.l10n.filesSelect,
                icon: const Icon(AppIcons.selectMode),
                onPressed: manageable ? () => toggleEntry(entry) : null,
              ),
            GlassMenuAction(
              label: menu.l10n.filesDelete,
              icon: const Icon(AppIcons.delete),
              destructive: true,
              onPressed: manageable ? () => unawaited(delete(targets)) : null,
            ),
          ],
        ),
      );
    }

    FileCatalogEntry? focusedEntry() =>
        visible.where((entry) => entry.path == focused.value).firstOrNull;

    void deleteByKeyboard() {
      final targets = chosen.isNotEmpty ? chosen : [?focusedEntry()];
      if (actionable(targets) && targets.every(fileCanManage)) {
        unawaited(delete(targets));
      }
    }

    /// Shift 加方向键：焦点照常移动，经过的条目连着选上。
    void extendSelection(TraversalDirection direction) {
      if (focusedEntry() case final current? when !selecting.value) {
        anchor.value = current.path;
      }
      FocusManager.instance.primaryFocus?.focusInDirection(direction);
      // 焦点在本轮微任务里才真正移过去。
      scheduleMicrotask(() {
        if (!ownsView()) return;
        if (focusedEntry() case final entry?) selectRange(entry);
      });
    }

    final apple =
        defaultTargetPlatform == TargetPlatform.macOS ||
        defaultTargetPlatform == TargetPlatform.iOS;
    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.escape): () {
          if (selecting.value) exitSelection();
        },
        SingleActivator(LogicalKeyboardKey.keyA, meta: apple, control: !apple):
            selectAll,
        const SingleActivator(LogicalKeyboardKey.delete): deleteByKeyboard,
        if (apple)
          const SingleActivator(LogicalKeyboardKey.backspace, meta: true):
              deleteByKeyboard,
        for (final (key, direction) in const [
          (LogicalKeyboardKey.arrowUp, TraversalDirection.up),
          (LogicalKeyboardKey.arrowDown, TraversalDirection.down),
          (LogicalKeyboardKey.arrowLeft, TraversalDirection.left),
          (LogicalKeyboardKey.arrowRight, TraversalDirection.right),
        ])
          SingleActivator(key, shift: true): () => extendSelection(direction),
      },
      child: Focus(
        focusNode: pageFocus,
        autofocus: true,
        onKeyEvent: (node, event) {
          // 还没有条目拿到焦点时，方向键先落到第一项，之后由系统按方向移动。
          if (event is KeyDownEvent &&
              node.hasPrimaryFocus &&
              (event.logicalKey == LogicalKeyboardKey.arrowDown ||
                  event.logicalKey == LogicalKeyboardKey.arrowRight)) {
            final entries = [
              for (final item in entriesFocus.descendants)
                if (item.canRequestFocus && !item.skipTraversal) item,
            ];
            if (entries.isEmpty) return KeyEventResult.ignored;
            entries.reduce((a, b) {
              final order = a.rect.top.compareTo(b.rect.top);
              return (order == 0 ? a.rect.left <= b.rect.left : order < 0)
                  ? a
                  : b;
            }).requestFocus();
            return KeyEventResult.handled;
          }
          return KeyEventResult.ignored;
        },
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
            wide: true,
            subtitle: selecting.value ? null : deviceName(device),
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
            toolbar: selecting.value
                ? FileSelectionBar(
                    menuController: selectionMenu,
                    directory: fileDirectoryLabel(path.value),
                    onRetrieve: canRetrieve
                        ? () => unawaited(retrieve(chosen))
                        : null,
                    onRetrieveTo: SavedCopies.direct && canRetrieve
                        ? () =>
                              unawaited(retrieve(chosen, chooseLocation: true))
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
                        : () => unawaited(delete(chosen)),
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
                      if (supportsFolderSend)
                        FileActionPopover(
                          label: context.l10n.filesSend,
                          tooltip: context.l10n.filesSendToPhone,
                          icon: const Icon(AppIcons.send),
                          content: (_, close) => Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: DesignTokens.spacingLg,
                                  vertical: DesignTokens.spacingSm,
                                ),
                                child: WordSafeText(
                                  '${deviceName(device)} · ${fileDirectoryLabel(path.value)}',
                                  style: AppTypography.of(context).sectionTitle,
                                ),
                              ),
                              for (final (label, icon, folder) in [
                                (
                                  context.l10n.filesSendFiles,
                                  LucideIcons.file,
                                  false,
                                ),
                                (
                                  context.l10n.filesSendFolder,
                                  LucideIcons.folder,
                                  true,
                                ),
                              ])
                                AppListRow(
                                  title: Text(label),
                                  subtitle: Text(
                                    folder && reviewsFolderBeforeSending
                                        ? context.l10n.filesReviewFirst
                                        : context.l10n.filesSendImmediately,
                                  ),
                                  subtitleMaxLines: null,
                                  leading: Icon(icon),
                                  enabled: !busy && verified,
                                  onTap: !busy && verified
                                      ? () {
                                          close();
                                          unawaited(openSend(folder: folder));
                                        }
                                      : null,
                                ),
                            ],
                          ),
                        )
                      else
                        GlassActionBarButton(
                          label: context.l10n.filesSend,
                          tooltip: context.l10n.filesSendToPhone,
                          icon: const Icon(AppIcons.send),
                          onPressed: !busy && verified
                              ? () => unawaited(openSend())
                              : null,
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
                        content: (menuContext, close) {
                          // 大字号下先让出装饰图标的位置，保留完整动作名。
                          final showIcons =
                              MediaQuery.textScalerOf(menuContext).scale(1) <=
                              1.5;
                          return Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              for (final action in <GlassMenuAction>[
                                GlassMenuAction(
                                  label: context.l10n.filesSelect,
                                  icon: showIcons
                                      ? const Icon(AppIcons.selectMode)
                                      : null,
                                  onPressed: () => selecting.value = true,
                                ),
                                GlassMenuAction(
                                  label: context.l10n.filesNewFolder,
                                  icon: showIcons
                                      ? const Icon(LucideIcons.folderPlus)
                                      : null,
                                  onPressed: busy || !verified
                                      ? null
                                      : () async {
                                          final name = await askText(
                                            context,
                                            title: context.l10n.filesNewFolder,
                                            label: context.l10n.filesFolderName,
                                            action: context.l10n.filesCreate,
                                          );
                                          if (name == null ||
                                              !context.mounted) {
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
                                GlassMenuActionItem(
                                  action,
                                  onPressed: () {
                                    close();
                                    action.onPressed?.call();
                                  },
                                ),
                            ],
                          );
                        },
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
                : FileDropRegion(
                    label: context.l10n.filesDropToSend(
                      '${deviceName(device)} · ${fileDirectoryLabel(path.value)}',
                    ),
                    onDrop: connected
                        ? (paths) => unawaited(
                            sendPaths(
                              context,
                              ref,
                              device,
                              paths,
                              destination: path.value,
                            ),
                          )
                        : null,
                    child: RefreshIndicator(
                      onRefresh: () async {
                        if (!selecting.value) await refresh();
                      },
                      child: DragSelectRegion(
                        order: [for (final entry in visible) entry.path!],
                        selected: selected.value.keys.toSet(),
                        onChanged: (paths) {
                          final entries = {
                            for (final entry in visible) entry.path!: entry,
                          };
                          selecting.value = true;
                          anchor.value = paths.lastOrNull;
                          selected.value = {
                            for (final path in paths)
                              path: ?(selected.value[path] ?? entries[path]),
                          };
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
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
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
                                            : context
                                                  .l10n
                                                  .filesRefreshFailedStale,
                                      ),
                                    if (verified && !selectionVerified())
                                      StateNote(
                                        context
                                            .l10n
                                            .filesSelectionPartlyMissing,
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
                                                      color: AppColors.of(
                                                        context,
                                                      ).textSecondary,
                                                    ),
                                              ),
                                      ),
                                    ],
                                    if (data != null &&
                                        (data.hasMore || data.truncated))
                                      StateNote(switch (data.total) {
                                        final total? =>
                                          context.l10n
                                              .filesLoadedScopeWithTotal(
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
                                                child: LayoutBuilder(
                                                  builder: (context, box) =>
                                                      _FileGridSkeleton(
                                                        columns:
                                                            fileGridColumnCount(
                                                              context,
                                                              box.maxWidth +
                                                                  DesignTokens
                                                                          .componentPagePadding *
                                                                      2,
                                                            ),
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
                                            ? context
                                                  .l10n
                                                  .filesNoMatchesInFolder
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
                                          onPressed:
                                              selecting.value || !verified
                                              ? null
                                              : hasFilter
                                              ? () => rootFilter.value =
                                                    FileTypeFilter.all
                                              : () => unawaited(openSend()),
                                        ),
                                      ),
                                    )
                                  else ...[
                                    SliverPadding(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal:
                                            DesignTokens.componentPagePadding,
                                      ),
                                      sliver: Focus(
                                        focusNode: entriesFocus,
                                        includeSemantics: false,
                                        child: FileEntrySliver(
                                          entries: listing.entries,
                                          viewMode: viewMode,
                                          builder: (entry, grid) =>
                                              FileBrowserEntry(
                                                key: entry.path == null
                                                    ? null
                                                    : ValueKey(entry.path!),
                                                device: device,
                                                entry: entry,
                                                grid: grid,
                                                selected: selected.value
                                                    .containsKey(
                                                      (entry.path ?? ''),
                                                    ),
                                                selectionActive:
                                                    selecting.value,
                                                enabled: verified,
                                                onBeginSelect: (entry) {
                                                  selecting.value = true;
                                                  final entryPath =
                                                      (entry.path ?? '');
                                                  anchor.value = entryPath;
                                                  selected.value = {
                                                    ...selected.value,
                                                    entryPath:
                                                        selected
                                                            .value[entryPath] ??
                                                        entry,
                                                  };
                                                },
                                                onSelect: toggleEntry,
                                                onSelectRange: selectRange,
                                                onContextMenu: showEntryMenu,
                                                onFocused: (entry) =>
                                                    focused.value = entry.path,
                                                onOpenDirectory: openDirectory,
                                              ),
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
                                    child: SizedBox(
                                      height: DesignTokens.spacingLg,
                                    ),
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
