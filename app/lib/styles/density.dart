import 'package:flutter/foundation.dart';

/// 桌面用鼠标或触控板操作：字号、行高和按钮按指针收紧，操作放在页头而不是手指够得到的底边。
bool get pointerDensity => switch (defaultTargetPlatform) {
  TargetPlatform.macOS ||
  TargetPlatform.windows ||
  TargetPlatform.linux => true,
  _ => false,
};
