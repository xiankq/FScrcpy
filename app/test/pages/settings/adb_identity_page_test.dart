import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:fscrcpy/core/devices/device_list_notifier.dart';
import 'package:fscrcpy/core/devices/models/device_snapshot.dart';
import 'package:fscrcpy/core/identity/identity_management_provider.dart';
import 'package:fscrcpy/core/identity/identity_manager.dart';
import 'package:fscrcpy/core/recovery/recovery_state_notifier.dart';
import 'package:fscrcpy/pages/settings/adb_identity/adb_identity_page.dart';
import 'package:fscrcpy/styles/theme.dart';

import '../../support/fixed_state.dart';

void main() {
  testWidgets('重置前只列出使用全局密钥的设备，取消不改变授权', (tester) async {
    final identity = _Identity();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          identityManagementProvider.overrideWithValue(identity),
          recoveryStateProvider.overrideWith(FixedRecovery.new),
          deviceListProvider.overrideWith(
            () => FixedDeviceList(
              devices: const [
                DeviceSnapshot(
                  id: 'global',
                  name: 'Pixel 8',
                  status: .connected,
                ),
                DeviceSnapshot(
                  id: 'local',
                  name: 'Pixel 9',
                  status: .connected,
                ),
              ],
            ),
          ),
        ],
        child: MaterialApp(
          theme: ConnectTokens.theme(Brightness.light),
          home: const AdbIdentityPage(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('重置密钥'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Pixel 8'), findsOneWidget);
    expect(find.textContaining('Pixel 9'), findsNothing);
    await tester.tap(find.text('取消'));
    await tester.pumpAndSettle();
    expect(identity.resets, 0);
  });
}

class _Identity implements IdentityManagement {
  int resets = 0;

  @override
  Set<String> get globalDeviceIds => const {'global'};

  @override
  Future<AuthorizationIdentity> readGlobal() async =>
      AuthorizationIdentity(scope: IdentityScope.global, fingerprint: 'test');

  @override
  Future<AuthorizationIdentity> resetGlobal() {
    resets++;
    return readGlobal();
  }

  @override
  Future<AuthorizationIdentity> importGlobal(String privateKeyPem) =>
      throw UnimplementedError();
}
