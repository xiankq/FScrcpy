import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';
import 'package:scrcpy_connect/core/platform/window_environment.dart';

/// Projects the live Flutter view into the platform-neutral window contract.
///
/// This is deliberately kept at the widget boundary: [MediaQueryData] is a
/// view concern, while [WindowEnvironment] remains usable by platform hosts
/// and pure layout code without importing Flutter view types.
WindowEnvironment windowEnvironmentFromMedia(MediaQueryData media) =>
    _windowEnvironment(media.size, media.padding, media.displayFeatures);

/// 与 [windowEnvironmentFromMedia] 相同，但只依赖尺寸、安全区和折叠特征三项：
/// 键盘弹出、文字缩放等其他媒体变化不会让调用方逐帧重建。
WindowEnvironment windowEnvironmentFromView(BuildContext context) =>
    _windowEnvironment(
      MediaQuery.sizeOf(context),
      MediaQuery.paddingOf(context),
      MediaQuery.displayFeaturesOf(context),
    );

WindowEnvironment _windowEnvironment(
  Size size,
  EdgeInsets padding,
  List<ui.DisplayFeature> features,
) {
  final displayFeatures = <WindowDisplayFeature>[];
  var posture = WindowPosture.normal;
  for (final feature in features) {
    final featurePosture = switch (feature.state) {
      ui.DisplayFeatureState.postureFlat => WindowPosture.flat,
      ui.DisplayFeatureState.postureHalfOpened => WindowPosture.book,
      _ => null,
    };
    if (featurePosture != null) posture = featurePosture;
    displayFeatures.add(
      WindowDisplayFeature(
        left: feature.bounds.left,
        top: feature.bounds.top,
        width: feature.bounds.width,
        height: feature.bounds.height,
        type: switch (feature.type) {
          ui.DisplayFeatureType.fold => WindowDisplayFeatureType.fold,
          ui.DisplayFeatureType.hinge => WindowDisplayFeatureType.hinge,
          ui.DisplayFeatureType.cutout => WindowDisplayFeatureType.cutout,
          _ => WindowDisplayFeatureType.fold,
        },
        state: featurePosture,
        // Flutter's DisplayFeature does not expose Android's separating flag.
        // Keep the crease reserved but continuous until a native host projects
        // an explicit separating=true fact.
        separating: false,
      ),
    );
  }
  return WindowEnvironment(
    width: size.width,
    height: size.height,
    insets: WindowInsets(
      left: padding.left,
      top: padding.top,
      right: padding.right,
      bottom: padding.bottom,
    ),
    displayFeatures: displayFeatures,
    posture: posture,
  );
}
