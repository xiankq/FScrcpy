import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:fscrcpy/styles/generated/design_tokens.g.dart';
import 'package:fscrcpy/widgets/desktop_window_frame.dart';
import 'package:fscrcpy/widgets/glass/glass_menu.dart';
import 'package:fscrcpy/widgets/single_line_text.dart';

/// Carries page identity and actions within the workspace.
class WorkspaceToolbar extends StatelessWidget {
  const WorkspaceToolbar({
    super.key,
    required this.title,
    required this.titleContent,
    required this.titleStyle,
    required this.leading,
    required this.actions,
    required this.height,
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
  final double height;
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
        child: titleContent ?? SingleLineText(title, style: titleStyle),
      ),
    );
    final leadingSlot = leading != null || hasBack;
    // 页头位于安全区或桌面沉浸标题栏下，操作与正文卡片对齐。
    return Padding(
      padding: EdgeInsets.fromLTRB(
        DesignTokens.componentPagePadding,
        math.max(MediaQuery.paddingOf(context).top, window?.top ?? 0),
        DesignTokens.componentPagePadding,
        0,
      ),
      child: ConstrainedBox(
        constraints: BoxConstraints(minHeight: height),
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
