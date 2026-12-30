import 'package:fscrcpy/styles/theme.dart';
import 'package:material_ui/material_ui.dart';
import 'package:fscrcpy/widgets/list_icon_badge.dart';
import 'package:fscrcpy/widgets/list_row.dart';
import 'package:fscrcpy/widgets/single_line_text.dart';

/// 设置行（Ardot 列表行「前导=色块」）：功能图标块 + 标题，可带副标题、行尾值与控件。
///
/// 有 [onTap] 且没有 [trailing] 时是导航行，行尾显示箭头。危险动作不用列表行，
/// 用页面上的通栏危险胶囊（design.md「列表」）。
class SettingsRow extends StatelessWidget implements GroupedRow {
  const SettingsRow({
    super.key,
    required this.icon,
    required this.title,
    this.color,
    this.subtitle,
    this.value,
    this.trailing,
    this.onTap,
    this.enabled = true,
    this.singleLineTitle = false,
  });

  final IconData icon;
  final Color? color;

  final String title;
  final String? subtitle, value;
  final Widget? trailing;
  final VoidCallback? onTap;

  /// 关闭时整行与色块呈禁用色。导航行未提供 [onTap] 时不必关闭。
  final bool enabled;
  final bool singleLineTitle;

  @override
  double get separatorIndent => tileRowSeparatorIndent;

  @override
  Widget build(BuildContext context) => AppListRow(
    enabled: enabled,
    onTap: onTap,
    leading: ListIconBadge(
      icon: icon,
      enabled: enabled,
      backgroundColor: color,
      iconColor:
          color == null && Theme.of(context).brightness == Brightness.dark
          ? AppColors.of(context).textSecondary
          : null,
    ),
    title: singleLineTitle ? SingleLineText(title) : Text(title),
    subtitle: subtitle == null ? null : WordFitText(Text(subtitle!)),
    subtitleMaxLines: null,
    value: value,
    trailing: trailing,
    chevron: trailing == null && onTap != null,
  );
}
