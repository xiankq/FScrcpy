import 'dart:async';

import 'package:uuid/uuid.dart';

import 'package:flutter/widgets.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:fscrcpy/core/devices/device_apps.dart';
import 'package:fscrcpy/core/devices/device_list_notifier.dart';
import 'package:fscrcpy/core/settings/models/preferences.dart';
import 'package:fscrcpy/core/platform/desktop_tray.dart';
import 'package:fscrcpy/core/platform/desktop_window.dart';
import 'package:fscrcpy/core/settings/preferences_notifier.dart';
import 'package:fscrcpy/pages/apps/phone_app_launcher.dart';
import 'package:fscrcpy/pages/files/file_actions.dart';
import 'package:fscrcpy/router/navigation.dart';
import 'package:fscrcpy/styles/locale.dart';
import 'package:fscrcpy/widgets/device_labels.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';

enum _Action { screen, app, send }

typedef _Selection = ({
  String deviceId,
  _Action action,
  FavoriteDeviceApp? app,
});

/// 菜单栏或托盘菜单里，每台连着的手机一组：打开屏幕、最近的应用、发送文件。
/// 不用先找回主窗口就能做这几件事。
class DesktopTrayMenu extends HookConsumerWidget {
  const DesktopTrayMenu({
    super.key,
    required this.navigator,
    required this.child,
  });

  final GlobalKey<NavigatorState> navigator;
  final Widget child;

  static const _recentApps = 3;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!DesktopTray.supported) return child;
    final devices = ref.watch(
      deviceListProvider.select(
        (state) => [
          for (final device in state.devices)
            if (device.status == .connected) device,
        ],
      ),
    );
    final settings = ref.watch(
      preferencesProvider.select((state) => state.values.deviceSettings),
    );
    final l10n = context.l10n;
    final ids = useMemoized(() => <_Selection, String>{});
    final selections = <String, _Selection>{};
    String id(String deviceId, _Action action, [FavoriteDeviceApp? app]) {
      final selection = (deviceId: deviceId, action: action, app: app);
      final key = ids.putIfAbsent(selection, () => const Uuid().v4());
      selections[key] = selection;
      return key;
    }

    final groups = [
      for (final device in devices)
        (
          title: deviceName(device),
          items: [
            (id: id(device.id, .screen), title: l10n.devicesOpenScreen),
            for (final app
                in (settings[device.id]?.recentApps ??
                        settings[device.id]?.favoriteApps ??
                        const [])
                    .take(_recentApps))
              (id: id(device.id, .app, app), title: app.name),
            (id: '', title: '-'),
            (id: id(device.id, .send), title: l10n.filesSendFiles),
          ],
        ),
    ];

    ids.removeWhere((_, key) => !selections.containsKey(key));
    Future<void> select(String key) async {
      final selection = selections[key];
      if (selection == null) return;
      final (:deviceId, :action, :app) = selection;
      final device = ref
          .read(deviceListProvider)
          .devices
          .where((device) => device.id == deviceId)
          .firstOrNull;
      final target = navigator.currentContext;
      if (device == null ||
          device.status != .connected ||
          target == null ||
          !target.mounted) {
        return;
      }
      switch (action) {
        case .screen:
          await openRemoteRoute(target, deviceId: deviceId);
        case .app:
          if (app == null) return;
          await openPhoneApp(
            target,
            ref,
            device,
            DeviceApp(
              packageName: app.packageName,
              name: app.name,
              userId: app.userId,
            ),
          );
        case .send:
          // 选择器和进度提示都在主窗口里，先让它出来。
          await DesktopWindow.command('activate');
          if (context.mounted && target.mounted) {
            await pickAndSend(target, ref, device);
          }
      }
    }

    useEffect(
      () {
        final cancel = DesktopTray.listen((id) => unawaited(select(id)));
        unawaited(DesktopTray.update(groups));
        return cancel;
      },
      [
        navigator,
        for (final group in groups) ...[group.title, ...group.items],
      ],
    );
    return child;
  }
}
