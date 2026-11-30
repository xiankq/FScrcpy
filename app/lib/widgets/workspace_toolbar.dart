import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:scrcpy_connect/styles/generated/design_tokens.g.dart';
import 'package:scrcpy_connect/widgets/desktop_window_frame.dart';
import 'package:scrcpy_connect/widgets/glass/glass_menu.dart';

/// Carries page identity and actions within the workspace.
class WorkspaceToolbar extends StatelessWidget {
  const WorkspaceToolbar({
    super.key,
    required this.title,
    required this.titleContent,
    required this.titleStyle,
    required this.leading,
    required this.actions,
    required this.actionMargin,
    required this.trailingAction,
    required this.onBack,
    required this.hasBack,
    required this.draggableTitle,
  });

  final String title;
  final Widget? titleContent;
  final TextStyle? titleStyle;
  final Widget? leading;
  final Widget? actions;
  final double actionMargin;
  final Widget? trailingAction;
  final VoidCallback onBack;
  final bool hasBack;
  final bool draggableTitle;

  @override
  Widget build(BuildContext context) {
    final backLabel = MaterialLocalizations.of(context).backButtonTooltip;
    final window = DesktopWindowInsets.of(context);
    final trailing = <Widget>[?actions, ?trailingAction];
    final heading = ConstrainedBox(
      constraints: const BoxConstraints(
        minHeight: DesignTokens.componentBarButtonSize,
      ),
      child: Align(
        alignment: AlignmentDirectional.centerStart,
        heightFactor: 1,
        child:
            titleContent ??
            Text(
              title,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: titleStyle,
            ),
      ),
    );
    final leadingSlot = leading != null || hasBack;
    // 页头行高 72，位于安全区或桌面沉浸标题栏之下；起始距边根页 16、有返回时 8。
    return Padding(
      padding: EdgeInsets.fromLTRB(
        leadingSlot ? DesignTokens.spacingSm : DesignTokens.spacingLg,
        math.max(MediaQuery.paddingOf(context).top, window?.top ?? 0),
        actionMargin,
        0,
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(
          maxWidth: DesignTokens.componentPageMaxWidth,
          minHeight: DesignTokens.componentPageBarHeight,
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            if (leading != null)
              leading!
            else if (hasBack)
              Tooltip(
                message: backLabel,
                excludeFromSemantics: true,
                child: GlassToolbarIconButton(
                  semanticLabel: backLabel,
                  onPressed: onBack,
                  icon: const Icon(AppIcons.back),
                ),
              ),
            if (leadingSlot) const SizedBox(width: DesignTokens.spacingSm),
            Expanded(
              child: DesktopWindowDragArea(
                enabled: draggableTitle,
                child: heading,
              ),
            ),
            if (trailing.isNotEmpty) ...[
              const SizedBox(width: DesignTokens.spacingSm),
              ...trailing,
            ],
          ],
        ),
      ),
    );
  }
}
