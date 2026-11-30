import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:fscrcpy/core/devices/device_list_notifier.dart';
import 'package:fscrcpy/router/navigation.dart';
import 'package:fscrcpy/styles/locale.dart';
import 'package:fscrcpy/widgets/buttons.dart';
import 'package:fscrcpy/widgets/content.dart';
import 'package:fscrcpy/widgets/page_chrome.dart';
import 'package:fscrcpy/widgets/page_frame.dart';

/// 设备记录在页面打开期间被移除（本页、其他页面或另一个窗口）时，页面不再显示旧快照
/// 和看似可用的按钮，改为说明设备已移除并提供回到设备列表的入口。
///
/// 只在本页曾在设备列表里看到过这台设备、之后又确认不见时才切换：
/// 列表读取中、读取失败或尚未包含刚添加的设备时保持原页面。
class RemovedDeviceGuard extends HookConsumerWidget {
  const RemovedDeviceGuard({
    super.key,
    required this.deviceId,
    required this.child,
  });
  final String deviceId;
  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final (present, settled) = ref.watch(
      deviceListProvider.select(
        (state) => (
          state.device(deviceId) != null,
          !state.loading && state.error == null,
        ),
      ),
    );
    final seen = useRef(false);
    if (present) seen.value = true;
    if (present || !seen.value || !settled) return child;
    return const RemovedDevicePage();
  }
}

class RemovedDevicePage extends StatelessWidget {
  const RemovedDevicePage({super.key});

  @override
  Widget build(BuildContext context) => PageFrame(
    title: context.l10n.devicesRemovedTitle,
    child: PageChromeBody(
      child: EmptyContent(
        icon: LucideIcons.smartphone,
        scene: EmptyScene.alert,
        title: context.l10n.devicesRemovedTitle,
        message: context.l10n.devicesRemovedMessage,
        action: AppButton(
          role: AppButtonRole.primary,
          onPressed: () => goDevices(context),
          label: context.l10n.pagesBackToDevices,
        ),
      ),
    ),
  );
}
