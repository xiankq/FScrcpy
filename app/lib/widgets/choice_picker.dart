import 'package:fscrcpy/styles/generated/design_tokens.g.dart';
import 'package:fscrcpy/styles/theme.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:fscrcpy/widgets/choice_row.dart';
import 'package:fscrcpy/widgets/grouped_list.dart';
import 'package:fscrcpy/styles/locale.dart';
import 'package:fscrcpy/widgets/overlays.dart';

/// 单选弹层。[title] 传 `(l10n) => l10n.xxx`；[label] 和 [disabledReason] 在弹层每次重建时
/// 调用，用 `context.l10n` 取文案时打开期间切换语言也会跟着换。
Future<T?> showChoicePicker<T>({
  required BuildContext context,
  required Localized title,
  required Iterable<T> options,
  required String Function(T) label,
  required bool Function(T) isSelected,
  String? Function(T)? disabledReason,
}) {
  final rows = options.map((option) {
    return Builder(
      builder: (context) {
        // 依赖本弹层的界面语言，切换语言时重建这一行并重新取文字。
        Localizations.localeOf(context);
        final reason = disabledReason?.call(option);
        return ChoiceRow<T>(
          value: option,
          title: Text(label(option)),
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
            labelText: widget.label,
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
