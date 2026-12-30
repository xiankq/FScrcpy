import 'dart:async';

import 'package:fscrcpy/core/platform/desktop_tray.dart';

import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:fscrcpy/core/errors/failure_message.dart';
import 'package:fscrcpy/core/control/models/video_session.dart';
import 'package:fscrcpy/core/control/remote_control.dart';
import 'package:fscrcpy/core/devices/device_apps.dart';
import 'package:fscrcpy/core/devices/models/device_snapshot.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:fscrcpy/core/control/app_open_claims_provider.dart';
import 'package:fscrcpy/core/media/media_capabilities_provider.dart';
import 'package:fscrcpy/core/devices/device_list_notifier.dart';
import 'package:fscrcpy/core/media/video_sessions.dart';
import 'package:fscrcpy/core/settings/models/preferences.dart';
import 'package:fscrcpy/core/settings/preferences_notifier.dart';
import 'package:fscrcpy/router/navigation.dart';
import 'package:fscrcpy/router/remote_windows.dart';
import 'package:fscrcpy/styles/locale.dart';
import 'package:fscrcpy/styles/generated/design_tokens.g.dart';
import 'package:fscrcpy/widgets/adaptive_window.dart';
import 'package:fscrcpy/widgets/dialogs.dart' show feedback, performAction;
import 'package:fscrcpy/widgets/glass/glass_menu.dart';

/// 托盘里每台设备最多显示三个最近打开的应用。
const recentAppLimit = 3;

/// 第一次打开一个应用时用的方式：大屏上开独立窗口，不占手机屏幕；手机上开手机屏幕。
AppOpenMode defaultAppOpenMode(BuildContext context) =>
    windowEnvironmentOf(context).isDesktopWindow ||
        MediaQuery.sizeOf(context).shortestSide >= 600
    ? AppOpenMode.window
    : AppOpenMode.phone;

/// 打开手机应用：直接用这个应用上次的方式。
///
/// 传入 [chooseAt]（右键或长按的控件）时在它旁边列出两种方式，选过之后就记住。
Future<void> openPhoneApp(
  BuildContext context,
  WidgetRef ref,
  DeviceSnapshot device,
  DeviceApp app, {
  BuildContext? chooseAt,
}) async {
  final deviceId = device.id;
  final package = app.packageName;
  final videos = ref.read(videoSessionsProvider);
  final claims = ref.read(appOpenClaimsProvider);
  bool ownsScope() =>
      !claims.closed && identical(ref.read(videoSessionsProvider), videos);
  final release = claims.claim(deviceId, package);
  if (release == null) return;
  try {
    Future<List<VideoSessionView>> sessions() =>
        videos.readVideoSessions(deviceId: deviceId);
    VideoSessionView? pending(List<VideoSessionView> list) => list
        .where(
          (view) =>
              view.session.packageName == package &&
              view.session.launchOutcome == VideoLaunchOutcome.unknown,
        )
        .firstOrNull;
    VideoSessionView? retained(List<VideoSessionView> list) => list
        .where(
          (view) =>
              view.session.packageName == package &&
              !view.session.recordOnly &&
              !{
                VideoSessionStatus.stopped,
                VideoSessionStatus.failed,
              }.contains(view.session.status),
        )
        .firstOrNull;
    Future<void> openRecord(VideoSessionView record) => openRemoteRoute(
      context,
      deviceId: deviceId,
      sessionId: record.sessionId,
      appName: app.name,
    );

    final list = await sessions();
    if (!context.mounted || !ownsScope()) return;
    final unknown = pending(list);
    if (unknown != null) {
      await openRecord(unknown);
      return;
    }
    final active = retained(list);
    final api =
        ref
            .read(deviceListProvider)
            .devices
            .where((item) => item.id == deviceId)
            .firstOrNull
            ?.apiLevel ??
        device.apiLevel;
    final windowAvailable = active != null || api == null || api >= 29;
    final preferences = ref.read(preferencesProvider.notifier);
    final AppOpenMode? mode;
    if (chooseAt != null) {
      final pinned = _pinned(ref, deviceId, app);
      mode = await _chooseMode(
        context,
        app.name,
        source: chooseAt,
        hasIndependentWindow: active != null,
        windowAvailable: windowAvailable,
        pinned: pinned,
        onPinned: () => _pin(context, ref, deviceId, app, !pinned),
      );
      if (mode != null && context.mounted && ownsScope()) {
        unawaited(
          performAction<void>(
            context,
            () => preferences.rememberAppOpenMode(deviceId, package, mode!),
            failure: context.l10n.settingsSaveFailed,
          ),
        );
      }
    } else {
      final remembered =
          preferences.appOpenMode(deviceId, package) ??
          defaultAppOpenMode(context);
      // 已经开着独立窗口时回到那个窗口；手机不支持独立窗口时只能开手机屏幕。
      mode = active != null
          ? AppOpenMode.window
          : windowAvailable
          ? remembered
          : AppOpenMode.phone;
    }
    if (mode == null || !context.mounted || !ownsScope()) return;
    unawaited(
      performAction<void>(
        context,
        () => _remember(ref, deviceId, app),
        failure: context.l10n.settingsSaveFailed,
      ),
    );
    final latest = await sessions();
    if (!context.mounted || !ownsScope()) return;
    final unverified = pending(latest);
    if (unverified != null) {
      await openRecord(unverified);
      return;
    }
    final current = retained(latest);
    if (current != null && mode == AppOpenMode.window) {
      await openRecord(current);
      return;
    }
    if (current != null && mode == AppOpenMode.phone) {
      final windows = RemoteWindows.maybeOf(context);
      final pane = windows?.windowFor((
        destination: null,
        deviceId: deviceId,
        packageName: package,
      ));
      if (pane?.close case final close?) {
        if (!await close(movingToPhone: true)) return;
      } else {
        await videos.stopVideo(ControlTarget(sessionId: current.sessionId));
        if (pane != null && windows?.mounted == true) windows!.remove(pane);
      }
      if (!context.mounted || !ownsScope()) return;
    }
    await openRemoteRoute(
      context,
      deviceId: deviceId,
      packageName: package,
      appName: app.name,
      onPhoneScreen: mode == AppOpenMode.phone,
    );
  } catch (error) {
    if (context.mounted && ownsScope()) {
      feedback(
        context,
        failureMessage(error, fallback: context.l10n.pagesAppOpenUnconfirmed),
      );
    }
  } finally {
    release();
  }
}

bool _same(FavoriteDeviceApp saved, DeviceApp app) =>
    saved.packageName == app.packageName && saved.userId == app.userId;

FavoriteDeviceApp _entry(DeviceApp app) =>
    (packageName: app.packageName, name: app.name, userId: app.userId);

DevicePreferences? _settings(WidgetRef ref, String deviceId) =>
    ref.read(preferencesProvider).values.deviceSettings[deviceId];

bool _pinned(WidgetRef ref, String deviceId, DeviceApp app) =>
    _settings(ref, deviceId)?.favoriteApps?.any((item) => _same(item, app)) ??
    false;

Future<void> _pin(
  BuildContext context,
  WidgetRef ref,
  String deviceId,
  DeviceApp app,
  bool pin,
) => performAction(
  context,
  () => ref
      .read(preferencesProvider.notifier)
      .updateDevice(
        deviceId,
        DevicePreferences(
          favoriteApps: [
            for (final item
                in _settings(ref, deviceId)?.favoriteApps ??
                    const <FavoriteDeviceApp>[])
              if (!_same(item, app)) item,
            if (pin) _entry(app),
          ],
        ),
      ),
);

/// 记住最近打开的应用，最新的排在前面。
Future<void> _remember(WidgetRef ref, String deviceId, DeviceApp app) {
  if (!DesktopTray.supported) return Future.value();
  final recent = _settings(ref, deviceId)?.recentApps ?? const [];
  if (recent.firstOrNull case final latest? when _same(latest, app)) {
    return Future.value();
  }
  return ref
      .read(preferencesProvider.notifier)
      .updateDevice(
        deviceId,
        DevicePreferences(
          recentApps: [
            _entry(app),
            ...recent
                .where((item) => !_same(item, app))
                .take(recentAppLimit - 1),
          ],
        ),
      );
}

Future<AppOpenMode?> _chooseMode(
  BuildContext context,
  String appName, {
  required BuildContext source,
  required bool hasIndependentWindow,
  required bool windowAvailable,
  required bool pinned,
  required VoidCallback onPinned,
}) async {
  if (!source.mounted) return null;
  final anchor = source.findRenderObject()! as RenderBox;
  AppOpenMode? choice;
  await showGlassActionMenu(
    context: context,
    targetRect: anchor.localToGlobal(Offset.zero) & anchor.size,
    title: appName,
    actions: (context) => [
      GlassMenuAction(
        label: hasIndependentWindow
            ? context.l10n.pagesAppMoveToPhone
            : context.l10n.pagesAppOpenOnPhone,
        icon: const Icon(AppIcons.navigationDevices),
        onPressed: () => choice = AppOpenMode.phone,
      ),
      GlassMenuAction(
        label: hasIndependentWindow
            ? context.l10n.pagesAppSwitchToWindow
            : context.l10n.pagesAppOpenWindow,
        icon: const Icon(LucideIcons.panelsTopLeft),
        onPressed: windowAvailable ? () => choice = AppOpenMode.window : null,
      ),
      GlassMenuAction(
        label: pinned ? context.l10n.pagesAppUnpin : context.l10n.pagesAppPin,
        icon: Icon(pinned ? LucideIcons.pinOff : LucideIcons.pin),
        onPressed: onPinned,
      ),
    ],
  );
  return choice;
}
