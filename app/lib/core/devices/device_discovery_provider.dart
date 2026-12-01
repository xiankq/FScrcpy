import 'package:adb/adb.dart' show AdbCancellation;
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:fscrcpy/core/devices/device_setup.dart';
import 'package:fscrcpy/core/devices/device_capabilities_provider.dart';
import 'package:fscrcpy/core/platform/platform_capabilities_provider.dart';
import 'package:fscrcpy/core/platform/system_settings.dart';
import 'package:fscrcpy/core/errors/request_failure.dart';
import 'package:fscrcpy/core/settings/app_locale.dart';

part 'device_discovery_provider.g.dart';

/// 同一 scope 共享扫描；离开页面或更换依赖时撤销旧扫描，重试由用户发起。
@Riverpod(retry: _noRetry)
Future<List<DiscoveredDevice>> deviceDiscovery(Ref ref) async {
  final setup = ref.watch(deviceSetupProvider);
  final settings = ref.watch(systemSettingsProvider);
  final cancellation = AdbCancellation();
  ref.onDispose(cancellation.cancel);
  if (settings.canOpen(SystemSettingsPage.localNetwork)) {
    final allowed = await settings.checkLocalNetwork();
    cancellation.check();
    if (allowed == false) {
      throw RequestFailure(
        'permission_denied',
        l10n.devicesCheckNetworkDeniedMessage,
      );
    }
  }
  return setup.discoverDevices(cancellation: cancellation);
}

Duration? _noRetry(int _, Object _) => null;
