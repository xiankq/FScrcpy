import 'dart:async';
import 'dart:io';

import 'package:fscrcpy/core/errors/failure_message.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:fscrcpy/core/content/models/cached_content.dart';
import 'package:fscrcpy/core/content/thumbnail_queue_provider.dart';
import 'package:fscrcpy/core/devices/device_readiness_provider.dart';
import 'package:fscrcpy/core/devices/models/device_snapshot.dart';
import 'package:fscrcpy/styles/generated/design_tokens.g.dart';
import 'package:fscrcpy/styles/theme.dart';
import 'package:fscrcpy/widgets/content/cached_file_image.dart';
import 'package:fscrcpy/widgets/content.dart';
import 'package:fscrcpy/widgets/content_arrival.dart';
import 'package:fscrcpy/widgets/glass/glass_overlays.dart';
import 'package:fscrcpy/styles/locale.dart';

class MediaThumbnail extends HookConsumerWidget {
  const MediaThumbnail({
    super.key,
    required this.path,
    required this.name,
    this.providedPath = '',
    required this.device,
    this.compact = false,
  });
  final String path, name, providedPath;
  final DeviceSnapshot device;
  final bool compact;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final provided = providedPath;
    final retry = useState(0);
    final queue = ref.watch(thumbnailQueueProvider(device.id));
    final lease = useMemoized(
      () => provided.isEmpty ? queue.acquire(path) : null,
      [queue, provided, path, retry.value],
    );
    useEffect(() => lease?.release, [lease]);
    final future = useMemoized(
      () => provided.isNotEmpty
          ? Future<CachedContent>.value(CachedContent(path: provided))
          : lease!.result,
      [provided, lease, retry.value],
    );
    final result = useFuture(future, preserveState: false);
    // 断线期间读失败的缩略图在设备重新连上后自动重读，不要求逐张点重试。
    final failed = useRef(false)..value = result.hasError;
    final connection = ref.watch(
      deviceReadinessProvider(
        device.id,
      ).select((readiness) => readiness.ready ? readiness.connectionId : null),
    );
    useEffect(() {
      if (connection == null || provided.isNotEmpty) return null;
      var active = true;
      scheduleMicrotask(() {
        if (active && context.mounted && failed.value) retry.value++;
      });
      return () => active = false;
    }, [connection]);
    final source = result.data?.path ?? '';
    final colors = AppColors.of(context);
    final type = AppTypography.of(context);
    // 缩略占位为 `block` 底（design.md「表面层级」）；重试为 44 点命中区的玻璃图标键。
    final retryButton = GlassActionIcon(
      tooltip: context.l10n.contentRetryThumbnail,
      onPressed: () => retry.value++,
      icon: Icon(
        AppIcons.refresh,
        size: DesignTokens.componentSectionGlyphSize,
        color: colors.text,
      ),
      padding: EdgeInsets.zero,
      constraints: const BoxConstraints(
        minWidth: DesignTokens.componentBarButtonSize,
        minHeight: DesignTokens.componentBarButtonSize,
      ),
    );
    Widget placeholder([String? imageFailure]) => ColoredBox(
      color: colors.block,
      child: Center(
        child: result.connectionState != ConnectionState.done
            ? const ContentLoadingIndicator(
                size: DesignTokens.componentSectionGlyphSize,
              )
            : compact
            ? retryButton
            : Padding(
                padding: const EdgeInsets.all(DesignTokens.spacingXs),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: type.caption,
                      textAlign: TextAlign.center,
                    ),
                    Flexible(
                      child: Text(
                        imageFailure ??
                            failureMessage(
                              result.error,
                              fallback:
                                  context.l10n.contentThumbnailUnavailable,
                            ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: type.caption.copyWith(
                          color: colors.textSecondary,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ),
                    retryButton,
                  ],
                ),
              ),
      ),
    );
    Widget frame(
      BuildContext context,
      Widget child,
      int? frame,
      bool synchronous,
    ) => synchronous
        ? child
        : ContentArrival(
            state: frame != null,
            waiting: frame == null,
            child: frame != null
                ? child
                : ColoredBox(
                    color: colors.block,
                    child: const Center(
                      child: ContentLoadingIndicator(
                        size: DesignTokens.componentSectionGlyphSize,
                      ),
                    ),
                  ),
          );
    if (source.isEmpty) return placeholder();
    return source.startsWith('http')
        ? Image.network(
            source,
            key: ValueKey('$source:${retry.value}'),
            fit: BoxFit.cover,
            frameBuilder: frame,
            cacheWidth: 320,
            errorBuilder: (_, _, _) =>
                placeholder(context.l10n.contentThumbnailFailed),
          )
        : Image(
            image: ResizeImage.resizeIfNeeded(
              320,
              null,
              CachedFileImage(File(source), lease: lease?.cacheLease),
            ),
            key: ValueKey('$source:${retry.value}'),
            fit: BoxFit.cover,
            frameBuilder: frame,
            errorBuilder: (_, _, _) =>
                placeholder(context.l10n.contentThumbnailFailed),
          );
  }
}
