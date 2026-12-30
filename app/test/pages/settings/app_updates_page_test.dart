import 'dart:async';
import 'dart:ffi' show Abi;

import 'package:flutter_test/flutter_test.dart';
import 'package:fscrcpy/core/platform/app_info.dart';
import 'package:fscrcpy/core/platform/app_release.dart';
import 'package:fscrcpy/core/platform/app_update_notifier.dart';
import 'package:fscrcpy/core/platform/models/app_update_state.dart';
import 'package:fscrcpy/core/platform/app_update_provider.dart';
import 'package:fscrcpy/core/platform/app_update_target.dart';
import 'package:fscrcpy/core/platform/models/app_update_package.dart';
import 'package:fscrcpy/core/platform/platform_capabilities_provider.dart';
import 'package:fscrcpy/core/recovery/recovery_state_notifier.dart';
import 'package:fscrcpy/core/settings/models/preferences.dart';
import 'package:fscrcpy/core/settings/preferences_notifier.dart';
import 'package:fscrcpy/pages/settings/app_updates_page.dart';
import 'package:fscrcpy/styles/theme.dart';
import 'package:fscrcpy/widgets/form_controls.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/fixed_state.dart';

void main() {
  for (final size in [
    const Size(390, 844),
    const Size(1120, 430),
    const Size(320, 700),
  ]) {
    testWidgets('$size 有可校验安装包时优先下载，默认自动换源并保留发布页', (tester) async {
      final url = Uri.parse(
        'https://github.com/project/app/releases/tag/v0.2.0',
      );
      final package = AppUpdatePackage.select(
        page: url,
        tag: 'v0.2.0',
        abi: Abi.androidArm64,
        target: const AppUpdateTarget(AppUpdateFormat.apk, ''),
        installers: {
          'fscrcpy-v0.2.0-android-universal.apk': {
            'bytes': 300,
            'sha256': 'a' * 64,
          },
        },
        cdns: ['https://cdn.example.org'],
      );
      await _showUpdates(
        tester,
        size: size,
        textScale: size.width == 320 ? 2 : 1,
        brightness: size.width == 320 ? Brightness.dark : Brightness.light,
        readReleases: () async => [
          AppRelease(
            version: '0.2.0',
            build: 6,
            notes: const ['新增文件搜索'],
            url: url,
            publishedAt: DateTime(2026),
            package: package,
            bytes: package!.bytes,
          ),
        ],
      );
      await tester.tap(find.text('检查'));
      await tester.pumpAndSettle();
      expect(find.widgetWithText(FilledButton, '下载更新'), findsOneWidget);
      expect(find.text('前往发布页'), findsOneWidget);
      expect(find.textContaining('下载源'), findsNothing);
      await tester.tap(find.widgetWithText(FilledButton, '下载更新'));
      await tester.pumpAndSettle();
      final source = find.text('下载源 · 自动');
      await tester.ensureVisible(source);
      await tester.pumpAndSettle();
      await tester.tap(source);
      await tester.pumpAndSettle();
      expect(find.text('CDN · cdn.example.org'), findsOneWidget);
      final mirror = find.text('GH Proxy · gh-proxy.com');
      await tester.ensureVisible(mirror);
      await tester.pumpAndSettle();
      await tester.tap(mirror);
      await tester.pumpAndSettle();
      expect(find.text('下载源 · GH Proxy'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('宽矮窗口仍能读到真实的当前版本、更新内容和历史', (tester) async {
    final response = Completer<List<AppRelease>>();
    await _showUpdates(
      tester,
      size: const Size(1120, 430),
      readReleases: () => response.future,
    );
    expect(find.text('当前版本'), findsOneWidget);
    expect(find.text('0.1.0（构建 5）'), findsOneWidget);
    await tester.tap(find.text('软件更新'));
    await tester.pump();
    expect(find.text('正在检查…'), findsOneWidget);
    response.complete([
      AppRelease(
        version: '0.2.0',
        build: 1,
        publishedAt: DateTime(2026, 11),
        notes: ['新增平板工作区与设备管理'],
        url: Uri.parse('https://example.com/releases/0.2.0'),
      ),
      AppRelease(
        version: '0.1.0',
        build: 5,
        publishedAt: DateTime(2026, 10),
        notes: ['此构建已安装'],
        url: Uri.parse('https://example.com/releases/0.1.0'),
      ),
    ]);
    await tester.pumpAndSettle();
    expect(find.text('发现新版本 0.2.0'), findsWidgets);
    expect(find.text('新增平板工作区与设备管理'), findsOneWidget);
    expect(find.text('前往发布渠道'), findsOneWidget);
    expect(find.widgetWithText(OutlinedButton, '稍后'), findsOneWidget);
    await tester.tap(find.text('查看更新记录'));
    await tester.pumpAndSettle();
    expect(find.text('已安装'), findsOneWidget);
    expect(find.text('此构建已安装'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  // 防回归：读取更新记录遇到意料之外的错误时，「正在检查…」一直留在页面上。
  testWidgets('检查遇到意外错误时结束「正在检查…」，说明原因并能重试', (tester) async {
    var attempts = 0;
    await _showUpdates(
      tester,
      size: const Size(390, 844),
      readReleases: () async {
        attempts++;
        throw const _UnexpectedFailure();
      },
    );

    await tester.tap(find.text('检查'));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isA<_UnexpectedFailure>());
    expect(find.text('正在检查…'), findsNothing);
    expect(find.text('检查更新没有完成。请稍后重试。'), findsOneWidget);
    await tester.tap(find.text('检查'));
    await tester.pumpAndSettle();
    tester.takeException();
    expect(attempts, 2);
  });

  // 防回归：读不到已安装的版本时点「检查」没有任何反应。
  testWidgets('读不到已安装的版本时仍能检查，并说明最新版本和前往渠道', (tester) async {
    await _showUpdates(
      tester,
      size: const Size(390, 844),
      readInfo: () async => throw StateError('package info'),
      readReleases: () async => [
        AppRelease(
          version: '0.2.0',
          build: 1,
          publishedAt: DateTime(2026, 11),
          notes: const [],
          url: Uri.parse('https://example.com/releases/0.2.0'),
        ),
      ],
    );
    expect(find.text('读取失败'), findsOneWidget);

    await tester.tap(find.text('检查'));
    await tester.pumpAndSettle();

    expect(find.text('读不到当前安装的版本，无法判断是否需要更新。最新版本是 0.2.0。'), findsOneWidget);
    expect(find.text('前往发布渠道'), findsOneWidget);
  });

  testWidgets('切换「接收预览版更新」后保存选择并清除上次结果', (tester) async {
    final saved = <bool?>[];
    await _showUpdates(
      tester,
      size: const Size(390, 844),
      readReleases: () async => [],
      saved: saved,
    );
    await tester.tap(find.text('检查'));
    await tester.pumpAndSettle();
    expect(find.text('已是最新版本'), findsOneWidget);

    await tester.tap(find.byType(ConnectSwitch));
    await tester.pumpAndSettle();
    expect(saved, [true]);
    expect(
      tester.widget<ConnectSwitch>(find.byType(ConnectSwitch)).value,
      isTrue,
    );
    expect(find.text('已是最新版本'), findsNothing);
  });

  testWidgets('窄屏双倍字号下当前版本和构建号随行增高', (tester) async {
    await _showUpdates(
      tester,
      size: const Size(320, 700),
      brightness: Brightness.dark,
      textScale: 2,
    );
    final row = tester.getRect(find.widgetWithText(ListTile, '当前版本'));
    final value = find.text('0.1.0（构建 5）');
    expect(row.contains(tester.getCenter(value)), isTrue);
    expect(row.bottom, greaterThan(tester.getBottomLeft(value).dy));
    expect(tester.takeException(), isNull);
  });
}

Future<void> _showUpdates(
  WidgetTester tester, {
  required Size size,
  Brightness brightness = Brightness.light,
  double textScale = 1,
  Future<List<AppRelease>> Function()? readReleases,
  Future<AppInfo> Function()? readInfo,
  List<bool?>? saved,
}) async {
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  tester.view
    ..physicalSize = size
    ..devicePixelRatio = 1;
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        appInfoReaderProvider.overrideWithValue(
          readInfo ??
              () async => const AppInfo(
                appName: 'FScrcpy',
                packageName: 'com.fscrcpy.app',
                version: '0.1.0',
                buildNumber: '5',
              ),
        ),
        recoveryStateProvider.overrideWith(FixedRecovery.new),
        preferencesProvider.overrideWith(
          () => _RecordingPreferences(saved ?? []),
        ),
        appUpdateReaderProvider.overrideWithValue(readReleases),
        appUpdateProvider.overrideWith(_FailedUpdate.new),
      ],
      child: MaterialApp(
        theme: ConnectTokens.theme(brightness),
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: TextScaler.linear(textScale)),
          child: child!,
        ),
        home: const AppUpdatesPage(),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

class _FailedUpdate extends AppUpdateNotifier {
  @override
  Future<void> download(AppRelease release, {String? source}) async {
    state = AppUpdateState(release, AppUpdateStage.downloadFailed);
  }
}

class _RecordingPreferences extends FixedPreferences {
  _RecordingPreferences(this.saved);
  final List<bool?> saved;

  @override
  Future<void> update(PreferenceChanges patch) async {
    saved.add(patch.previewUpdates);
    state = state.copyWith(values: state.values.apply(patch));
  }
}

class _UnexpectedFailure implements Exception {
  const _UnexpectedFailure();
}
