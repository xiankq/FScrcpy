import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:scrcpy_connect/core/devices/models/device_setup_receipt.dart';
import 'package:scrcpy_connect/pages/device_setup/connection/widgets/connection_attempt_status.dart';
import 'package:scrcpy_connect/styles/theme.dart';

void main() {
  testWidgets('连到运行本应用的这部手机时说明原因，只能返回修改', (tester) async {
    var edits = 0;
    var retries = 0;
    await tester.pumpWidget(
      MaterialApp(
        theme: ConnectTokens.theme(Brightness.light),
        home: ConnectionAttemptStatus(
          busy: false,
          checking: false,
          cancelling: false,
          address: '127.0.0.1:5555',
          paired: false,
          pairing: false,
          legacyTcp: true,
          failure: const SetupIssue('self_device', 'self'),
          onCancel: () {},
          onEdit: () => edits++,
          onRetry: () => retries++,
          onRecheck: () {},
        ),
      ),
    );
    await tester.pump(const Duration(seconds: 1));
    expect(find.textContaining('不能连接自己'), findsOneWidget);
    expect(find.text('重试连接'), findsNothing);
    await tester.tap(find.text('返回修改').first);
    expect(edits, 1);
    expect(retries, 0);
  });
}
