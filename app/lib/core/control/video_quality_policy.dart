import 'package:fscrcpy/core/control/video_quality.dart';
import 'package:fscrcpy/core/errors/request_failure.dart';
import 'package:fscrcpy/core/settings/models/preferences.dart';
import 'package:fscrcpy/core/settings/app_locale.dart';

/// 原生执行器收到具体媒体参数前先解析产品选项；原生探测与会话准入仍保留独立核验。
/// `maxSize` 与 `maxFps` 为 0 表示「原画」：不限制长边或帧率，按 scrcpy 的约定原样传给服务端。
class VideoQualityPolicy {
  static void validateSettings(PreferenceChanges changes) {
    void validate(VideoQualityPreferences values) {
      if (values.qualityPreset case final preset?) {
        if (!VideoQualityPreset.values.any(
          (value) => value.name == preset.name,
        )) {
          throw RequestFailure(
            'invalid_argument',
            l10n.sysControlInvalidQualityPreset,
          );
        }
      }
    }

    validate(changes.quality);
    for (final quality
        in changes.deviceQuality?.values ?? const <VideoQualityPreferences>[]) {
      validate(quality);
    }
  }

  static VideoQuality resolveQuality(
    Preferences settings,
    String? deviceId, [
    VideoQualityPatch patch = const VideoQualityPatch(),
  ]) {
    final inherited = VideoQualityPreferences.defaults
        .merge(settings.quality)
        .merge(
          settings.deviceQuality[deviceId] ?? const VideoQualityPreferences(),
        );
    final selected = switch (patch.preset) {
      .smooth => presets[VideoQualityPreset.smooth],
      .balanced => presets[VideoQualityPreset.balanced],
      .clear => presets[VideoQualityPreset.clear],
      null => null,
    };
    final quality = VideoQuality(
      preset:
          patch.preset ??
          VideoQualityPreset.values
              .where((item) => item.name == inherited.qualityPreset?.name)
              .firstOrNull,
      maxSize: patch.maxSize ?? selected?.maxSize ?? inherited.maxSize!,
      maxFps: patch.maxFps ?? selected?.maxFps ?? inherited.maxFps!,
      bitRate:
          patch.bitRate ?? selected?.videoBitRate ?? inherited.videoBitRate!,
      codec: patch.codec ?? inherited.videoCodec!,
      encoder: patch.encoder != null
          ? patch.encoder!.name
          : patch.codec == null || patch.codec == inherited.videoCodec
          ? inherited.videoEncoder?.name
          : null,
      softwareDecoding:
          patch.softwareDecoding ?? inherited.softwareVideoDecoding ?? false,
    );
    if ((quality.maxSize != 0 && quality.maxSize < 320) ||
        quality.maxSize > 4096 ||
        quality.maxFps < 0 ||
        quality.maxFps > 120 ||
        quality.bitRate < 500000 ||
        quality.bitRate > 50000000) {
      throw RequestFailure(
        'invalid_argument',
        l10n.sysControlQualityOutOfRange,
      );
    }
    final encoder = quality.encoder;
    if (encoder != null &&
        (encoder.isEmpty ||
            encoder.length > 256 ||
            !RegExp(r'^[A-Za-z0-9_.-]+$').hasMatch(encoder))) {
      throw RequestFailure(
        'invalid_argument',
        l10n.sysControlInvalidEncoderName,
      );
    }
    return quality;
  }

  static const presets = {
    VideoQualityPreset.smooth: (
      maxSize: 720,
      maxFps: 30,
      videoBitRate: 2000000,
    ),
    VideoQualityPreset.balanced: (
      maxSize: 1280,
      maxFps: 60,
      videoBitRate: 4000000,
    ),
    VideoQualityPreset.clear: (
      maxSize: 1920,
      maxFps: 60,
      videoBitRate: 12000000,
    ),
  };
}
