import 'dart:async';
import 'dart:io';

import 'package:fscrcpy/core/errors/failure_message.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:fscrcpy/core/content/content_cache_lease.dart';
import 'package:fscrcpy/core/devices/models/device_snapshot.dart';
import 'package:fscrcpy/core/files/models/file_catalog_entry.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:fscrcpy/core/content/content_capabilities_provider.dart';
import 'package:fscrcpy/pages/files/file_actions.dart';
import 'package:fscrcpy/pages/gallery/preview/widgets/media_controls_protection.dart';
import 'package:fscrcpy/pages/gallery/preview/widgets/media_preview_toolbar.dart';
import 'package:fscrcpy/pages/gallery/preview/widgets/video_preview.dart';
import 'package:fscrcpy/router/navigation.dart';
import 'package:fscrcpy/styles/generated/design_tokens.g.dart';
import 'package:fscrcpy/styles/motion.dart';
import 'package:fscrcpy/styles/theme.dart';
import 'package:fscrcpy/widgets/buttons.dart';
import 'package:fscrcpy/widgets/content.dart';
import 'package:fscrcpy/widgets/content_arrival.dart';
import 'package:fscrcpy/widgets/content/cached_file_image.dart';
import 'package:fscrcpy/widgets/documents/system_file_share_form.dart';
import 'package:fscrcpy/widgets/glass/glass_material.dart';
import 'package:fscrcpy/widgets/glass/glass_action_bar.dart';
import 'package:fscrcpy/widgets/glass/glass_menu.dart';
import 'package:fscrcpy/widgets/media_cache_blocker.dart';
import 'package:fscrcpy/styles/locale.dart';

/// 全屏看一张照片或视频封面；[siblings] 给出同一处的其他内容，可以左右翻。
class MediaPreviewPage extends HookConsumerWidget {
  const MediaPreviewPage({
    super.key,
    required this.device,
    required this.file,
    this.siblings = const [],
  });
  final DeviceSnapshot device;
  final FileCatalogEntry file;
  final List<FileCatalogEntry> siblings;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final files = useMemoized(
      () => siblings.any((item) => item.path == file.path)
          ? [
              for (final item in siblings)
                if (item.path?.isNotEmpty == true) item,
            ]
          : [file],
      [siblings, file],
    );
    final initial = files.indexWhere((item) => item.path == file.path);
    final pages = usePageController(initialPage: initial);
    final index = useState(initial);
    final originalSize = useState(false);
    // 放大后单指用来移动画面，这时不翻页。
    final zoomed = useState(false);
    final stage = useState<_StageState>(_StageState.loading);
    final current = files[index.value];
    final video = current.mime.startsWith('video/');

    void turn(int step) {
      final next = index.value + step;
      if (next < 0 || next >= files.length) return;
      if (reduceMotionOf(context)) {
        pages.jumpToPage(next);
      } else {
        pages.animateToPage(
          next,
          duration: panelOpenDuration,
          curve: panelCurve,
        );
      }
    }

    final preview = PageView.builder(
      controller: pages,
      // 前后各先读一张，翻过去就能看。
      allowImplicitScrolling: true,
      physics: zoomed.value || originalSize.value
          ? const NeverScrollableScrollPhysics()
          : null,
      itemCount: files.length,
      onPageChanged: (next) {
        index.value = next;
        originalSize.value = false;
        zoomed.value = false;
      },
      itemBuilder: (context, page) => _MediaStage(
        key: ValueKey(files[page].path),
        device: device,
        file: files[page],
        originalSize: page == index.value && originalSize.value,
        onZoomed: (value) {
          if (page == index.value) zoomed.value = value;
        },
        onState: (value) {
          if (page == index.value) stage.value = value;
        },
        active: page == index.value,
      ),
    );
    final reserveChrome = video || stage.value != _StageState.shown;
    final pending = useState(<String>{});
    final path = current.path;
    final retrieving = pending.value.contains(path);
    Future<void> retrieve() async {
      if (path == null || pending.value.contains(path)) return;
      pending.value = {...pending.value, path};
      try {
        await retrieveFiles(context, ref, device, [
          retrievable(current),
        ], waitForTransfer: true);
      } finally {
        if (context.mounted) pending.value = {...pending.value}..remove(path);
      }
    }

    final actions = <(String, IconData, VoidCallback?)>[
      (
        context.l10n.filesOpen,
        LucideIcons.externalLink,
        () => unawaited(openRemoteFile(context, ref, device, current)),
      ),
      (
        retrieving
            ? context.l10n.filesRetrieving(1)
            : context.l10n.galleryRetrieveOriginal,
        AppIcons.download,
        retrieving || path == null ? null : retrieve,
      ),
      if (supportsSystemFileShare)
        (
          context.l10n.galleryShare,
          AppIcons.share,
          () => unawaited(
            openRemoteFile(context, ref, device, current, share: true),
          ),
        ),
      if (!reserveChrome)
        (
          originalSize.value
              ? context.l10n.galleryFitScreen
              : context.l10n.galleryActualSize,
          originalSize.value ? AppIcons.fitScreen : AppIcons.originalSize,
          () => originalSize.value = !originalSize.value,
        ),
    ];
    final chromeInset =
        MediaQuery.paddingOf(context).top + DesignTokens.componentPageBarHeight;
    final inheritedTheme = Theme.of(context);
    final darkTheme = ConnectTokens.theme(
      Brightness.dark,
      fontFamily: inheritedTheme.textTheme.bodyMedium?.fontFamily,
      fontFamilyFallback:
          inheritedTheme.textTheme.bodyMedium?.fontFamilyFallback,
    );
    // 媒体只调整材质和对比度，保留应用字体。
    final mediaTheme = darkTheme.copyWith(
      filledButtonTheme: FilledButtonThemeData(
        style: darkTheme.filledButtonTheme.style?.copyWith(
          textStyle: inheritedTheme.filledButtonTheme.style?.textStyle,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: darkTheme.outlinedButtonTheme.style?.copyWith(
          textStyle: inheritedTheme.outlinedButtonTheme.style?.textStyle,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: darkTheme.textButtonTheme.style?.copyWith(
          textStyle: inheritedTheme.textButtonTheme.style?.textStyle,
        ),
      ),
    );
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Theme(
        data: mediaTheme,
        child: Builder(
          builder: (context) {
            final actionBar = SafeArea(
              top: false,
              // 底栏左右 16、底边留出安全区和 8（与 PageFrame 底部槽一致）。
              minimum: const EdgeInsets.fromLTRB(
                DesignTokens.componentPagePadding,
                DesignTokens.spacingSm,
                DesignTokens.componentPagePadding,
                DesignTokens.spacingSm,
              ),
              child: Center(
                heightFactor: 1,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                    maxWidth: DesignTokens.componentPageMaxWidth,
                  ),
                  child: GlassActionBar(
                    variant: GlassVariant.clear,
                    actions: [
                      for (final (label, icon, onPressed) in actions)
                        GlassActionBarButton(
                          label: label,
                          icon: Icon(icon),
                          onPressed: onPressed,
                        ),
                    ],
                  ),
                ),
              ),
            );
            final pointer = switch (Theme.of(context).platform) {
              .macOS || .windows || .linux => true,
              _ => false,
            };
            Widget arrow(int step) => Align(
              alignment: step < 0
                  ? Alignment.centerLeft
                  : Alignment.centerRight,
              child: Padding(
                padding: const EdgeInsets.all(DesignTokens.spacingLg),
                child: GlassToolbarIconButton(
                  semanticLabel: step < 0
                      ? context.l10n.galleryPrevious
                      : context.l10n.galleryNext,
                  variant: GlassVariant.clear,
                  onPressed: () => turn(step),
                  icon: Icon(step < 0 ? AppIcons.back : AppIcons.forward),
                ),
              ),
            );
            return CallbackShortcuts(
              bindings: {
                const SingleActivator(LogicalKeyboardKey.arrowLeft): () =>
                    turn(-1),
                const SingleActivator(LogicalKeyboardKey.arrowRight): () =>
                    turn(1),
                const SingleActivator(LogicalKeyboardKey.escape): () =>
                    closePage<void>(context),
              },
              child: Focus(
                autofocus: true,
                child: Scaffold(
                  backgroundColor: DesignTokens.colorViewport,
                  body: Stack(
                    fit: StackFit.expand,
                    children: [
                      Padding(
                        padding: EdgeInsets.only(
                          top: reserveChrome ? chromeInset : 0,
                          bottom: reserveChrome
                              ? MediaQuery.paddingOf(context).bottom +
                                    DesignTokens.componentPageBarHeight
                              : 0,
                        ),
                        child: preview,
                      ),
                      if (pointer && index.value > 0) arrow(-1),
                      if (pointer && index.value < files.length - 1) arrow(1),
                      Align(
                        alignment: Alignment.bottomCenter,
                        child: MediaControlsProtection(
                          edge: MediaControlsEdge.bottom,
                          child: actionBar,
                        ),
                      ),
                      Align(
                        alignment: Alignment.topCenter,
                        child: MediaPreviewToolbar(
                          title: current.name,
                          onBack: () => closePage<void>(context),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

enum _StageState { loading, shown, failed }

/// 翻页中的一张：各自读取、各自重试，离开时释放暂存。
class _MediaStage extends HookConsumerWidget {
  const _MediaStage({
    super.key,
    required this.device,
    required this.file,
    required this.originalSize,
    required this.active,
    required this.onZoomed,
    required this.onState,
  });

  final DeviceSnapshot device;
  final FileCatalogEntry file;
  final bool originalSize, active;
  final ValueChanged<bool> onZoomed;
  final ValueChanged<_StageState> onState;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final content = ref.watch(contentReaderProvider);
    final video = file.mime.startsWith('video/');
    final retry = useState(0);
    final transform = useTransformationController();
    useEffect(() {
      void changed() => onZoomed(transform.value.getMaxScaleOnAxis() > 1.01);
      transform.addListener(changed);
      return () => transform.removeListener(changed);
    }, [transform, active]);
    final request = useMemoized(
      () => video
          ? null
          : ContentCacheRequest(
              () =>
                  content.preview(deviceId: device.id, path: (file.path ?? '')),
              content.releaseLease,
              leaseId: (content) => content.leaseId,
            ),
      [content, device.id, file.path, video, retry.value],
    );
    useEffect(() => request?.dispose, [request]);
    final result = useFuture(request?.result, preserveState: false);
    final source = result.data?.path ?? '';
    final state = result.hasError || result.hasData && source.isEmpty
        ? _StageState.failed
        : source.isEmpty
        ? _StageState.loading
        : _StageState.shown;
    useEffect(() {
      if (!active) return null;
      var current = true;
      scheduleMicrotask(() {
        if (current && context.mounted) onState(state);
      });
      return () => current = false;
    }, [state, active]);
    void open() => unawaited(openRemoteFile(context, ref, device, file));
    if (video) return VideoPreview(device: device, file: file, onOpen: open);
    if (state == _StageState.loading) {
      return const Center(child: ContentLoadingIndicator());
    }
    if (result.hasError) {
      return EmptyContent(
        icon: LucideIcons.imageOff,
        scene: EmptyScene.alert,
        title: context.l10n.galleryPreviewFailed,
        message: failureMessage(
          result.error,
          fallback: context.l10n.galleryPreviewOpenFailed,
        ),
        action: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (isMediaCacheAdmissionFailure(result.error))
              const MediaCacheBlocker(),
            AppButton(
              label: context.l10n.galleryPreviewAgain,
              role: AppButtonRole.primary,
              onPressed: () => retry.value++,
            ),
            const SizedBox(height: DesignTokens.spacingSm),
            AppButton(
              label: context.l10n.galleryViewOnPhone,
              role: AppButtonRole.text,
              onPressed: () => openRemoteRoute(context, deviceId: device.id),
            ),
          ],
        ),
      );
    }
    if (source.isEmpty) {
      return EmptyContent(
        icon: LucideIcons.imageOff,
        scene: EmptyScene.alert,
        title: context.l10n.galleryFormatUnsupported,
        message: context.l10n.galleryFormatUnsupportedMessage,
        action: AppButton(
          label: context.l10n.filesOpen,
          role: AppButtonRole.primary,
          onPressed: open,
        ),
      );
    }
    return ColoredBox(
      color: DesignTokens.colorViewport,
      child: Image(
        image: source.startsWith('http')
            ? NetworkImage(source)
            : CachedFileImage(File(source), lease: request?.lease),
        fit: originalSize ? BoxFit.none : BoxFit.contain,
        semanticLabel: file.name,
        frameBuilder: (context, child, frame, synchronous) {
          final stage = frame == null
              ? const SafeArea(child: Center(child: ContentLoadingIndicator()))
              : InteractiveViewer(
                  key: ValueKey(originalSize),
                  transformationController: transform,
                  constrained: !originalSize,
                  minScale: 1,
                  maxScale: 5,
                  child: child,
                );
          return synchronous
              ? stage
              : ContentArrival(
                  state: frame != null,
                  waiting: frame == null,
                  child: stage,
                );
        },
        errorBuilder: (_, _, _) => EmptyContent(
          icon: LucideIcons.imageOff,
          scene: EmptyScene.alert,
          title: context.l10n.galleryImageReadFailed,
          action: AppButton(
            label: context.l10n.galleryPreviewAgain,
            role: AppButtonRole.primary,
            onPressed: () => retry.value++,
          ),
        ),
      ),
    );
  }
}
