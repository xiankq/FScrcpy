import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:scrcpy_connect/core/devices/models/device_metadata.dart';
import 'package:scrcpy_connect/core/recovery/recovery_state_notifier.dart';
import 'package:scrcpy_connect/core/settings/metadata_management.dart';
import 'package:scrcpy_connect/pages/settings/data_preferences/widgets/metadata_import_preview.dart';
import 'package:scrcpy_connect/styles/theme.dart';

import '../../../../support/fixed_state.dart';

void main() {
  // 防回归：帧率和分辨率上限的 0 表示「原画」，预览曾直接显示数字 0。
  testWidgets('导入预览把 0 的帧率和分辨率上限显示为原画', (tester) async {
    final preview = SettingsImportPreview(
      metadata: DeviceMetadata.parse(const {
        'format': 'scrcpy-connect-metadata',
        'version': 1,
        'devices': <Object?>[],
      }),
      expectedRevision: 1,
      newRecords: 0,
      globalChanges: const [
        GlobalPreferenceChange(key: 'maxFps', current: 60, imported: 0),
        GlobalPreferenceChange(key: 'maxSize', current: 0, imported: 1080),
      ],
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [recoveryStateProvider.overrideWith(FixedRecovery.new)],
        child: MaterialApp(
          theme: ConnectTokens.theme(Brightness.light),
          home: MetadataImportPreview(preview: preview),
        ),
      ),
    );

    await tester.tap(find.text('同时导入全局偏好'));
    await tester.pumpAndSettle();

    expect(find.text('60 FPS → 原画'), findsOneWidget);
    expect(find.text('原画 → 1080P'), findsOneWidget);
  });
}
