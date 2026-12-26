import 'package:flutter/rendering.dart';
import 'package:fscrcpy/core/platform/desktop_drop.dart';
import 'package:fscrcpy/styles/generated/design_tokens.g.dart';
import 'package:fscrcpy/styles/motion.dart';
import 'package:fscrcpy/styles/theme.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// 把系统送来的拖放交给指针所在的 [FileDropRegion]；主窗口和手机窗口共用。
///
/// 按画面命中查找接收者：弹窗盖住的区域收不到，重叠时最里面的优先。
abstract final class FileDrops {
  /// 系统窗口句柄对应的视图；主窗口的句柄固定为 0。
  static final _views = <int, int>{};
  static _FileDropRegionState? _active;
  static bool _listening = false;

  static void _listen() {
    if (_listening || !DesktopDrop.supported) return;
    _listening = true;
    DesktopDrop.listen(
      over: (window, position) {
        final region = _at(window, position);
        _activate(region);
        return region != null;
      },
      leave: (_) => _activate(null),
      drop: (window, position, paths) {
        final region = _at(window, position);
        _activate(null);
        if (region != null && paths.isNotEmpty) region.widget.onDrop!(paths);
      },
    );
  }

  /// 登记一个手机窗口，返回注销。
  static VoidCallback attach(int window, int viewId) {
    _views[window] = viewId;
    DesktopDrop.register(window).ignore();
    return () => _views.remove(window);
  }

  static _FileDropRegionState? _at(int window, Offset position) {
    final viewId = window == 0
        ? WidgetsBinding.instance.platformDispatcher.implicitView?.viewId
        : _views[window];
    if (viewId == null) return null;
    final result = HitTestResult();
    WidgetsBinding.instance.hitTestInView(result, position, viewId);
    for (final entry in result.path) {
      if (entry.target
          case RenderMetaData(metaData: final _FileDropRegionState region)
          when region.mounted && region.widget.onDrop != null) {
        return region;
      }
    }
    return null;
  }

  static void _activate(_FileDropRegionState? region) {
    if (identical(_active, region)) return;
    _active?._setActive(false);
    _active = region;
    region?._setActive(true);
  }
}

/// 可以把文件拖进来的区域。拖到上方时压一层底色并说明松手会怎样。
class FileDropRegion extends StatefulWidget {
  const FileDropRegion({
    super.key,
    required this.label,
    required this.onDrop,
    required this.child,
    this.borderRadius = BorderRadius.zero,
  });

  final String label;

  /// 为空时不接收，例如设备没有连接。
  final void Function(List<String> paths)? onDrop;
  final BorderRadius borderRadius;
  final Widget child;

  @override
  State<FileDropRegion> createState() => _FileDropRegionState();
}

class _FileDropRegionState extends State<FileDropRegion> {
  bool _over = false;

  @override
  void initState() {
    super.initState();
    FileDrops._listen();
  }

  void _setActive(bool value) {
    if (mounted && _over != value) setState(() => _over = value);
  }

  @override
  void dispose() {
    if (identical(FileDrops._active, this)) FileDrops._active = null;
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!DesktopDrop.supported) return widget.child;
    final colors = AppColors.of(context);
    return MetaData(
      metaData: this,
      behavior: HitTestBehavior.translucent,
      child: Stack(
        fit: StackFit.passthrough,
        children: [
          widget.child,
          Positioned.fill(
            child: IgnorePointer(
              child: AnimatedOpacity(
                opacity: _over ? 1 : 0,
                duration: reduceMotionOf(context)
                    ? Duration.zero
                    : contentArrivalDuration,
                child: _over
                    ? Semantics(
                        liveRegion: true,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            color: colors.primaryContainer.withValues(
                              alpha: .92,
                            ),
                            borderRadius: widget.borderRadius,
                            border: Border.all(color: colors.primary, width: 2),
                          ),
                          child: _Hint(label: widget.label),
                        ),
                      )
                    : const SizedBox.expand(),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Hint extends StatelessWidget {
  const _Hint({required this.label});
  final String label;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final text = Text(
      label,
      textAlign: TextAlign.center,
      maxLines: 2,
      overflow: TextOverflow.ellipsis,
      style: AppTypography.of(context).headline
          .copyWith(color: colors.onPrimaryContainer),
    );
    return LayoutBuilder(
      builder: (context, constraints) => Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: DesignTokens.spacingLg,
          ),
          // 设备卡只有一行高，放不下图形时只留文字。
          child: constraints.maxHeight < 120
              ? text
              : Column(
                  mainAxisSize: MainAxisSize.min,
                  spacing: DesignTokens.spacingMd,
                  children: [
                    Icon(
                      LucideIcons.fileDown,
                      size: DesignTokens.spacingXxxl,
                      color: colors.onPrimaryContainer,
                    ),
                    text,
                  ],
                ),
        ),
      ),
    );
  }
}
