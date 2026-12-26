import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:fscrcpy/widgets/content_arrival.dart';
import 'package:fscrcpy/core/devices/models/device_snapshot.dart';
import 'package:fscrcpy/core/files/models/file_catalog_entry.dart';
import 'package:fscrcpy/core/files/saved_copies.dart';
import 'package:fscrcpy/core/gallery/gallery_history_notifier.dart';
import 'package:fscrcpy/core/gallery/gallery_library_provider.dart';
import 'package:fscrcpy/core/gallery/gallery_notifier.dart';
import 'package:fscrcpy/pages/files/file_actions.dart';
import 'package:fscrcpy/pages/gallery/widgets/gallery_date_grid.dart';
import 'package:fscrcpy/router/app_router.dart';
import 'package:fscrcpy/styles/generated/design_tokens.g.dart';
import 'package:fscrcpy/styles/theme.dart';
import 'package:fscrcpy/widgets/buttons.dart';
import 'package:fscrcpy/widgets/content.dart';
import 'package:fscrcpy/widgets/device_labels.dart';
import 'package:fscrcpy/widgets/drag_select.dart';
import 'package:fscrcpy/widgets/glass/glass_action_bar.dart';
import 'package:fscrcpy/widgets/glass/glass_menu.dart';
import 'package:fscrcpy/widgets/glass/glass_overlays.dart';
import 'package:fscrcpy/widgets/page_chrome.dart';
import 'package:fscrcpy/widgets/page_frame.dart';
import 'package:fscrcpy/widgets/state_note.dart';
import 'package:fscrcpy/styles/locale.dart';

class GalleryPage extends HookConsumerWidget {
  const GalleryPage({super.key, required this.device});
  final DeviceSnapshot device;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final history = ref.watch(galleryHistoryProvider.notifier);
    final source = ref.watch(galleryLibraryProvider);
    final identity = (id: device.id, guid: device.guid, serial: device.serial);
    final selected = useMemoized(() => ValueNotifier<Set<String>>({}), [
      source,
      identity,
    ]);
    useEffect(() => selected.dispose, [selected]);
    useListenable(selected);
    final selectMode = useState(false);
    // 按住 Shift 连选的起点。
    final anchor = useRef<String?>(null);
    useEffect(() {
      selectMode.value = false;
      return null;
    }, [selected]);
    final previous = useMemoized(() => history.read(device), [
      source,
      identity,
    ]);
    final scroll = useScrollController(
      initialScrollOffset: previous?.scrollOffset ?? 0,
      keys: [source, identity],
      keepScrollOffset: false,
    );
    final lastScrollOffset = useMemoized(
      () => ObjectRef(previous?.scrollOffset ?? 0.0),
      [source, identity],
    );
    useEffect(() {
      void rememberOffset() {
        if (scroll.hasClients) lastScrollOffset.value = scroll.offset;
      }

      scroll.addListener(rememberOffset);
      return () => scroll.removeListener(rememberOffset);
    }, [scroll]);
    final scope = useMemoized(Object.new, [source, identity]);
    final provider = galleryProvider(device, scope: scope);
    final gallery = ref.watch(provider);
    final actions = ref.read(provider.notifier);
    final visible = useMemoized(() => ObjectRef(gallery), [scope])
      ..value = gallery;
    useEffect(() {
      // 每次进入都重新读一次媒体库；有上次的内容时先显示它，读完再替换。
      scheduleMicrotask(actions.load);
      return () {
        final saved = visible.value;
        if (saved.items.isEmpty && !saved.loaded) return;
        final offset = lastScrollOffset.value;
        scheduleMicrotask(
          () => history.save(
            device,
            saved.items,
            offset,
            loaded: saved.loaded,
            source: source,
          ),
        );
      };
    }, [actions, history, source]);
    final media = gallery.items;
    // 进页面还没开始读的那一帧也算首次加载，免得先闪出失败或空态。
    final firstLoad =
        media.isEmpty &&
        gallery.error == null &&
        (gallery.loading || !gallery.loaded);
    const gridDelegate = SliverGridDelegateWithMaxCrossAxisExtent(
      maxCrossAxisExtent: _maxThumbnailExtent,
      crossAxisSpacing: _thumbnailGap,
      mainAxisSpacing: _thumbnailGap,
    );
    Future<void> reload() async {
      if (selectMode.value) return;
      await actions.load();
    }

    final selecting = selectMode.value;
    final chosen = [
      for (final file in media)
        if (selected.value.contains(file.path)) file,
    ];
    final order = useMemoized(
      () => [
        for (final file in media)
          if (file.canOpen && file.path?.isNotEmpty == true) file.path!,
      ],
      [media],
    );
    final allSelected =
        order.isNotEmpty && order.every(selected.value.contains);
    void closeSelection() {
      selected.value = {};
      selectMode.value = false;
    }

    void select(Set<String> next) {
      selectMode.value = true;
      selected.value = next;
    }

    void toggle(String path) {
      anchor.value = path;
      select(
        selected.value.contains(path)
            ? ({...selected.value}..remove(path))
            : {...selected.value, path},
      );
    }

    void open(FileCatalogEntry file) {
      final path = file.path!;
      final keyboard = HardwareKeyboard.instance;
      if (keyboard.isShiftPressed) {
        final end = order.indexOf(path);
        final start = order.indexOf(anchor.value ?? path);
        if (end < 0 || start < 0) return;
        select({
          ...selected.value,
          ...order.getRange(math.min(start, end), math.max(start, end) + 1),
        });
      } else if (selecting ||
          (_apple ? keyboard.isMetaPressed : keyboard.isControlPressed)) {
        toggle(path);
      } else {
        MediaPreviewRoute(
          deviceId: device.id,
          path: path,
          $extra: media,
        ).push<void>(context);
      }
    }

    Future<void> retrieve(
      List<FileCatalogEntry> files, {
      bool chooseLocation = false,
    }) async {
      final submitted = await retrieveFiles(context, ref, device, [
        for (final file in files) retrievable(file),
      ], chooseLocation: chooseLocation);
      if (submitted && context.mounted && selectMode.value) closeSelection();
    }

    void showMenu(FileCatalogEntry file, Offset position) {
      final many = chosen.length > 1 && selected.value.contains(file.path);
      final targets = many ? chosen : [file];
      unawaited(
        showGlassActionMenu(
          context: context,
          targetRect: position & const Size.square(1),
          actions: (menu) => [
            if (!many)
              GlassMenuAction(
                label: menu.l10n.filesOpen,
                icon: const Icon(LucideIcons.externalLink),
                onPressed: () =>
                    unawaited(openRemoteFile(context, ref, device, file)),
              ),
            GlassMenuAction(
              label: menu.l10n.galleryRetrieveOriginal,
              icon: const Icon(AppIcons.download),
              onPressed: () => unawaited(retrieve(targets)),
            ),
            if (SavedCopies.direct)
              GlassMenuAction(
                label: menu.l10n.filesRetrieveTo,
                icon: const Icon(LucideIcons.folderDown),
                onPressed: () =>
                    unawaited(retrieve(targets, chooseLocation: true)),
              ),
            if (!many)
              GlassMenuAction(
                label: menu.l10n.gallerySelect,
                icon: const Icon(AppIcons.selectMode),
                onPressed: () => toggle(file.path!),
              ),
          ],
        ),
      );
    }

    final page = PageFrame(
      wide: true,
      title: selecting
          ? context.l10n.gallerySelectedCount(chosen.length)
          : context.l10n.galleryTitle,
      subtitle: selecting ? null : deviceName(device),
      leading: selecting
          ? GlassToolbarIconButton(
              semanticLabel: context.l10n.galleryExitSelection,
              icon: const Icon(AppIcons.close),
              onPressed: closeSelection,
            )
          : null,
      actions: selecting
          ? [
              GlassActionIcon(
                tooltip: allSelected
                    ? context.l10n.filesDeselectAll
                    : context.l10n.filesSelectAll,
                onPressed: () => select(allSelected ? {} : order.toSet()),
                icon: Icon(
                  allSelected ? AppIcons.deselectAll : AppIcons.selectAll,
                ),
              ),
            ]
          : null,
      toolbar: GlassActionBar(
        actions: [
          if (selecting)
            GlassActionBarButton(
              label: context.l10n.galleryRetrieveOriginal,
              icon: const Icon(AppIcons.download),
              onPressed: chosen.isEmpty
                  ? null
                  : () => unawaited(retrieve(chosen)),
            )
          else ...[
            GlassActionBarButton(
              label: context.l10n.galleryRefresh,
              icon: AppRefreshIcon(refreshing: gallery.loading),
              onPressed: gallery.loading ? null : reload,
            ),
            GlassActionBarButton(
              label: context.l10n.gallerySelect,
              icon: const Icon(AppIcons.selectMode),
              onPressed: media.isEmpty ? null : () => select({}),
            ),
          ],
        ],
      ),
      child: RefreshIndicator(
        onRefresh: reload,
        child: DragSelectRegion(
          order: order,
          selected: selected.value,
          onChanged: (next) {
            anchor.value = next.lastOrNull;
            select(next);
          },
          child: CustomScrollView(
            key: ValueKey((source, device.id)),
            controller: scroll,
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              const PageChromeSliver(),
              if (gallery.error case final error? when media.isNotEmpty)
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(
                      DesignTokens.componentPagePadding,
                      0,
                      DesignTokens.componentPagePadding,
                      DesignTokens.spacingSm,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        StateNote(
                          context.text(error),
                          icon: LucideIcons.circleAlert,
                        ),
                        const SizedBox(height: DesignTokens.spacingMd),
                        AppButton(
                          icon: AppIcons.refresh,
                          label: context.l10n.galleryRetry,
                          role: AppButtonRole.secondaryOnPage,
                          size: AppButtonSize.section,
                          expand: true,
                          onPressed: reload,
                        ),
                      ],
                    ),
                  ),
                ),
              ContentArrival(
                sliver: true,
                state: firstLoad,
                waiting: firstLoad,
                child: SliverMainAxisGroup(
                  slivers: [
                    if (!firstLoad && media.isEmpty)
                      SliverFillRemaining(
                        hasScrollBody: false,
                        child: switch (gallery.error) {
                          final error? => EmptyContent(
                            icon: LucideIcons.imageOff,
                            scene: EmptyScene.alert,
                            title: context.l10n.galleryReadFailed,
                            message: context.text(error),
                            action: AppButton(
                              label: context.l10n.galleryRetry,
                              role: AppButtonRole.primary,
                              onPressed: reload,
                            ),
                          ),
                          null => EmptyContent(
                            icon: LucideIcons.images,
                            title: context.l10n.galleryEmptyTitle,
                            message: context.l10n.galleryEmptyMessage,
                          ),
                        },
                      )
                    else
                      GalleryDateGrid(
                        device: device,
                        entries: media,
                        delegate: gridDelegate,
                        selected: selected.value,
                        selectionActive: selecting,
                        loading: firstLoad,
                        onTap: open,
                        onContextMenu: showMenu,
                        onSelectDay: (day, add) => select(
                          add
                              ? {
                                  ...selected.value,
                                  for (final file in day) file.path!,
                                }
                              : ({...selected.value}..removeAll([
                                  for (final file in day) file.path,
                                ])),
                        ),
                      ),
                  ],
                ),
              ),
              if (gallery.loading && media.isNotEmpty && !gallery.loaded)
                const SliverToBoxAdapter(
                  child: Padding(
                    padding: EdgeInsets.only(top: DesignTokens.spacingLg),
                    child: Center(child: ContentLoadingIndicator()),
                  ),
                )
              else if (gallery.loaded && media.isNotEmpty)
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.only(top: DesignTokens.spacingLg),
                    child: Text(
                      _mediaCount(media),
                      textAlign: TextAlign.center,
                      style: AppTypography.of(context).footnote
                          .copyWith(color: AppColors.of(context).textSecondary),
                    ),
                  ),
                ),
              const SliverToBoxAdapter(
                child: SizedBox(height: DesignTokens.spacingLg),
              ),
              const PageChromeBottomSliver(),
            ],
          ),
        ),
      ),
    );
    return CallbackShortcuts(
      bindings: {
        if (selecting)
          const SingleActivator(LogicalKeyboardKey.escape): closeSelection,
        SingleActivator(
          LogicalKeyboardKey.keyA,
          meta: _apple,
          control: !_apple,
        ): () {
          if (order.isNotEmpty) select(order.toSet());
        },
      },
      child: Focus(
        autofocus: true,
        child: PopScope(
          canPop: !selecting,
          onPopInvokedWithResult: (popped, _) {
            if (!popped && selecting) closeSelection();
          },
          child: page,
        ),
      ),
    );
  }
}

bool get _apple =>
    defaultTargetPlatform == TargetPlatform.macOS ||
    defaultTargetPlatform == TargetPlatform.iOS;

/// 相册缩略格（Ardot 相册缩略格 37:2162）：手机三列、间距 2；宽窗口按最大边长增加列数。
const _maxThumbnailExtent = 160.0;
const _thumbnailGap = DesignTokens.spacingXxs;

String _mediaCount(List<FileCatalogEntry> media) {
  final videos = media.where((file) => file.mime.startsWith('video/')).length;
  final photos = media.length - videos;
  if (photos > 0 && videos > 0) {
    return l10n.galleryPhotosAndVideos(
      l10n.galleryPhotoCount(photos),
      l10n.galleryVideoCount(videos),
    );
  }
  if (photos > 0) return l10n.galleryPhotoCount(photos);
  if (videos > 0) return l10n.galleryVideoCount(videos);
  return '';
}
