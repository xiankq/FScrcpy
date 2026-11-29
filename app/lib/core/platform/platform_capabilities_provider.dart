import 'dart:io';

import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import 'background_control.dart';
import 'models/app_info.dart';
import 'platform_channels.dart';
import 'system_settings.dart';

final backgroundControlProvider = Provider<BackgroundControl>(
  (ref) => throw StateError('此能力须由启动装配提供。'),
);
final appInfoReaderProvider = Provider<Future<AppInfo> Function()>(
  (ref) => throw StateError('此能力须由启动装配提供。'),
);

/// 直接打开主控系统设置页；测试里覆盖它来替换平台通道。
final systemSettingsProvider = Provider<SystemSettings>(
  (ref) => SystemSettings(
    request: const PlatformChannels().request,
    launch: launchUrl,
    operatingSystem: Platform.operatingSystem,
  ),
);
