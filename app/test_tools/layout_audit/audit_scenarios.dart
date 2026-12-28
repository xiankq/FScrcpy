import 'package:flutter_test/flutter_test.dart';
import 'package:fscrcpy/core/settings/app_locale.dart';
import 'package:hooks_riverpod/misc.dart' show Override;
import 'package:material_ui/material_ui.dart';

import 'package:fscrcpy/core/platform/models/background_status.dart';
import 'package:fscrcpy/core/settings/models/preferences.dart';

import 'audit_fakes.dart';
import 'layout_audit_test.dart' show AuditSize, settle;

/// One page state to audit.
final class AuditScenario {
  const AuditScenario(
    this.name, {
    this.location,
    this.page,
    this.overrides = auditOverrides,
    this.act,
    this.expectText,
    this.scroll = true,
    this.phoneOnly = false,
    this.desktopOnly = false,
  }) : assert((location == null) != (page == null));

  final String name;

  /// Router location; the page renders inside the real navigation shell.
  final String? location;

  /// Or a bare page, for states the router cannot reach directly.
  final Widget Function()? page;
  final List<Override> Function() overrides;

  /// Interaction after the first settle, e.g. opening a picker.
  final Future<void> Function(WidgetTester tester)? act;

  /// Text that must be visible after [act]; otherwise the interaction did not
  /// open what the scenario is about and the run is reported as an error.
  final String Function()? expectText;

  /// Scroll primary lists to audit rows below the fold.
  final bool scroll;
  final bool phoneOnly, desktopOnly;

  bool runsAt(AuditSize size) =>
      !(phoneOnly && size.width > 600) && !(desktopOnly && !size.desktop);
}

/// Taps the visible text [label] (scrolling it into view first).
Future<void> tapText(WidgetTester tester, String label) async {
  // Centre it: aligned to the top it would sit under the page title chrome.
  await Scrollable.ensureVisible(
    tester.element(find.text(label).first),
    alignment: .5,
  );
  await settle(tester);
  await tester.tap(find.text(label).hitTestable().first);
}

Future<void> openDeviceMenu(WidgetTester tester) async {
  final device = find.text(AuditDevices.offline.name!);
  final list = find.byType(CustomScrollView).hitTestable().first;
  // 未连接设备在列表末尾，大字号下起初尚未构建。
  await tester.dragUntilVisible(device, list, const Offset(0, -220));
  await Scrollable.ensureVisible(tester.element(device), alignment: .5);
  await settle(tester);
  await tester.longPress(device.hitTestable().first);
}

List<AuditScenario> auditScenarios() {
  const p = AuditDevices.phone;
  String device(String id, [String suffix = '']) => '/devices/$id$suffix';
  List<Override> listFiles() =>
      auditOverrides(preferences: Preferences(fileViewMode: FileViewMode.list));
  return [
    // ----------------------------------------------------------- settings
    const AuditScenario('settings', location: '/settings'),
    AuditScenario(
      'settings · language picker',
      location: '/settings',
      scroll: false,
      act: (tester) => tapText(tester, l10n.languageTitle),
      expectText: () => 'English',
    ),
    AuditScenario(
      'settings · glass picker',
      location: '/settings',
      scroll: false,
      act: (tester) => tapText(tester, l10n.settingsGlassTitle),
      expectText: () => l10n.settingsGlassOff,
    ),
    const AuditScenario(
      'settings · background',
      location: '/settings/background',
    ),
    AuditScenario(
      'settings · background stopped',
      location: '/settings/background',
      overrides: () => auditOverrides(
        background: const BackgroundStatus(
          supported: true,
          stopped: true,
          stopReason: BackgroundStopReason.system,
          batteryRestricted: true,
          autostartSettings: true,
        ),
      ),
    ),
    const AuditScenario('settings · data', location: '/settings/data'),
    const AuditScenario(
      'settings · media cache',
      location: '/settings/media-cache',
    ),
    const AuditScenario(
      'settings · adb identity',
      location: '/settings/adb-key',
    ),
    const AuditScenario('settings · runtime logs', location: '/settings/logs'),
    const AuditScenario('settings · updates', location: '/settings/updates'),
    // ------------------------------------------------------------ devices
    const AuditScenario('devices', location: '/devices'),
    AuditScenario(
      'devices · empty',
      location: '/devices',
      overrides: () => auditOverrides(devices: const []),
    ),
    AuditScenario(
      'devices · long-press menu',
      location: '/devices',
      scroll: false,
      phoneOnly: true,
      act: openDeviceMenu,
      expectText: () => l10n.devicesRemoveThisDevice,
    ),
    AuditScenario(
      'devices · remove confirm dialog',
      location: '/devices',
      scroll: false,
      phoneOnly: true,
      act: (tester) async {
        await openDeviceMenu(tester);
        await settle(tester);
        await tapText(tester, l10n.devicesRemoveThisDevice);
      },
      expectText: () => l10n.commonCancel,
    ),
    for (final d in [
      AuditDevices.phone,
      AuditDevices.offline,
      AuditDevices.failed,
      AuditDevices.unauthorized,
      AuditDevices.connecting,
      AuditDevices.ip,
    ])
      AuditScenario(
        'workspace · ${d.status.name} ${d.id}',
        location: device(d.id),
      ),
    AuditScenario('device manage', location: device(p.id, '/manage')),
    AuditScenario('device details', location: device(p.id, '/details')),
    AuditScenario('device connection', location: device(p.id, '/connection')),
    AuditScenario('device diagnostics', location: device(p.id, '/diagnostics')),
    AuditScenario(
      'device convert to ip',
      location: device(p.id, '/convert-ip'),
    ),
    AuditScenario('device quality', location: device(p.id, '/quality')),
    AuditScenario(
      'device notifications',
      location: device(p.id, '/notifications'),
    ),
    AuditScenario('device calls', location: device(p.id, '/calls')),
    AuditScenario('device activities', location: device(p.id, '/activities')),
    AuditScenario('apps · all', location: device(p.id, '/apps')),
    // -------------------------------------------------------------- files
    AuditScenario('files · grid', location: device(p.id, '/files')),
    AuditScenario(
      'files · list',
      location: device(p.id, '/files'),
      overrides: listFiles,
    ),
    AuditScenario(
      'files · view & sort',
      location: device(p.id, '/files'),
      overrides: listFiles,
      scroll: false,
      act: (tester) => tapText(tester, l10n.filesViewAndSort),
      expectText: () => l10n.filesSortName,
    ),
    AuditScenario(
      'files · more menu',
      location: device(p.id, '/files'),
      overrides: listFiles,
      scroll: false,
      act: (tester) => tapText(tester, l10n.filesMore),
      expectText: () => l10n.filesNewFolder,
    ),
    AuditScenario(
      'files · search',
      location: device(p.id, '/file-search'),
      expectText: () => l10n.filesTypeAllTypes,
    ),
    AuditScenario('gallery', location: device(p.id, '/gallery')),
    // --------------------------------------------------------- add device
    const AuditScenario('add device', location: '/connection/add'),
    const AuditScenario(
      'add device · pairing code',
      location: '/connection/form?pairing=true',
    ),
    const AuditScenario('add device · usb', location: '/connection/usb'),
    const AuditScenario('add device · ip', location: '/connection/form'),
    AuditScenario(
      'add device · help',
      location: '/connection/usb',
      act: (tester) async {
        await tapText(tester, l10n.setupUsbHelpTitle);
        await settle(tester);
        // The next section is built lazily when the steps fill the viewport.
        final brands = find.text(l10n.setupHelpBrands);
        if (brands.evaluate().isEmpty) {
          await tester.dragUntilVisible(
            brands, find.byType(ListView).hitTestable().last, const Offset(0, -220),
          );
        }
      },
      expectText: () => l10n.setupHelpBrands,
    ),
    AuditScenario(
      'add device · wireless for device',
      location: '/connection/wireless?deviceId=${p.id}',
    ),
    // ---------------------------------------------------------- transfers
    const AuditScenario('transfers', location: '/transfers'),
    AuditScenario(
      'transfers · ended tab',
      location: '/transfers',
      act: (tester) => tapText(tester, l10n.transfersFinished),
    ),
    const AuditScenario('transfer center', location: '/activity/transfers'),
    const AuditScenario(
      'transfer details · failed',
      location: '/transfers/t-failed',
    ),
    const AuditScenario(
      'transfer details · conflict',
      location: '/transfers/t-conflict',
    ),
    const AuditScenario(
      'transfer details · running',
      location: '/transfers/t-running',
    ),
    // -------------------------------------------------------------- misc
    const AuditScenario('route error', location: '/unavailable'),
  ];
}
