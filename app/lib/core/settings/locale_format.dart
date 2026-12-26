import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';
import 'package:fscrcpy/core/settings/app_locale.dart';

/// 按当前界面语言格式化给用户看的数字、大小、百分比和日期。
/// 繁体中文用台湾的日期写法；其余语言直接用界面语言的区域。
String get _locale => switch (l10n.localeName) {
  'zh_Hant' => 'zh_TW',
  final name => name,
};

bool _dateDataReady = false;

DateFormat _date(DateFormat Function(String locale) pattern) {
  if (!_dateDataReady) {
    // 本地日期数据同步写入；已初始化的区域保持不变。
    initializeDateFormatting();
    _dateDataReady = true;
  }
  return pattern(_locale);
}

/// 文件或存储大小。小于 1 KB 显示整数字节，其余最多保留 [decimals] 位小数并去掉末尾的零。
String bytes(Object? input, {int decimals = 1}) {
  final amount = num.tryParse('$input') ?? 0;
  if (amount < 1024) {
    return l10n.sysSizeBytes(
      NumberFormat.decimalPattern(_locale).format(amount.toInt()),
    );
  }
  final (divisor, unit) = switch (amount) {
    < 1048576 => (1024, l10n.sysSizeKilobytes),
    < 1073741824 => (1048576, l10n.sysSizeMegabytes),
    _ => (1073741824, l10n.sysSizeGigabytes),
  };
  final number = NumberFormat.decimalPattern(_locale)
    ..minimumFractionDigits = 0
    ..maximumFractionDigits = decimals;
  return unit(number.format(amount / divisor));
}

/// 0 到 100 的整数百分比，例如电量和传输进度。
String percent(num value) =>
    NumberFormat.percentPattern(_locale).format(value / 100);

/// 年月日。
String formatDate(DateTime date) => _date(DateFormat.yMd).format(date);

/// 月日，用于同一年内的近期时间。
String formatMonthDay(DateTime date) => _date(DateFormat.Md).format(date);

/// 月日加 24 小时制时间。
String formatMonthDayTime(DateTime date) =>
    _date((locale) => DateFormat.Md(locale).add_Hm()).format(date);

/// 年月日加 24 小时制时间。
String formatDateTime(DateTime date) =>
    _date((locale) => DateFormat.yMd(locale).add_Hm()).format(date);

/// 视频时长，例如 0:42、12:05、1:02:33。
String mediaDuration(int milliseconds) {
  final duration = Duration(milliseconds: milliseconds);
  String two(int value) => value.toString().padLeft(2, '0');
  final seconds = two(duration.inSeconds.remainder(60));
  final minutes = duration.inMinutes.remainder(60);
  return duration.inHours > 0
      ? '${duration.inHours}:${two(minutes)}:$seconds'
      : '$minutes:$seconds';
}
