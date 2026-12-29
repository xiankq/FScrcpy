import 'package:fscrcpy/core/devices/models/remote_display.dart';

import 'dart:async';

import 'package:fscrcpy/styles/generated/design_tokens.g.dart';
import 'package:flutter/widgets.dart';

import 'package:fscrcpy/router/models/remote_control_intent.dart';

import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:fscrcpy/core/devices/device_capabilities_provider.dart';
import 'package:fscrcpy/core/errors/request_failure.dart';
import 'package:fscrcpy/core/settings/models/preferences.dart';
import 'package:fscrcpy/core/settings/preferences_notifier.dart';
import 'package:fscrcpy/router/app_router.dart';
import 'package:fscrcpy/router/mobile_remote_capabilities.dart';
import 'package:fscrcpy/router/models/remote_launch_intent.dart';
import 'package:fscrcpy/router/remote_windows.dart';
import 'package:fscrcpy/router/route_resource_resolver_provider.dart';

/// 明确打开意图仅保存在内存中，恢复 URL 不能创建新流；已有会话按身份重新查找。
Future<void> openRemoteRoute(
  BuildContext context, {
  required String deviceId,
  String? sessionId,
  DisplayDestination? destination,
  String? packageName,
  String? appName,
  bool onPhoneScreen = false,
  bool moveForegroundApp = false,
  bool requestKeyboard = false,
  RemoteControlIntent? action,
}) async {
  if (deviceId.isEmpty || sessionId == '' || packageName == '') {
    await RouteErrorRoute(
      reason: sessionId == '' ? 'missing-session' : 'missing-record',
    ).push<void>(context);
    return;
  }
  if (MobileRemoteScope.maybeOf(context) case final client?) {
    if (destination != null) throw StateError('显示器从工作台打开。');
    await client.open((
      deviceId: deviceId,
      sessionId: sessionId,
      packageName: packageName,
      appName: appName,
      onPhoneScreen: onPhoneScreen,
      moveForegroundApp: moveForegroundApp,
      keyboard: requestKeyboard,
      action: action,
    ));
    return;
  }
  final host = RemoteWindows.maybeOf(context);
  var independentPackage = onPhoneScreen ? null : packageName;
  final initialAction = packageName != null && onPhoneScreen
      ? RemoteControlIntent.launchApp(packageName)
      : action;
  final GoRouteData route;
  final Object? extra;
  if (sessionId != null) {
    if (host != null) {
      final resources = ProviderScope.containerOf(
        context,
        listen: false,
      ).read(routeResourceResolverProvider);
      try {
        final existing = await resources.session(deviceId, sessionId);
        independentPackage = existing.session.packageName;
        destination = existing.session.destination;
        if (destination != null) appName = existing.session.name;
      } on Exception {
        if (context.mounted) {
          await const RouteErrorRoute(reason: 'missing-session')
              .push<void>(context);
        }
        return;
      }
      if (!context.mounted || !host.mounted) return;
    }
    final sessionAction = host == null ? initialAction : null;
    extra = sessionAction;
    route = RemoteSessionRoute(
      deviceId: deviceId,
      sessionId: sessionId,
      keyboard: requestKeyboard,
      $extra: sessionAction,
    );
  } else if (independentPackage != null) {
    extra = RemoteLaunchIntent(moveForegroundApp: moveForegroundApp);
    route = RemoteAppRoute(
      deviceId: deviceId,
      packageName: independentPackage,
      keyboard: requestKeyboard,
      $extra: extra,
    );
  } else {
    extra = RemoteLaunchIntent(
      destination: destination,
      action: host == null ? initialAction : null,
    );
    route = RemoteRoute(
      deviceId: deviceId,
      keyboard: requestKeyboard,
      $extra: extra,
    );
  }
  if (host != null) {
    final target = (
      destination: destination,
      deviceId: deviceId,
      packageName: independentPackage,
    );
    Size? screenSize;
    var navigationHeight = 0.0;
    final providers = ProviderScope.containerOf(context, listen: false);
    // 手机屏幕和独立应用的窗口都按手机屏幕比例打开。
    if (host.willCreateDesktopWindow(target) ||
        host.willCreateMobileWindow(target)) {
      if (destination != null) {
        final preview = destination.preview;
        screenSize = preview == null
            ? const Size(1600, 900)
            : Size(preview.width!.toDouble(), preview.height!.toDouble());
      } else {
        final inspection = providers.read(deviceInspectionProvider);
        try {
          final size = (await inspection.readScreenSize(deviceId)).value;
          if (size != null) {
            screenSize = Size(size.width.toDouble(), size.height.toDouble());
          }
        } on RequestFailure {
          // The embedded control page can show and recover the connection error.
        }
      }
      if (!context.mounted || !host.mounted) return;
      if (destination == null &&
          providers
                  .read(preferencesProvider)
                  .values
                  .deviceSettings[deviceId]
                  ?.showNavigationBar !=
              false) {
        navigationHeight = DesignTokens.componentRemoteNavigationHeight;
      }
    }
    await host.open(
      target,
      (observer) => createAppRouter(
        initialLocation: route.location,
        initialExtra: extra,
        observer: observer,
      ),
      workbenchLocation: WorkspaceRoute(deviceId: deviceId).location,
      appName: appName,
      action: initialAction,
      keyboard: requestKeyboard,
      screenSize: screenSize,
      navigationHeight: navigationHeight,
      windowExtent: providers
          .read(preferencesProvider)
          .values
          .deviceSettings[deviceId]
          ?.windowExtent,
      onWindowExtent: (extent) => unawaited(
        providers
            .read(preferencesProvider.notifier)
            .updateDevice(deviceId, DevicePreferences(windowExtent: extent)),
      ),
      mobileLocation: sessionId == null ? route.location : null,
      mobileExtra: RemoteLaunchIntent(
        destination: destination,
        action: initialAction,
        moveForegroundApp: moveForegroundApp,
      ),
      openMobileTarget: (workbench, request) => openRemoteRoute(
        workbench,
        deviceId: request.deviceId,
        sessionId: request.sessionId,
        packageName: request.packageName,
        appName: request.appName,
        onPhoneScreen: request.onPhoneScreen,
        moveForegroundApp: request.moveForegroundApp,
        requestKeyboard: request.keyboard,
        action: request.action,
      ),
    );
  } else {
    await route.push<void>(context);
  }
}

void closePage<T>(BuildContext context, [T? result]) {
  final router = GoRouter.of(context);
  if (router.canPop()) {
    router.pop<T>(result);
  } else {
    const DevicesRoute().go(context);
  }
}

void goDevices(BuildContext context) => const DevicesRoute().go(context);
