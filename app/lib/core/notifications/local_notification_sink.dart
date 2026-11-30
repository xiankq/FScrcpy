import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import 'system_notification_sink.dart';

import 'package:fscrcpy/core/settings/app_locale.dart';
import 'package:fscrcpy/core/settings/app_text.dart';

/// 仅适配系统机制；对象所有权、隐私与导航由协调器维护，回调不执行远程命令。
class LocalNotificationSink implements SystemNotificationSink {
  LocalNotificationSink({FlutterLocalNotificationsPlugin? plugin})
    : _plugin = plugin ?? FlutterLocalNotificationsPlugin();

  static const notificationChannel = 'remote_notifications';
  static const callChannel = 'incoming_calls';
  final FlutterLocalNotificationsPlugin _plugin;
  final _activations = StreamController<String>.broadcast(sync: true);
  Future<void>? _initializing;

  @override
  Stream<String> get activations => _activations.stream;

  @override
  Future<void> initialize() => _initializing ??= _initialize();

  Future<void> _initialize() async {
    const darwin = DarwinInitializationSettings(
      requestAlertPermission: false,
      requestSoundPermission: false,
      requestBadgePermission: false,
    );
    await _plugin.initialize(
      settings: InitializationSettings(
        android: AndroidInitializationSettings('ic_connection'),
        iOS: darwin,
        macOS: darwin,
        linux: LinuxInitializationSettings(
          defaultActionName: l10n.sysNotifyOpenApp,
        ),
        windows: WindowsInitializationSettings(
          appName: l10n.appName,
          appUserModelId: 'com.fscrcpy.app',
          guid: '9a9a2303-bc2d-4ec9-b408-ceb7b4d279fb',
        ),
      ),
      onDidReceiveNotificationResponse: (response) {
        if (response.notificationResponseType ==
            NotificationResponseType.selectedNotification) {
          _activate(response.payload);
        }
      },
    );
    final launch = await _plugin.getNotificationAppLaunchDetails();
    await _createChannels();
    // 新进程无法核验旧观察状态；只移除本模块的通知，保留连接服务 2101 等其他所有者。
    if (!kIsWeb &&
        const [
          TargetPlatform.android,
          TargetPlatform.iOS,
          TargetPlatform.macOS,
        ].contains(defaultTargetPlatform)) {
      for (final active in await _plugin.getActiveNotifications()) {
        final id = active.id;
        if (id != null && _ownedId(id)) await _plugin.cancel(id: id);
      }
    }
    if (launch?.didNotificationLaunchApp == true) {
      _activate(launch?.notificationResponse?.payload);
    }
  }

  /// Android 对已有渠道再次登记时只更新名称和说明，保留用户改过的重要性与开关。
  Future<void> _createChannels() async {
    final android = _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    if (android == null) return;
    await android.createNotificationChannel(
      AndroidNotificationChannel(
        notificationChannel,
        l10n.sysNotifyChannelNotifications,
        description: l10n.sysNotifyChannelNotificationsDescription,
        importance: Importance.defaultImportance,
        playSound: false,
        enableVibration: false,
      ),
    );
    await android.createNotificationChannel(
      AndroidNotificationChannel(
        callChannel,
        l10n.sysNotifyChannelCalls,
        description: l10n.sysNotifyChannelCallsDescription,
        importance: Importance.high,
        playSound: false,
        enableVibration: false,
      ),
    );
  }

  @override
  Future<void> updateLanguage() async {
    final initializing = _initializing;
    if (initializing == null) return;
    await initializing;
    await _createChannels();
  }

  void _activate(String? payload) {
    if (payload != null && payload.isNotEmpty && payload.length <= 4096) {
      _activations.add(payload);
    }
  }

  bool _ownedId(int id) =>
      id >= systemNotificationIdMin && id <= systemNotificationIdMax;

  @override
  Future<SystemNotificationStatus> status() async {
    if (kIsWeb) {
      return SystemNotificationStatus(
        reason: AppText(
          'sysNotifyUnavailable',
          (l10n) => l10n.sysNotifyUnavailable,
        ),
      );
    }
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        final android = _plugin
            .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin
            >();
        if (android == null) return const SystemNotificationStatus();
        final allowed = await android.areNotificationsEnabled();
        final channels = await android.getNotificationChannels();
        bool? enabled(String id) {
          final channel = channels?.where((item) => item.id == id).firstOrNull;
          return channel == null ? null : channel.importance != Importance.none;
        }
        return SystemNotificationStatus(
          supported: true,
          permissionGranted: allowed,
          notificationChannelEnabled: enabled(notificationChannel),
          callChannelEnabled: enabled(callChannel),
          canRequest: allowed != true,
          canOpenSettings: true,
          reason: allowed == true
              ? AppText(
                  'sysNotifyAllowedAndroid',
                  (l10n) => l10n.sysNotifyAllowedAndroid,
                )
              : AppText(
                  'sysNotifyNotAllowedAndroid',
                  (l10n) => l10n.sysNotifyNotAllowedAndroid,
                ),
        );
      case TargetPlatform.iOS:
        final ios = _plugin
            .resolvePlatformSpecificImplementation<
              IOSFlutterLocalNotificationsPlugin
            >();
        final permission = await ios?.checkPermissions();
        return _appleStatus(permission);
      case TargetPlatform.macOS:
        final mac = _plugin
            .resolvePlatformSpecificImplementation<
              MacOSFlutterLocalNotificationsPlugin
            >();
        final permission = await mac?.checkPermissions();
        return _appleStatus(permission);
      case TargetPlatform.windows:
        return SystemNotificationStatus(
          reason: AppText(
            'sysNotifyUnavailableWindows',
            (l10n) => l10n.sysNotifyUnavailableWindows,
          ),
        );
      case TargetPlatform.linux:
      case TargetPlatform.fuchsia:
        return SystemNotificationStatus(
          reason: AppText(
            'sysNotifyUnavailable',
            (l10n) => l10n.sysNotifyUnavailable,
          ),
        );
    }
  }

  SystemNotificationStatus _appleStatus(NotificationsEnabledOptions? value) =>
      SystemNotificationStatus(
        supported: true,
        permissionGranted: value?.isEnabled,
        canRequest: value?.isEnabled != true,
        canOpenSettings: true,
        reason: value?.isEnabled == true
            ? AppText('sysNotifyAllowed', (l10n) => l10n.sysNotifyAllowed)
            : AppText(
                'sysNotifyNotAllowed',
                (l10n) => l10n.sysNotifyNotAllowed,
              ),
      );

  @override
  Future<SystemNotificationStatus> requestPermission() async {
    if (kIsWeb) return status();
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        await _plugin
            .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin
            >()
            ?.requestNotificationsPermission();
      case TargetPlatform.iOS:
        await _plugin
            .resolvePlatformSpecificImplementation<
              IOSFlutterLocalNotificationsPlugin
            >()
            ?.requestPermissions(alert: true, sound: false, badge: false);
      case TargetPlatform.macOS:
        await _plugin
            .resolvePlatformSpecificImplementation<
              MacOSFlutterLocalNotificationsPlugin
            >()
            ?.requestPermissions(alert: true, sound: false, badge: false);
      case TargetPlatform.windows:
      case TargetPlatform.linux:
      case TargetPlatform.fuchsia:
        break;
    }
    return status();
  }

  @override
  Future<bool> openSettings() async {
    if (!(await status()).canOpenSettings) return false;
    return await _plugin.openAppNotificationSettings() ?? false;
  }

  @override
  Future<void> show(SystemNotice notice) async {
    if (!_ownedId(notice.id)) throw ArgumentError.value(notice.id, 'notice.id');
    final call = notice.kind == SystemNotificationKind.call;
    await _plugin.show(
      id: notice.id,
      title: notice.title,
      body: notice.body,
      payload: notice.payload,
      notificationDetails: NotificationDetails(
        android: AndroidNotificationDetails(
          call ? callChannel : notificationChannel,
          call
              ? l10n.sysNotifyChannelCalls
              : l10n.sysNotifyChannelNotifications,
          icon: 'ic_connection',
          importance: call ? Importance.high : Importance.defaultImportance,
          priority: call ? Priority.high : Priority.defaultPriority,
          playSound: false,
          enableVibration: false,
          onlyAlertOnce: true,
          visibility: NotificationVisibility.private,
          autoCancel: true,
          category: call ? AndroidNotificationCategory.call : null,
        ),
        iOS: const DarwinNotificationDetails(
          presentSound: false,
          presentBadge: false,
          threadIdentifier: 'interop-live',
        ),
        macOS: const DarwinNotificationDetails(
          presentSound: false,
          presentBadge: false,
          threadIdentifier: 'interop-live',
        ),
      ),
    );
  }

  @override
  Future<void> cancel(int id) async {
    if (!_ownedId(id)) throw ArgumentError.value(id, 'id');
    await _plugin.cancel(id: id);
  }
}
