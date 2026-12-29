import 'package:flutter/foundation.dart'
    show TargetPlatform, defaultTargetPlatform;
import 'package:freezed_annotation/freezed_annotation.dart';

part 'preferences.freezed.dart';

enum Appearance { light, dark, system }

/// 界面语言。`system` 跟随系统：中文系统用简体中文，其他语言用英文。
/// 界面语言。`system` 按系统首选语言挑选；其余各项固定使用对应语言。
enum AppLanguage { system, zh, zhHant, en, ja, ko, es, fr, de, pt, ru, vi, th }

enum GlassEffects { automatic, premium, standard, off }

enum FileViewMode { grid, list }

enum FileSortKey { name, size, modified, type }

enum AppOpenMode { phone, window }

enum VideoCodec { h264, h265, av1, vp8, vp9 }

enum ScreenAspectRatio {
  original('original'),
  automatic('auto'),
  portrait('9:16'),
  photo('3:4'),
  square('1:1'),
  landscape('16:9'),
  custom('custom');

  const ScreenAspectRatio(this.wire);
  final String wire;
}

/// 未提供的字段继续继承全局画质。可空值的记录区分“继承”与“明确自动”。
@freezed
class VideoQualityPreferences with _$VideoQualityPreferences {
  const VideoQualityPreferences({
    this.qualityPreset,
    this.maxSize,
    this.maxFps,
    this.videoBitRate,
    this.videoCodec,
    this.videoEncoder,
    this.softwareVideoDecoding,
  });

  /// 手机和平板屏幕小，720P 已足够清楚且省流量与电量。
  static const mobileDefaults = VideoQualityPreferences(
    qualityPreset: (name: 'balanced'),
    maxSize: 720,
    maxFps: 60,
    videoBitRate: 4000000,
    videoCodec: VideoCodec.h264,
    videoEncoder: (name: null),
  );

  /// 桌面窗口大、多为高分屏，720P 放大后发糊，默认 1080P 并给足码率。
  static const desktopDefaults = VideoQualityPreferences(
    qualityPreset: (name: 'clear'),
    maxSize: 1080,
    maxFps: 60,
    videoBitRate: 8000000,
    videoCodec: VideoCodec.h264,
    videoEncoder: (name: null),
  );

  static VideoQualityPreferences get defaults =>
      switch (defaultTargetPlatform) {
        TargetPlatform.macOS ||
        TargetPlatform.windows ||
        TargetPlatform.linux => desktopDefaults,
        _ => mobileDefaults,
      };

  final ({String? name})? qualityPreset;
  final int? maxSize;
  final int? maxFps;
  final int? videoBitRate;
  final VideoCodec? videoCodec;
  final ({String? name})? videoEncoder;
  final bool? softwareVideoDecoding;

  VideoQualityPreferences merge(VideoQualityPreferences patch) => copyWith(
    qualityPreset: patch.qualityPreset ?? qualityPreset,
    maxSize: patch.maxSize ?? maxSize,
    maxFps: patch.maxFps ?? maxFps,
    videoBitRate: patch.videoBitRate ?? videoBitRate,
    videoCodec: patch.videoCodec ?? videoCodec,
    videoEncoder: patch.videoEncoder ?? videoEncoder,
    softwareVideoDecoding: patch.softwareVideoDecoding ?? softwareVideoDecoding,
  );
}

typedef FavoriteDeviceApp = ({String packageName, String name, int? userId});

@freezed
class DevicePreferences with _$DevicePreferences {
  const DevicePreferences({
    this.clipboardSync,
    this.showNavigationBar,
    this.wakeOnConnect,
    this.lockOnClose,
    this.stayAwake,
    this.audioOnOpen,
    this.fitWindowPixels,
    this.windowIme,
    this.mouseShortcuts,
    this.windowExtent,
    this.remoteAspectRatio,
    this.remoteCustomRatio,
    this.favoriteApps,
    this.recentApps,
  });

  final bool? clipboardSync;
  final bool? showNavigationBar;
  final bool? wakeOnConnect;
  final bool? lockOnClose;
  final bool? stayAwake;

  /// 打开画面时自动播放手机声音；跟随用户在画面工具里的最近一次选择。
  final bool? audioOnOpen;

  /// 鼠标右键返回、中键回主屏幕；关闭后原样发给手机。
  final bool? mouseShortcuts;
  final bool? windowIme;
  final bool? fitWindowPixels;

  /// 桌面远控窗口上次使用的长边（逻辑像素，不含导航栏）。
  final int? windowExtent;
  final ScreenAspectRatio? remoteAspectRatio;
  final String? remoteCustomRatio;
  final List<FavoriteDeviceApp>? favoriteApps;

  /// 最近从主控打开过的应用，最新的在前。
  final List<FavoriteDeviceApp>? recentApps;

  DevicePreferences merge(DevicePreferences patch) => copyWith(
    clipboardSync: patch.clipboardSync ?? clipboardSync,
    showNavigationBar: patch.showNavigationBar ?? showNavigationBar,
    wakeOnConnect: patch.wakeOnConnect ?? wakeOnConnect,
    lockOnClose: patch.lockOnClose ?? lockOnClose,
    stayAwake: patch.stayAwake ?? stayAwake,
    audioOnOpen: patch.audioOnOpen ?? audioOnOpen,
    fitWindowPixels: patch.fitWindowPixels ?? fitWindowPixels,
    windowIme: patch.windowIme ?? windowIme,
    mouseShortcuts: patch.mouseShortcuts ?? mouseShortcuts,
    windowExtent: patch.windowExtent ?? windowExtent,
    remoteAspectRatio: patch.remoteAspectRatio ?? remoteAspectRatio,
    remoteCustomRatio: patch.remoteCustomRatio ?? remoteCustomRatio,
    favoriteApps: patch.favoriteApps ?? favoriteApps,
    recentApps: patch.recentApps ?? recentApps,
  );
}

@freezed
class Preferences with _$Preferences {
  Preferences({
    this.appearance = Appearance.system,
    this.language = AppLanguage.system,
    this.glassEffects = GlassEffects.automatic,
    this.backgroundKeepAlive = true,
    this.notificationAlerts = false,
    this.callAlerts = false,
    this.hideAlertContent = false,
    this.alertsOffered = false,
    this.backGestureExplained = false,
    this.previewUpdates = false,
    this.adbBurstMode = true,
    this.fileViewMode = FileViewMode.grid,
    this.fileSortKey = FileSortKey.name,
    this.fileSortAscending = true,
    this.saveDirectory,
    VideoQualityPreferences? quality,
    Map<String, DevicePreferences> deviceSettings = const {},
    Map<String, Map<String, AppOpenMode>> appOpenModes = const {},
    Map<String, VideoQualityPreferences> deviceQuality = const {},
  }) : quality = quality ?? VideoQualityPreferences.defaults,
       deviceSettings = Map.unmodifiable(deviceSettings),
       appOpenModes = Map.unmodifiable({
         for (final entry in appOpenModes.entries)
           entry.key: Map<String, AppOpenMode>.unmodifiable(entry.value),
       }),
       deviceQuality = Map.unmodifiable(deviceQuality);

  final Appearance appearance;
  final AppLanguage language;
  final GlassEffects glassEffects;
  final bool backgroundKeepAlive;
  final bool notificationAlerts;
  final bool callAlerts;

  /// 系统提醒只写应用名，不写通知标题和正文。
  final bool hideAlertContent;

  /// 已在首次连接成功后问过是否开启提醒。
  final bool alertsOffered;

  /// 已说明过返回手势会发给手机，要退出画面得用侧边把手。
  final bool backGestureExplained;

  /// 检查更新时是否包括公开预览版。
  final bool previewUpdates;
  final bool adbBurstMode;
  final FileViewMode fileViewMode;
  final FileSortKey fileSortKey;
  final bool fileSortAscending;

  /// 桌面取回文件上次选择的文件夹；为空时使用系统「下载」。
  final String? saveDirectory;
  final VideoQualityPreferences quality;
  final Map<String, DevicePreferences> deviceSettings;
  final Map<String, Map<String, AppOpenMode>> appOpenModes;
  final Map<String, VideoQualityPreferences> deviceQuality;

  Preferences apply(PreferenceChanges patch) => copyWith(
    appearance: patch.appearance ?? appearance,
    language: patch.language ?? language,
    glassEffects: patch.glassEffects ?? glassEffects,
    backgroundKeepAlive: patch.backgroundKeepAlive ?? backgroundKeepAlive,
    notificationAlerts: patch.notificationAlerts ?? notificationAlerts,
    callAlerts: patch.callAlerts ?? callAlerts,
    hideAlertContent: patch.hideAlertContent ?? hideAlertContent,
    alertsOffered: patch.alertsOffered ?? alertsOffered,
    backGestureExplained: patch.backGestureExplained ?? backGestureExplained,
    previewUpdates: patch.previewUpdates ?? previewUpdates,
    adbBurstMode: patch.adbBurstMode ?? adbBurstMode,
    fileViewMode: patch.fileViewMode ?? fileViewMode,
    fileSortKey: patch.fileSortKey ?? fileSortKey,
    fileSortAscending: patch.fileSortAscending ?? fileSortAscending,
    saveDirectory: patch.saveDirectory ?? saveDirectory,
    quality: quality.merge(patch.quality),
    deviceSettings: patch.deviceSettings ?? deviceSettings,
    appOpenModes: patch.appOpenModes ?? appOpenModes,
    deviceQuality: patch.deviceQuality ?? deviceQuality,
  );
}

/// 集合字段替换该集合；单设备合并由偏好状态所有者使用最新值构造。
@freezed
class PreferenceChanges with _$PreferenceChanges {
  PreferenceChanges({
    this.appearance,
    this.language,
    this.glassEffects,
    this.backgroundKeepAlive,
    this.notificationAlerts,
    this.callAlerts,
    this.hideAlertContent,
    this.alertsOffered,
    this.backGestureExplained,
    this.previewUpdates,
    this.adbBurstMode,
    this.fileViewMode,
    this.fileSortKey,
    this.fileSortAscending,
    this.saveDirectory,
    this.quality = const VideoQualityPreferences(),
    Map<String, DevicePreferences>? deviceSettings,
    Map<String, Map<String, AppOpenMode>>? appOpenModes,
    Map<String, VideoQualityPreferences>? deviceQuality,
  }) : deviceSettings = deviceSettings == null
           ? null
           : Map.unmodifiable(deviceSettings),
       appOpenModes = appOpenModes == null
           ? null
           : Map.unmodifiable({
               for (final entry in appOpenModes.entries)
                 entry.key: Map<String, AppOpenMode>.unmodifiable(entry.value),
             }),
       deviceQuality = deviceQuality == null
           ? null
           : Map.unmodifiable(deviceQuality);

  final Appearance? appearance;
  final AppLanguage? language;
  final GlassEffects? glassEffects;
  final bool? backgroundKeepAlive;
  final bool? notificationAlerts;
  final bool? callAlerts;
  final bool? hideAlertContent;
  final bool? alertsOffered;
  final bool? backGestureExplained;
  final bool? previewUpdates;
  final bool? adbBurstMode;
  final FileViewMode? fileViewMode;
  final FileSortKey? fileSortKey;
  final bool? fileSortAscending;
  final String? saveDirectory;
  final VideoQualityPreferences quality;
  final Map<String, DevicePreferences>? deviceSettings;
  final Map<String, Map<String, AppOpenMode>>? appOpenModes;
  final Map<String, VideoQualityPreferences>? deviceQuality;
}
