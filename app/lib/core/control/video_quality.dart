import 'package:fscrcpy/core/control/models/video_quality.dart';

export 'package:fscrcpy/core/control/models/video_quality.dart';
export 'package:fscrcpy/core/settings/models/preferences.dart'
    show VideoCodec;

abstract interface class VideoQualityControl {
  Future<VideoQualityOptions> readVideoQualityOptions(String deviceId);
  Future<VideoQualityApplication> changeVideoQuality(
    String deviceId,
    VideoQualityPatch patch,
  );
}
