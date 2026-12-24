import 'package:fscrcpy/styles/generated/design_tokens.g.dart';
import 'package:fscrcpy/styles/theme.dart';
import 'package:fscrcpy/widgets/single_line_text.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart' as liquid;
import 'package:material_ui/material_ui.dart';
import 'package:fscrcpy/widgets/choice_row.dart';
import 'package:fscrcpy/widgets/glass/glass_material.dart';
import 'package:fscrcpy/widgets/grouped_list.dart';
import 'package:fscrcpy/styles/locale.dart';
import 'package:fscrcpy/widgets/overlays.dart';

/// 在弹层自己的界面语言下构建标题、选项和禁用说明。
Future<T?> showChoicePicker<T>({
  required BuildContext context,
  required Localized title,
  required Iterable<T> options,
  required String Function(AppLocalizations, T) label,
  required bool Function(T) isSelected,
  String? Function(AppLocalizations, T)? disabledReason,
  BuildContext? anchor,
}) async {
  final choices = options.toList();
  final box = anchor?.findRenderObject();
  if (choices.length <= 5 && box is RenderBox) {
    final colors = AppColors.of(context);
    final type = AppTypography.of(context);
    T? selection;
    await liquid.showGlassContextMenu<void>(
      context: context,
      targetRect: box.localToGlobal(Offset.zero) & box.size,
      menuWidth: DesignTokens.componentMenuWidth,
      borderRadius: DesignTokens.componentMenuRounded,
      rowBorderRadius: DesignTokens.componentMenuItemRounded,
      quality: GlassMaterial.quality(context),
      barrierColor: colors.scrim,
      actions: [
        for (final option in choices)
          Builder(
            builder: (context) {
              final strings = context.l10n;
              final name = label(strings, option);
              final reason = disabledReason?.call(strings, option);
              return liquid.GlassContextMenuAction(
                isSelected: isSelected(option),
                enabled: reason == null,
                onPressed: () => selection = option,
                child: Text(
                  reason == null ? name : '$name\n$reason',
                  style: type.subheadline,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              );
            },
          ),
      ],
    );
    return selection;
  }
  final rows = choices.map((option) {
    return Builder(
      builder: (context) {
        final strings = context.l10n;
        final reason = disabledReason?.call(strings, option);
        return ChoiceRow<T>(
          value: option,
          title: Text(label(strings, option)),
          selected: isSelected(option),
          disabledReason: reason,
          onChanged: reason == null
              ? (value) => Navigator.pop(context, value)
              : null,
        );
      },
    );
  }).toList();
  // 单选弹层：居中标题 + 左侧关闭键，点选一项即生效并关闭，不需要确认键。
  return showAppModalSheet<T>(
    context: context,
    fittedHeight:
        SheetHeader.height +
        DesignTokens.spacingSm +
        rows.length * DesignTokens.componentListRowHeight +
        DesignTokens.spacingXxl,
    builder: (context) => SafeArea(
      top: false,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SheetHeader(title: title(context.l10n)),
          Flexible(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(
                DesignTokens.componentSheetPadding,
                DesignTokens.spacingSm,
                DesignTokens.componentSheetPadding,
                DesignTokens.spacingLg,
              ),
              child: SettingsGroup(
                separatorIndent: DesignTokens.componentListRowPadding,
                children: rows,
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

/// The trigger stays in its form while the selection gets a modal route.
class ChoiceField extends StatefulWidget {
  const ChoiceField({
    super.key,
    required this.value,
    required this.onPressed,
    this.label,
    this.errorText,
  });

  final String value;
  final String? label;
  final String? errorText;
  final Future<void> Function(Offset anchor)? onPressed;

  @override
  State<ChoiceField> createState() => _ChoiceFieldState();
}

class _ChoiceFieldState extends State<ChoiceField> {
  bool _focused = false;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final type = AppTypography.of(context);
    const radius = BorderRadius.all(
      Radius.circular(DesignTokens.componentInputRounded),
    );
    final enabled = widget.onPressed != null;
    return Semantics(
      button: true,
      child: InkWell(
        onFocusChange: (focused) => setState(() => _focused = focused),
        onTap: widget.onPressed == null
            ? null
            : () {
                final box = context.findRenderObject()! as RenderBox;
                widget.onPressed!(
                  box.localToGlobal(box.size.center(Offset.zero)),
                );
              },
        borderRadius: radius,
        child: InputDecorator(
          isFocused: _focused,
          decoration: InputDecoration(
            label: widget.label == null ? null : SingleLineText(widget.label!),
            errorText: widget.errorText,
            enabled: enabled,
            filled: true,
            fillColor: colors.inset,
            constraints: const BoxConstraints(
              minHeight: DesignTokens.componentInputHeight,
            ),
            contentPadding: const EdgeInsetsDirectional.fromSTEB(
              DesignTokens.componentInputPadding,
              DesignTokens.spacingMd,
              DesignTokens.spacingXs,
              DesignTokens.spacingMd,
            ),
            border: const OutlineInputBorder(
              borderRadius: radius,
              borderSide: BorderSide.none,
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: radius,
              borderSide: BorderSide(
                color: colors.primary,
                width: DesignTokens.componentControlFocusSize,
              ),
            ),
            suffixIconConstraints: const BoxConstraints(
              minWidth: DesignTokens.componentBarButtonSize,
              minHeight: DesignTokens.componentBarButtonSize,
            ),
            suffixIcon: Icon(
              LucideIcons.chevronDown,
              size: DesignTokens.componentChevronSize,
              color: enabled ? colors.textSecondary : colors.disabled,
            ),
          ),
          isEmpty: false,
          child: Text(
            widget.value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: type.body.copyWith(
              color: enabled ? colors.text : colors.disabled,
            ),
          ),
        ),
      ),
    );
  }
}
