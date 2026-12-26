import 'package:material_ui/material_ui.dart';
import 'package:fscrcpy/styles/generated/design_tokens.g.dart';
import 'package:fscrcpy/styles/theme.dart';

/// 序号圆点（Ardot 帮助步骤 37:2500）。
const _numberSize = 28.0;

/// 要照着做的步骤：圆点序号加 `subheadline` 正文，步骤之间 12。
class NumberedSteps extends StatelessWidget {
  const NumberedSteps(this.steps, {super.key});
  final List<String> steps;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final type = AppTypography.of(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (index, step) in steps.indexed) ...[
          if (index > 0) const SizedBox(height: DesignTokens.spacingMd),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                constraints: const BoxConstraints(
                  minWidth: _numberSize,
                  minHeight: _numberSize,
                ),
                alignment: Alignment.center,
                decoration: ShapeDecoration(
                  color: colors.primaryContainer,
                  shape: const StadiumBorder(),
                ),
                child: Text(
                  '${index + 1}',
                  style: type.label.copyWith(color: colors.onPrimaryContainer),
                ),
              ),
              const SizedBox(width: DesignTokens.spacingMd),
              Expanded(
                child: Padding(
                  // 首行与 28 点序号居中对齐（subheadline 行高 20）。
                  padding: const EdgeInsets.only(top: DesignTokens.spacingXs),
                  child: Text(step, style: type.subheadline),
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }
}
