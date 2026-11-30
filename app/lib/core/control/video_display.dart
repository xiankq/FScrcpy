import 'package:fscrcpy/core/control/models/video_display_size.dart';
import 'package:fscrcpy/core/control/remote_control.dart';

export 'package:fscrcpy/core/control/models/video_display_size.dart';

abstract interface class VideoDisplayControl {
  Future<void> resizeDisplay(ControlTarget target, VideoDisplaySize size);
}
