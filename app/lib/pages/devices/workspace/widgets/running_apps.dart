import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:fscrcpy/styles/locale.dart';
import 'package:fscrcpy/core/devices/device_apps.dart';
import 'package:fscrcpy/core/devices/device_query_provider.dart';
import 'package:fscrcpy/core/devices/models/device_snapshot.dart';
import 'package:fscrcpy/pages/apps/phone_app_launcher.dart';
import 'package:fscrcpy/router/app_router.dart';
import 'package:fscrcpy/styles/theme.dart';
import 'package:fscrcpy/widgets/buttons.dart';
import 'package:fscrcpy/widgets/devices/device_access.dart';

import 'workspace_app_grid.dart';

class RunningApps extends HookConsumerWidget {
  const RunningApps({super.key, required this.device});
  final DeviceSnapshot device;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final id = device.id;
    final online = device.status == DeviceConnectionStatus.connected;
    final provider = runningDeviceAppsProvider(id);
    final result = online ? ref.watch(provider) : null;
    // 定时器和生命周期回调会持有首次构建的闭包；按调用时的读取状态判断，不用构建时的结果。
    void refresh() {
      if (!context.mounted || !online) return;
      if (!ref.read(provider).isLoading) ref.invalidate(provider);
    }

    useOnAppLifecycleStateChange((previous, next) {
      if (online &&
          next == AppLifecycleState.resumed &&
          ModalRoute.of(context)?.isCurrent == true) {
        refresh();
      }
    });
    useEffect(() {
      if (!online) return null;
      final timer = Timer.periodic(const Duration(seconds: 10), (_) {
        if (context.mounted &&
            ModalRoute.of(context)?.isCurrent == true &&
            (WidgetsBinding.instance.lifecycleState == null ||
                WidgetsBinding.instance.lifecycleState ==
                    AppLifecycleState.resumed)) {
          refresh();
        }
      });
      return timer.cancel;
    }, [online, id]);
    final apps = result?.value?.apps ?? const <DeviceApp>[];
    final loading = result != null && result.isLoading && !result.hasValue;
    return WorkspaceAppGrid(
      title: context.l10n.devicesRunningApps,
      deviceId: id,
      apps: apps,
      loading: loading,
      onOpen: (app) async {
        await openPhoneApp(context, ref, device, app);
        if (context.mounted) refresh();
      },
      onMenu: (source, app) async {
        await openPhoneApp(context, ref, device, app, chooseAt: source);
        if (context.mounted) refresh();
      },
      actionLabel: context.l10n.devicesAllApps,
      onAction: online
          ? () => AppsRoute(deviceId: id).push<void>(context)
          : () => offerDeviceConnection(context, ref, device),
      empty: result?.hasError == true
          ? AppButton(
              role: AppButtonRole.text,
              size: AppButtonSize.section,
              onPressed: refresh,
              label: context.l10n.devicesLoadFailedRetry,
            )
          : Text(
              online
                  ? context.l10n.devicesNoRunningApps
                  : context.l10n.devicesRunningAppsOffline,
              style: AppTypography.of(context).subheadline
                  .copyWith(color: AppColors.of(context).textSecondary),
            ),
    );
  }
}
