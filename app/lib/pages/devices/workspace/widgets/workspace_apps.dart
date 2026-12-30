import 'package:fscrcpy/core/devices/models/device_snapshot.dart';
import 'package:fscrcpy/pages/devices/workspace/widgets/favorite_apps.dart';
import 'package:fscrcpy/pages/devices/workspace/widgets/running_apps.dart';
import 'package:fscrcpy/styles/generated/design_tokens.g.dart';
import 'package:fscrcpy/styles/theme.dart';
import 'package:material_ui/material_ui.dart';

class WorkspaceApps extends StatelessWidget {
  const WorkspaceApps({super.key, required this.device});
  final DeviceSnapshot device;
  @override
  Widget build(BuildContext context) {
    final online = device.status == DeviceConnectionStatus.connected;
    return Material(
      color: AppColors.of(context).card,
      shape: const RoundedSuperellipseBorder(
        borderRadius: BorderRadius.all(
          Radius.circular(DesignTokens.componentListGroupRounded),
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          FavoriteApps(device: device),
          if (online)
            const Divider(
              height: 1,
              indent: DesignTokens.spacingLg,
              endIndent: DesignTokens.spacingLg,
            ),
          if (online) RunningApps(key: ValueKey(device.id), device: device),
        ],
      ),
    );
  }
}
