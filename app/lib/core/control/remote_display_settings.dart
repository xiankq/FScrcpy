import 'dart:math' as math;
import 'dart:ui' show Size;

import 'package:fscrcpy/core/settings/models/preferences.dart';
import 'package:fscrcpy/core/settings/app_locale.dart';

/// 在此解析设备偏好，原生执行层只接收具体像素。
class RemoteDisplaySettings {
  const RemoteDisplaySettings(this.values);
  final DevicePreferences values;

  String get mode => values.remoteAspectRatio?.wire ?? 'original';
  bool get usesWindowPixels =>
      values.fitWindowPixels == true && (mode == 'auto' || mode == 'original');

  String get label => switch (mode) {
    'auto' => l10n.sysControlRatioAuto,
    '9:16' => '9:16',
    '3:4' => '3:4',
    '1:1' => '1:1',
    '16:9' => '16:9',
    'custom' => values.remoteCustomRatio ?? '9:16',
    _ => l10n.sysControlRatioOriginal,
  };

  static double? parseRatio(String text) {
    final parts = text.trim().split(RegExp(r'[:：/]'));
    if (parts.length != 2) return null;
    final width = double.tryParse(parts[0].trim());
    final height = double.tryParse(parts[1].trim());
    if (width == null ||
        height == null ||
        !width.isFinite ||
        !height.isFinite ||
        width <= 0 ||
        height <= 0) {
      return null;
    }
    final ratio = width / height;
    return ratio >= .2 && ratio <= 5 ? ratio : null;
  }

  /// 只在独立显示中使用实际像素。短边过小时等比放大，避免 Android 布局不可用。
  static ({int width, int height})? windowPixels(Size pixels) {
    if (!pixels.isFinite || pixels.isEmpty) return null;
    final ratio = pixels.aspectRatio.clamp(320 / 4096, 4096 / 320);
    final longest = math
        .max(pixels.longestSide, 320 * math.max(ratio, 1 / ratio))
        .clamp(320, 4096);
    int even(double side) => (side / 2).round().clamp(160, 2048) * 2;
    return ratio >= 1
        ? (width: even(longest.toDouble()), height: even(longest / ratio))
        : (width: even(longest * ratio), height: even(longest.toDouble()));
  }

  /// 视口是导航与安全区扣除后的 Scaffold 内容区，输入法出现不重定义显示尺寸。
  ({int width, int height})? dimensions(Size viewport) {
    var ratio = switch (mode) {
      'original' => null,
      'auto' =>
        viewport.width > 0 && viewport.height > 0
            ? viewport.width / viewport.height
            : null,
      'custom' => parseRatio(values.remoteCustomRatio ?? '9:16'),
      _ => parseRatio(mode),
    };
    if (ratio == null || !ratio.isFinite || ratio <= 0) {
      return null;
    }
    if (mode == 'auto') {
      ratio = ratio.clamp(320 / 4096, 4096 / 320);
    } else if (ratio < .2 || ratio > 5) {
      return null;
    }
    final longSide = math
        .max(1920, (320 * math.max(ratio, 1 / ratio) / 2).ceil() * 2)
        .clamp(1920, 4096);
    int even(double value) => math.max(320, (value / 2).round() * 2);
    return ratio > 1
        ? (width: longSide, height: even(longSide / ratio))
        : (width: even(longSide * ratio), height: longSide);
  }
}
