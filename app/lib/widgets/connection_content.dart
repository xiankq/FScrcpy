import 'package:material_ui/material_ui.dart';
import 'package:fscrcpy/widgets/single_line_text.dart';
import 'package:fscrcpy/styles/generated/design_tokens.g.dart';
import 'package:fscrcpy/styles/theme.dart';
import 'package:fscrcpy/widgets/dialogs.dart';
import 'package:fscrcpy/widgets/overlays.dart';
import 'package:fscrcpy/styles/locale.dart';

/// 连接与授权表单共用正文和字段反馈，适用于设备设置以及内嵌 USB、二维码内容。
///
/// 字段为 `input`：输入 `body`；标签、说明 `footnote` + 次要色，错误 `footnote` + `error`。
class ConnectionContent extends StatelessWidget {
  const ConnectionContent({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = AppColors.of(context);
    final type = AppTypography.of(context);
    final body = type.body;
    final caption = type.footnote.copyWith(color: colors.textSecondary);
    TextStyle labelStyle(TextStyle style, Set<WidgetState> states) =>
        style.copyWith(
          color: states.contains(WidgetState.error)
              ? colors.error
              : states.contains(WidgetState.focused)
              ? colors.text
              : colors.textSecondary,
        );
    return Theme(
      data: theme.copyWith(
        textTheme: theme.textTheme.copyWith(titleLarge: body, bodyLarge: body),
        inputDecorationTheme: theme.inputDecorationTheme.copyWith(
          isDense: true,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: DesignTokens.componentInputPadding,
            vertical: DesignTokens.spacingSm,
          ),
          labelStyle: WidgetStateTextStyle.resolveWith(
            (states) => labelStyle(body, states),
          ),
          // InputDecorator 会将浮动标签缩放为 0.75 倍。
          floatingLabelStyle: WidgetStateTextStyle.resolveWith(
            (states) => labelStyle(
              caption.copyWith(fontSize: caption.fontSize! / .75),
              states,
            ),
          ),
          hintStyle: body.copyWith(color: colors.textSecondary),
          helperStyle: caption,
          helperMaxLines: 3,
          errorMaxLines: 3,
          errorStyle: type.footnote.copyWith(color: colors.error),
          counterStyle: caption,
        ),
      ),
      child: DefaultTextStyle(style: body, child: child),
    );
  }
}

/// 授权与连接切换保持表单文字的可读字号。
/// 文字参数的写法同 [confirm]。
Future<bool> confirmConnectionChange(
  BuildContext context,
  Localized title,
  Localized message, {
  required Localized action,
  bool danger = false,
}) async =>
    await showAppDialog<bool>(
      context: context,
      builder: (dialogContext) => ConnectionContent(
        child: AppAlertDialog(
          glass: true,
          title: Text(title(dialogContext.l10n)),
          content: Text(message(dialogContext.l10n)),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: SingleLineText(context.l10n.commonCancel),
            ),
            FilledButton(
              style: danger ? destructiveFilledStyle(dialogContext) : null,
              onPressed: () => Navigator.pop(dialogContext, true),
              child: SingleLineText(action(dialogContext.l10n)),
            ),
          ],
        ),
      ),
    ) ??
    false;
