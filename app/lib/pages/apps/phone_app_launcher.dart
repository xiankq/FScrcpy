import 'package:liquid_glass_widgets/liquid_glass_widgets.dart' as liquid;
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:scrcpy_connect/core/errors/failure_message.dart';
import 'package:scrcpy_connect/core/control/models/video_session.dart';
import 'package:scrcpy_connect/core/control/remote_control.dart';
import 'package:scrcpy_connect/core/devices/device_apps.dart';
import 'package:scrcpy_connect/core/devices/models/device_snapshot.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:scrcpy_connect/core/control/app_open_claims_provider.dart';
import 'package:scrcpy_connect/core/media/media_capabilities_provider.dart';
import 'package:scrcpy_connect/core/devices/device_list_notifier.dart';
import 'package:scrcpy_connect/core/media/video_sessions.dart';
import 'package:scrcpy_connect/core/settings/models/preferences.dart';
import 'package:scrcpy_connect/router/navigation.dart';
import 'package:scrcpy_connect/router/remote_windows.dart';
import 'package:scrcpy_connect/styles/locale.dart';
import 'package:scrcpy_connect/styles/generated/design_tokens.g.dart';
import 'package:scrcpy_connect/styles/theme.dart';
import 'package:scrcpy_connect/widgets/adaptive_window.dart';
import 'package:scrcpy_connect/widgets/buttons.dart';
import 'package:scrcpy_connect/widgets/device_labels.dart';
import 'package:scrcpy_connect/widgets/dialogs.dart' show feedback;
import 'package:scrcpy_connect/widgets/glass/glass_material.dart';
import 'package:scrcpy_connect/widgets/overlays.dart';

Future<void> openPhoneApp(
  BuildContext context,
  WidgetRef ref,
  DeviceSnapshot device,
  DeviceApp app, {
  BuildContext? source,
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
    final mode = await _chooseMode(
      context,
      app.name,
      deviceName(device),
      source: source,
      hasIndependentWindow: active != null,
      windowAvailable: active != null || api == null || api >= 29,
    );
    if (mode == null || !context.mounted || !ownsScope()) return;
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

Future<AppOpenMode?> _chooseMode(
  BuildContext context,
  String appName,
  String device, {
  required bool hasIndependentWindow,
  required bool windowAvailable,
  BuildContext? source,
}) {
  final colors = AppColors.of(context);
  final type = AppTypography.of(context);
  final phone = hasIndependentWindow
      ? context.l10n.pagesAppMoveToPhone
      : context.l10n.pagesAppOpenOnPhone;
  final window = hasIndependentWindow
      ? context.l10n.pagesAppSwitchToWindow
      : context.l10n.pagesAppOpenWindow;
  final anchor = source?.mounted == true ? source!.findRenderObject() : null;
  if (hasIndependentWindow && anchor is RenderBox && anchor.hasSize) {
    final navigator = Navigator.of(context, rootNavigator: true);
    return liquid.showGlassContextMenu<AppOpenMode>(
      context: context,
      targetRect: anchor.localToGlobal(Offset.zero) & anchor.size,
      menuWidth: DesignTokens.componentMenuWidth,
      borderRadius: DesignTokens.componentMenuRounded,
      rowBorderRadius: DesignTokens.componentMenuItemRounded,
      quality: GlassMaterial.quality(context),
      barrierColor: colors.scrim,
      actions: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
            DesignTokens.componentMenuItemPadding,
            DesignTokens.spacingXxs,
            DesignTokens.componentMenuItemPadding,
            DesignTokens.spacingXs,
          ),
          child: Text(
            appName,
            style: type.footnote.copyWith(color: colors.textSecondary),
          ),
        ),
        for (final (mode, label, icon) in [
          (AppOpenMode.phone, phone, AppIcons.navigationDevices),
          (AppOpenMode.window, window, LucideIcons.panelsTopLeft),
        ])
          liquid.GlassMenuItem(
            title: label,
            height: DesignTokens.componentMenuItemHeight,
            titleStyle: type.subheadline,
            icon: Icon(icon),
            iconColor: colors.text,
            iconSize: DesignTokens.componentMenuItemSize,
            onTap: () => navigator.pop(mode),
          ),
      ],
    );
  }

  // 抽屉的关闭由标题栏 ✕ 承担；居中弹窗保留文字「取消」。
  Widget actions(BuildContext context, {bool cancel = true}) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: DesignTokens.spacingSm,
    children: [
      AppButton(
        role: AppButtonRole.primary,
        expand: true,
        onPressed: () => Navigator.pop(context, AppOpenMode.phone),
        icon: AppIcons.navigationDevices,
        label: phone,
      ),
      AppButton(
        expand: true,
        onPressed: windowAvailable
            ? () => Navigator.pop(context, AppOpenMode.window)
            : null,
        icon: LucideIcons.panelsTopLeft,
        label: window,
      ),
      if (!windowAvailable)
        Text(
          context.l10n.pagesAppWindowUnsupported,
          style: type.footnote.copyWith(color: colors.textSecondary),
        ),
      if (cancel)
        AppButton(
          role: AppButtonRole.text,
          expand: true,
          onPressed: () => Navigator.pop(context),
          label: context.l10n.pagesCancel,
        ),
    ],
  );
  final environment = windowEnvironmentOf(context);
  final width =
      environment.width - environment.insets.left - environment.insets.right;
  final centered =
      environment.isDesktopWindow ||
      WindowEnvironment.sizeClassFor(width) != WindowSizeClass.compact;
  return centered
      ? showAppDialog<AppOpenMode>(
          context: context,
          builder: (context) => AppAlertDialog(
            glass: true,
            title: Text(appName),
            content: Text(device),
            actions: [actions(context)],
          ),
        )
      : showAppModalSheet<AppOpenMode>(
          context: context,
          builder: (context) => SafeArea(
            top: false,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SheetHeader(title: appName),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(
                      DesignTokens.componentSheetPadding,
                      0,
                      DesignTokens.componentSheetPadding,
                      DesignTokens.componentSheetPadding,
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          device,
                          textAlign: TextAlign.center,
                          style: type.subheadline.copyWith(
                            color: colors.textSecondary,
                          ),
                        ),
                        const SizedBox(height: DesignTokens.spacingLg),
                        actions(context, cancel: false),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
}
