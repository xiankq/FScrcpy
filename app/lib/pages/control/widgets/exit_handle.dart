import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/physics.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:scrcpy_connect/styles/generated/design_tokens.g.dart';
import 'package:scrcpy_connect/styles/theme.dart';
import 'package:scrcpy_connect/widgets/buttons.dart';
import 'package:scrcpy_connect/widgets/desktop_window_frame.dart';
import 'package:scrcpy_connect/widgets/glass/glass_material.dart';
import 'package:scrcpy_connect/widgets/glass/glass_menu.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart' as liquid;
import 'package:scrcpy_connect/widgets/glass/glass_preferences.dart';
import 'package:scrcpy_connect/widgets/glass/glass_tooltip.dart';
import 'package:scrcpy_connect/styles/locale.dart';

class ExitHandle extends StatefulWidget {
  const ExitHandle({
    super.key,
    required this.onExit,
    required this.deviceLabel,
    this.connectionLabel,
    this.soundControl,
    this.onSleep,
    this.onScreenshot,
    this.onConvert,
    this.onMoveToPhone,
    this.onKeyboard,
    this.onRotate,
    this.onSwitchWindow,
    this.independent = false,
  });
  final VoidCallback onExit;
  final String deviceLabel;
  final String? connectionLabel;
  final Widget? soundControl;
  final VoidCallback? onSleep, onScreenshot, onConvert, onKeyboard, onRotate;
  final VoidCallback? onSwitchWindow, onMoveToPhone;
  final bool independent;
  static const initialTopFraction = 0.44;

  /// 初始叠加区域也在恢复内容中预留位置。远控稿将快捷按钮放在右侧，
  /// 顶部随当前窗口高度取中部位置，避免把手机稿的固定左上角坐标带到
  /// 平板、折叠屏或自由缩放窗口。
  static Rect initialBoundsFor(Size viewport, MediaQueryData media) {
    final bounds = _dragBoundsFor(viewport, media);
    final top = (viewport.height * initialTopFraction).clamp(
      bounds.top,
      bounds.bottom,
    );
    return Rect.fromLTWH(bounds.right, top.toDouble(), _hitExtent, _hitExtent);
  }

  @override
  State<ExitHandle> createState() => _ExitHandleState();
}

/// 把手的命中区：贴边时 44×52，拖动时 52×52（Ardot「远控 / 把手」37:1107 高 52）。
const _hitExtent = DesignTokens.componentRemoteHandleHeight;

/// 把手距安全区上下缘的留白。
const _edgeInset = DesignTokens.spacingMd;

/// 握条 2×24（Ardot 37:1108 / 37:1110）。
const _gripSize = Size(2, 24);

/// 工具面板宽 288、内容高约 354（Ardot「远控 / 工具面板」37:1161）。
const _panelWidth = 288.0;

Rect _dragBoundsFor(Size viewport, MediaQueryData media) {
  final padding = media.padding;
  final gestures = media.systemGestureInsets;
  final left = math.max(padding.left, gestures.left);
  final right = math.max(padding.right, gestures.right);
  final top = math.max(padding.top, gestures.top) + _edgeInset;
  final bottom = math.max(padding.bottom, gestures.bottom) + _edgeInset;
  return Rect.fromLTRB(
    left,
    top,
    math.max(left, viewport.width - right - _hitExtent),
    math.max(top, viewport.height - bottom - _hitExtent),
  );
}

class _ExitHandleState extends State<ExitHandle> with TickerProviderStateMixin {
  /// 拖动时为 44 点正圆（Ardot「远控 / 把手 · 拖动」37:1109）。
  static const _dragSize = DesignTokens.componentBarButtonSize;

  /// 贴边时为 12×52 竖条（Ardot「远控 / 把手 · 吸附」37:1107）。
  static const _peekWidth = DesignTokens.componentRemoteHandleWidth;
  static const _hitWidth = DesignTokens.componentBarButtonSize;
  static const _hitHeight = _hitExtent;

  late final AnimationController animation =
      AnimationController.unbounded(vsync: this)..addListener(() {
        setState(() => offset = Offset(animation.value, offset.dy));
      });

  /// 工具面板由库的 GlassPopover 从把手液态展开，收起时缩回把手。
  final popover = liquid.GlassPopoverController();
  Rect dragBounds = Rect.zero;
  Offset offset = Offset.zero;
  bool initialized = false;
  bool dragging = false;
  bool right = true;
  bool get docked => !dragging && !animation.isAnimating;

  void settle([double velocity = 0]) {
    final midpoint = (dragBounds.left + dragBounds.right) / 2;
    final target = offset.dx >= midpoint ? dragBounds.right : dragBounds.left;
    setState(() {
      right = target == dragBounds.right;
      dragging = false;
    });
    if (MediaQuery.disableAnimationsOf(context) ||
        GlassMaterial.reduceMotion(context) ||
        (offset.dx - target).abs() < 0.5) {
      offset = Offset(target, offset.dy);
      return;
    }
    animation.value = offset.dx;
    animation
        .animateWith(
          SpringSimulation(
            const SpringDescription(mass: 1, stiffness: 260, damping: 30),
            offset.dx,
            target,
            velocity,
          ),
        )
        .whenComplete(() => setState(() {}));
  }

  void openPanel() {
    animation.stop();
    popover.open();
  }

  void closePanel() => popover.close();

  VoidCallback? closeThen(VoidCallback? callback) => callback == null
      ? null
      : () {
          closePanel();
          callback();
        };

  @override
  void dispose() {
    animation.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final viewport = constraints.biggest;
      final sourceMedia = MediaQuery.of(context);
      final window = DesktopWindowInsets.of(context);
      final media = window == null
          ? sourceMedia
          : sourceMedia.copyWith(
              padding: sourceMedia.padding.copyWith(
                top: math.max(sourceMedia.padding.top, window.top),
              ),
            );
      dragBounds = _dragBoundsFor(viewport, media);
      if (!initialized) {
        offset = ExitHandle.initialBoundsFor(viewport, media).topLeft;
        initialized = true;
      }
      final rightEdge =
          viewport.width -
          math.max(media.padding.right, media.systemGestureInsets.right);
      final bottomEdge = dragBounds.bottom + _hitHeight;
      final dy = offset.dy.clamp(dragBounds.top, dragBounds.bottom).toDouble();
      final snapX = right ? dragBounds.right : dragBounds.left;
      final dx = docked
          ? snapX
          : offset.dx.clamp(dragBounds.left, dragBounds.right).toDouble();
      final handleLeft = docked && right
          ? math.max(dragBounds.left, rightEdge - _hitWidth)
          : dx;
      final panelWidth = math.min(
        _panelWidth,
        math.max(0.0, rightEdge - dragBounds.left - 2 * DesignTokens.spacingMd),
      );
      final colors = AppColors.of(context);

      final handleVisual = Align(
        alignment: !docked
            ? Alignment.center
            : right
            ? Alignment.centerRight
            : Alignment.centerLeft,
        child: Glass(
          radius: DesignTokens.roundedFull,
          circular: !docked,
          child: SizedBox(
            width: docked ? _peekWidth : _dragSize,
            height: docked ? _hitHeight : _dragSize,
            child: Center(
              child: Container(
                width: _gripSize.width,
                height: _gripSize.height,
                decoration: ShapeDecoration(
                  color: colors.textSecondary,
                  shape: const StadiumBorder(),
                ),
              ),
            ),
          ),
        ),
      );
      return Stack(
        children: [
          Positioned(
            key: const ValueKey('remote-tool-handle-position'),
            left: handleLeft,
            top: dy,
            width: docked ? _hitWidth : _hitExtent,
            height: _hitHeight,
            child: ReopenableGlassPopover(
              controller: popover,
              builder: (key, onClose) => liquid.GlassPopover(
                key: key,
                onClose: onClose,
                controller: popover,
                popoverWidth: panelWidth,
                popoverBorderRadius: DesignTokens.roundedXxl,
                alignment: right
                    ? liquid.GlassMenuAlignment.centerRight
                    : liquid.GlassMenuAlignment.centerLeft,
                quality: opaqueGlass(context)
                    ? liquid.GlassQuality.minimal
                    : null,
                triggerBuilder: (context, _) => Semantics(
                  label: context.l10n.controlExpandTools(
                    widget.deviceLabel,
                    widget.connectionLabel ??
                        context.l10n.controlConnectionUnverified,
                  ),
                  button: true,
                  child: GestureDetector(
                    key: const ValueKey('remote-tool-handle'),
                    behavior: HitTestBehavior.opaque,
                    dragStartBehavior: DragStartBehavior.down,
                    onPanStart: (_) {
                      animation.stop();
                      setState(() {
                        dragging = true;
                        offset = Offset(dx, dy);
                      });
                    },
                    onPanUpdate: (details) => setState(() {
                      offset = Offset(
                        (offset.dx + details.delta.dx).clamp(
                          dragBounds.left,
                          dragBounds.right,
                        ),
                        (offset.dy + details.delta.dy).clamp(
                          dragBounds.top,
                          dragBounds.bottom,
                        ),
                      );
                    }),
                    onPanEnd: (details) =>
                        settle(details.velocity.pixelsPerSecond.dx),
                    onPanCancel: () {
                      if (dragging) settle();
                    },
                    onTap: openPanel,
                    child: handleVisual,
                  ),
                ),
                contentBuilder: (context, close) => EscapeToClose(
                  onClose: close,
                  autofocus: true,
                  child: ConstrainedBox(
                    key: const ValueKey('remote-tool-panel'),
                    constraints: BoxConstraints(
                      maxHeight: bottomEdge - dragBounds.top,
                    ),
                    child: Semantics(
                      container: true,
                      label: context.l10n.controlToolsLabel(
                        widget.independent
                            ? context.l10n.controlModeAppWindow
                            : context.l10n.controlModeFullScreen,
                      ),
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.all(DesignTokens.spacingMd),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          mainAxisSize: MainAxisSize.min,
                          spacing: DesignTokens.spacingSm,
                          children: [
                            _PanelHeader(
                              deviceLabel: widget.deviceLabel,
                              connectionLabel:
                                  widget.connectionLabel ??
                                  context.l10n.controlConnectionUnverified,
                              onCollapse: closePanel,
                            ),
                            LayoutBuilder(
                              builder: (context, limits) {
                                final tileWidth =
                                    limits.maxWidth /
                                    (limits.maxWidth < 192 ? 2 : 3);
                                return Wrap(
                                  children: [
                                    for (final action in [
                                      widget.soundControl ??
                                          RemoteToolAction(
                                            icon: LucideIcons.volume2,
                                            label:
                                                context.l10n.controlAudioLabel,
                                          ),
                                      RemoteToolAction(
                                        icon: LucideIcons.moon,
                                        label: context.l10n.controlSleep,
                                        onPressed: closeThen(widget.onSleep),
                                      ),
                                      RemoteToolAction(
                                        icon: LucideIcons.camera,
                                        label: context.l10n.controlScreenshot,
                                        onPressed: closeThen(
                                          widget.onScreenshot,
                                        ),
                                      ),
                                      if (!widget.independent)
                                        RemoteToolAction(
                                          icon: LucideIcons.appWindow,
                                          label: context
                                              .l10n
                                              .controlConvertToAppWindow,
                                          onPressed: closeThen(
                                            widget.onConvert,
                                          ),
                                        ),
                                      if (widget.independent)
                                        RemoteToolAction(
                                          icon: LucideIcons.smartphone,
                                          label: context
                                              .l10n
                                              .controlMoveToPhoneScreen,
                                          onPressed: closeThen(
                                            widget.onMoveToPhone,
                                          ),
                                        ),
                                      RemoteToolAction(
                                        icon: LucideIcons.keyboard,
                                        label: context.l10n.controlKeyboard,
                                        onPressed: closeThen(widget.onKeyboard),
                                      ),
                                      RemoteToolAction(
                                        icon: LucideIcons.rotateCw,
                                        label: context.l10n.controlRotate,
                                        onPressed: closeThen(widget.onRotate),
                                      ),
                                      if (widget.onSwitchWindow != null)
                                        RemoteToolAction(
                                          icon: LucideIcons.layoutGrid,
                                          label:
                                              context.l10n.controlSwitchWindow,
                                          onPressed: closeThen(
                                            widget.onSwitchWindow,
                                          ),
                                        ),
                                    ])
                                      SizedBox(width: tileWidth, child: action),
                                  ],
                                );
                              },
                            ),
                            // 「关闭画面」（Ardot 37:1174）。
                            AppButton(
                              role: AppButtonRole.destructiveOnGlass,
                              expand: true,
                              icon: LucideIcons.power,
                              label: context.l10n.controlCloseScreen,
                              onPressed: closeThen(widget.onExit),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      );
    },
  );
}

/// 面板头：设备名 `headline` + 连接状态 `footnote`（Ardot 37:1162，内距 8/4、间距 2），
/// 行尾保留收起按钮供读屏和键盘关闭面板。
class _PanelHeader extends StatelessWidget {
  const _PanelHeader({
    required this.deviceLabel,
    required this.connectionLabel,
    required this.onCollapse,
  });

  final String deviceLabel;
  final String connectionLabel;
  final VoidCallback onCollapse;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final type = AppTypography.of(context);
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(
        DesignTokens.spacingSm,
        DesignTokens.spacingXs,
        0,
        DesignTokens.spacingXs,
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: DesignTokens.spacingXxs,
              children: [
                Text(
                  deviceLabel,
                  style: type.headline,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  connectionLabel,
                  style: type.footnote.copyWith(color: colors.textSecondary),
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: context.l10n.controlCollapseTools,
            onPressed: onCollapse,
            iconSize: DesignTokens.componentSectionGlyphSize,
            color: colors.textSecondary,
            constraints: const BoxConstraints.tightFor(
              width: DesignTokens.componentCompactButtonSize,
              height: DesignTokens.componentCompactButtonSize,
            ),
            padding: EdgeInsets.zero,
            icon: const Icon(AppIcons.close),
          ),
        ],
      ),
    );
  }
}

/// 工具项（Ardot「远控 / 工具项」37:1153）：88×72，内距 4/12，图形 24 在上、
/// `caption` 标签在下、间距 8，按下时为 16 圆角的 `glass-on-glass` 底。
class RemoteToolAction extends StatelessWidget {
  const RemoteToolAction({
    super.key,
    required this.icon,
    required this.label,
    this.description,
    this.onPressed,
  });

  final IconData icon;
  final String label;
  final String? description;
  final VoidCallback? onPressed;

  /// 工具项最小高 72（Ardot 37:1153）。
  static const _minHeight = 72.0;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final type = AppTypography.of(context);
    final action = TextButton(
      style: ButtonStyle(
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        splashFactory: NoSplash.splashFactory,
        minimumSize: const WidgetStatePropertyAll(Size(0, _minHeight)),
        padding: const WidgetStatePropertyAll(
          EdgeInsets.symmetric(
            horizontal: DesignTokens.spacingXs,
            vertical: DesignTokens.spacingMd,
          ),
        ),
        shape: const WidgetStatePropertyAll(
          RoundedSuperellipseBorder(
            borderRadius: BorderRadius.all(
              Radius.circular(DesignTokens.roundedMd),
            ),
          ),
        ),
        textStyle: WidgetStatePropertyAll(type.caption),
        foregroundColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.disabled)
              ? colors.disabled
              : colors.text,
        ),
        overlayColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.pressed)
              ? colors.glassFill
              : colors.page.withAlpha(0),
        ),
      ),
      onPressed: onPressed,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        spacing: DesignTokens.spacingSm,
        children: [
          Icon(icon, size: DesignTokens.componentBarGlyphSize),
          Text(label, textAlign: TextAlign.center),
        ],
      ),
    );
    return description == null
        ? action
        : AppTooltip(message: description!, child: action);
  }
}
