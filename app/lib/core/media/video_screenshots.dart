import 'package:fscrcpy/core/media/models/video_screenshot.dart';

export 'package:fscrcpy/core/media/models/video_screenshot.dart';

abstract interface class VideoScreenshots {
  Future<VideoScreenshot> captureScreenshot(String sessionId);
}
