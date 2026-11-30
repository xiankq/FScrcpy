import 'package:fscrcpy/core/settings/app_locale.dart';

/// 按界面语言生成一句文字的函数：`(l10n) => l10n.settingsUpToDate`。
typedef Localized = String Function(AppLocalizations l10n);

/// 能力层交给界面的一句话：能力层决定说什么，界面在显示时按当时的语言生成文字。
/// 保存在状态里的文字都用它，切换语言后已经显示的内容跟着换。
///
/// [id] 写文案键名，带参数时连同参数一起参与相等比较，状态没变时不触发重建。
final class AppText {
  const AppText(this.id, Localized text, [this.arguments = const []])
    : _text = text,
      _verbatim = null;

  /// 原样显示、不翻译的文字：设备名、文件名等用户数据，或系统直接给出的说明。
  const AppText.verbatim(String text)
    : id = '',
      arguments = const [],
      _text = null,
      _verbatim = text;

  final String id;
  final List<Object?> arguments;
  final Localized? _text;
  final String? _verbatim;

  /// 按 [localizations] 的语言生成文字；界面里用 `context.text(appText)`。
  String of(AppLocalizations localizations) =>
      _verbatim ?? _text!(localizations);

  /// 诊断和没有界面语言上下文的地方使用当前界面语言。
  @override
  String toString() => of(l10n);

  @override
  bool operator ==(Object other) =>
      other is AppText &&
      other.id == id &&
      other._verbatim == _verbatim &&
      _sameArguments(other.arguments, arguments);

  @override
  int get hashCode => Object.hash(id, _verbatim, Object.hashAll(arguments));
}

bool _sameArguments(List<Object?> a, List<Object?> b) {
  if (a.length != b.length) return false;
  for (var index = 0; index < a.length; index++) {
    if (a[index] != b[index]) return false;
  }
  return true;
}
