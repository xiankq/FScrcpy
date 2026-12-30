import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:fscrcpy/core/devices/models/device_snapshot.dart';
import 'package:fscrcpy/styles/locale.dart';
import 'package:fscrcpy/widgets/buttons.dart';
import 'package:fscrcpy/widgets/system_notifications.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:fscrcpy/router/app_router.dart';

class AlertsLink extends HookConsumerWidget {
  const AlertsLink({super.key, required this.device});
  final DeviceSnapshot device;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final alerts = useSystemNotifications(context, ref);
    useStream(alerts.changes);
    if (!alerts.status.supported || device.status != .connected) {
      return const SizedBox.shrink();
    }
    return AppButton(
      role: AppButtonRole.text,
      size: AppButtonSize.section,
      label: context.l10n.settingsSystemAlertsSection,
      onPressed: () => const AlertsRoute().push<void>(context),
    );
  }
}
