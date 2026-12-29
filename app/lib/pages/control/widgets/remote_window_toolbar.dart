import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:fscrcpy/pages/control/widgets/remote_tools.dart';
import 'package:fscrcpy/styles/generated/design_tokens.g.dart';
import 'package:fscrcpy/styles/locale.dart';
import 'package:fscrcpy/styles/motion.dart';
import 'package:fscrcpy/styles/theme.dart';
import 'package:fscrcpy/widgets/glass/glass_material.dart';
import 'package:fscrcpy/widgets/glass/glass_menu.dart';
import 'package:fscrcpy/widgets/glass/glass_tooltip.dart';

/// 桌面远控窗口的工具条：平时不占画面，指针移到窗口顶部才出现，离开后收起。
///
/// 打开画面后先显示几秒，让人知道它在哪。读屏或切换控制时一直显示。
class RemoteWindowToolbar extends StatefulWidget {
  const RemoteWindowToolbar({
    super.key,
    required this.tools,
    required this.onTop,
    required this.onToggleOnTop,
    this.soundControl,
  });

  final RemoteTools tools;
  final ValueListenable<bool> onTop;
  final VoidCallback onToggleOnTop;
  final Widget? soundControl;

  @override
  State<RemoteWindowToolbar> createState() => _RemoteWindowToolbarState();
}

/// 顶部感应带高度，落在手机状态栏以内，不挡应用自己的标题栏。
const _senseHeight = 10.0;

/// 指针停留这么久才出现：从标题栏划进画面时不闪。
const _dwell = Duration(milliseconds: 180);
const _linger = Duration(milliseconds: 500);
const _introduction = Duration(seconds: 3);

class _RemoteWindowToolbarState extends State<RemoteWindowToolbar> {
  Timer? _timer;
  bool _visible = true;
  bool _hovering = false;
  bool _menuOpen = false;

  @override
  void initState() {
    super.initState();
    _hideAfter(_introduction);
  }

  void _show([Duration delay = Duration.zero]) {
    _timer?.cancel();
    if (_visible) return;
    _timer = Timer(delay, () => setState(() => _visible = true));
  }

  void _hideAfter(Duration delay) {
    _timer?.cancel();
    _timer = Timer(delay, () {
      if (_hovering || _menuOpen) return;
      setState(() => _visible = false);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _openMenu(
    BuildContext anchor,
    Future<void> Function(BuildContext) open,
  ) async {
    setState(() => _menuOpen = true);
    try {
      await open(anchor);
    } finally {
      if (mounted) {
        setState(() => _menuOpen = false);
        _hideAfter(_linger);
      }
    }
  }

  Future<void> _more(BuildContext anchor) => _openMenu(anchor, (anchor) {
    final tools = widget.tools;
    final box = anchor.findRenderObject()! as RenderBox;
    var quality = false;
    return showGlassActionMenu(
      context: anchor,
      targetRect: box.localToGlobal(Offset.zero) & box.size,
      actions: (context) => [
        if (tools.onQuality != null)
          GlassMenuAction(
            label: context.l10n.controlClarity,
            icon: const Icon(LucideIcons.gauge),
            onPressed: () => quality = true,
          ),
        for (final tool in [
          if (!tools.readOnly) tools.windowTool(context.l10n),
          if (!tools.readOnly) tools.refreshTool(context.l10n),
          ?tools.switchTool(context.l10n),
          if (!tools.readOnly) tools.lockTool(context.l10n),
        ])
          GlassMenuAction(
            label: tool.label,
            icon: Icon(tool.icon),
            onPressed: tool.onPressed,
          ),
      ],
    ).then((_) async {
      if (quality && anchor.mounted) await tools.onQuality!(anchor);
    });
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final tools = widget.tools;
    final visible =
        _visible || _menuOpen || MediaQuery.accessibleNavigationOf(context);
    final duration = reduceMotionOf(context) ? Duration.zero : _fade;
    Widget button(RemoteToolItem tool, {bool active = false}) =>
        RemoteToolbarButton(
          icon: tool.icon,
          label: tool.label,
          active: active,
          onPressed: tool.onPressed,
        );
    return Stack(
      children: [
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          height: _senseHeight,
          child: Listener(
            behavior: HitTestBehavior.translucent,
            onPointerDown: (event) {
              // 触摸屏没有悬停，点一下顶边就出现。
              if (event.kind == PointerDeviceKind.touch) {
                _show();
                _hideAfter(_introduction);
              }
            },
            child: MouseRegion(
              opaque: false,
              onEnter: (event) {
                // 正在画面里拖动，例如下拉通知栏。
                if (!event.down) _show(_dwell);
              },
              onExit: (_) {
                if (!_visible) _timer?.cancel();
              },
            ),
          ),
        ),
        Positioned(
          top: DesignTokens.spacingXs,
          left: 0,
          right: 0,
          child: IgnorePointer(
            ignoring: !visible,
            child: ExcludeSemantics(
              excluding: !visible,
              child: AnimatedSlide(
                duration: duration,
                curve: Curves.easeOutCubic,
                offset: visible ? Offset.zero : const Offset(0, -.4),
                child: AnimatedOpacity(
                  duration: duration,
                  opacity: visible ? 1 : 0,
                  child: Center(
                    child: MouseRegion(
                      onEnter: (_) {
                        _hovering = true;
                        _timer?.cancel();
                      },
                      onExit: (_) {
                        _hovering = false;
                        _hideAfter(_linger);
                      },
                      child: Semantics(
                        container: true,
                        label: l10n.controlToolsLabel(
                          tools.independent
                              ? l10n.controlModeAppWindow
                              : l10n.controlModeFullScreen,
                        ),
                        child: Glass(
                          key: const ValueKey('remote-window-toolbar'),
                          radius: DesignTokens.roundedFull,
                          child: Padding(
                            padding: const EdgeInsets.all(
                              DesignTokens.spacingXs,
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                ?widget.soundControl,
                                button(tools.screenshotTool(l10n)),
                                if (!tools.readOnly) ...[
                                  button(
                                    tools.screenOffTool(l10n),
                                    active: tools.phoneScreenOff,
                                  ),
                                  button(
                                    RemoteToolItem(
                                      icon: LucideIcons.languages,
                                      label: l10n.controlInputMethod,
                                      onPressed: tools.onKeyboard,
                                    ),
                                    active: tools.keyboardActive,
                                  ),
                                  button(tools.rotateTool(l10n)),
                                ],
                                ValueListenableBuilder(
                                  valueListenable: widget.onTop,
                                  builder: (context, onTop, _) =>
                                      RemoteToolbarButton(
                                        icon: onTop
                                            ? LucideIcons.pinOff
                                            : LucideIcons.pin,
                                        label: onTop
                                            ? context.l10n.controlUnpinWindow
                                            : context.l10n.controlPinWindow,
                                        active: onTop,
                                        onPressed: widget.onToggleOnTop,
                                      ),
                                ),
                                Builder(
                                  builder: (context) => RemoteToolbarButton(
                                    icon: AppIcons.more,
                                    label: l10n.filesMore,
                                    onPressed: () => unawaited(_more(context)),
                                  ),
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
            ),
          ),
        ),
      ],
    );
  }
}

const _fade = Duration(milliseconds: 200);

/// 工具条里的图标按钮；打开状态用主色图形和一层填充，不只靠颜色区分。
class RemoteToolbarButton extends StatelessWidget {
  const RemoteToolbarButton({
    super.key,
    required this.icon,
    required this.label,
    required this.onPressed,
    this.description,
    this.active = false,
  });

  final IconData icon;
  final String label;
  final String? description;
  final VoidCallback? onPressed;
  final bool active;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return AppTooltip(
      message: description ?? label,
      child: Semantics(
        toggled: active ? true : null,
        child: IconButton(
          onPressed: onPressed,
          iconSize: DesignTokens.componentSectionGlyphSize,
          color: active ? colors.primary : colors.text,
          style: IconButton.styleFrom(
            backgroundColor: active ? colors.glassFill : null,
          ),
          constraints: const BoxConstraints.tightFor(
            width: DesignTokens.componentCompactButtonSize,
            height: DesignTokens.componentCompactButtonSize,
          ),
          padding: EdgeInsets.zero,
          icon: Icon(icon, semanticLabel: label),
        ),
      ),
    );
  }
}
