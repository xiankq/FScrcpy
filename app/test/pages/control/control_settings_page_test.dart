import 'package:flutter_test/flutter_test.dart';
import 'package:fscrcpy/pages/control/widgets/remote_quality_menu.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart' as liquid;
import 'package:material_ui/material_ui.dart';
import 'package:fscrcpy/core/control/control_capabilities_provider.dart';
import 'package:fscrcpy/core/control/video_quality_provider.dart';
import 'package:fscrcpy/core/devices/models/device_snapshot.dart';
import 'package:fscrcpy/core/errors/request_failure.dart';
import 'package:fscrcpy/core/recovery/recovery_state_notifier.dart';
import 'package:fscrcpy/core/settings/models/preferences_state.dart';
import 'package:fscrcpy/core/settings/preferences_notifier.dart';
import 'package:fscrcpy/core/settings/settings_capabilities_provider.dart';
import 'package:fscrcpy/core/settings/settings_management.dart';
import 'package:fscrcpy/pages/devices/workspace/widgets/control_settings_section.dart';
import 'package:fscrcpy/styles/locale.dart';
import 'package:fscrcpy/styles/theme.dart';
import 'package:fscrcpy/widgets/choice_picker.dart';
import 'package:fscrcpy/widgets/choice_row.dart';
import 'package:fscrcpy/widgets/banner.dart';

import '../../support/fixed_state.dart';

const _device = DeviceSnapshot(id: 'phone');

void main() {
  testWidgets('远控菜单保留自定义清晰度并标注当前值，点当前值不会重开画面', (tester) async {
    late Future<VideoQualityPatch?> choice;
    await tester.pumpWidget(
      MaterialApp(
        theme: ConnectTokens.theme(Brightness.light),
        home: Scaffold(
          body: Center(
            child: Builder(
              builder: (anchor) => TextButton(
                onPressed: () {
                  choice = showClarityMenu(
                    anchor,
                    preferences: Preferences(
                      deviceQuality: {
                        _device.id: const VideoQualityPreferences(
                          maxSize: 1280,
                        ),
                      },
                    ),
                    deviceId: _device.id,
                  );
                },
                child: const Text('清晰度'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('清晰度'));
    await tester.pumpAndSettle();
    final current = find.text('当前 · 1280P');
    expect(current, findsOneWidget);
    await tester.tap(current);
    await tester.pumpAndSettle();
    expect(await choice, isNull);
  });

  testWidgets('锚定单选菜单打开后仍更新选项和禁用说明的语言', (tester) async {
    final language = ValueNotifier(const Locale('zh'));
    addTearDown(language.dispose);
    await tester.pumpWidget(
      ValueListenableBuilder(
        valueListenable: language,
        builder: (context, locale, _) => MaterialApp(
          locale: locale,
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: appSupportedLocales,
          home: Scaffold(
            body: Center(
              child: Builder(
                builder: (anchor) => TextButton(
                  onPressed: () => showChoicePicker<bool>(
                    context: anchor,
                    anchor: anchor,
                    title: (l10n) => l10n.controlVideoDecoder,
                    options: const [false, true],
                    label: (l10n, software) => software
                        ? l10n.controlSoftwareDecoder
                        : l10n.controlAutomaticDecoder,
                    isSelected: (software) => !software,
                    disabledReason: (l10n, software) =>
                        software ? l10n.commonTryAgainLater : null,
                  ),
                  child: const Text('open picker'),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open picker'));
    await tester.pumpAndSettle();
    expect(find.textContaining('软件解码'), findsOneWidget);

    language.value = const Locale('en');
    await tester.pumpAndSettle();
    expect(find.textContaining('软件解码'), findsNothing);
    final option = tester.widget<liquid.GlassContextMenuAction>(
      find.ancestor(
        of: find.textContaining('Software decoding'),
        matching: find.byType(liquid.GlassContextMenuAction),
      ),
    );
    expect(option.enabled, isFalse);
    expect(find.textContaining('Try again later.'), findsOneWidget);
  });

  // 防回归：清晰度和帧率曾整块依赖读取手机，未连接时只显示「请先连接手机」。
  testWidgets('未连接手机时仍按本机偏好显示清晰度和帧率，并可改为帧率原画', (tester) async {
    final quality = _Quality();
    await _pump(tester, quality, options: Future.error(_offline));

    expect(find.text('720P（均衡）'), findsOneWidget);
    expect(find.text('60 FPS'), findsNothing, reason: '平时只看清晰度');
    await _open(tester, '高级');
    expect(find.text('60 FPS'), findsOneWidget);
    expect(find.textContaining('请先连接手机'), findsNothing);

    await _open(tester, '帧率上限');
    expect(
      tester
          .widgetList<Text>(
            find.descendant(
              of: find.byType(liquid.GlassContextMenuAction),
              matching: find.byType(Text),
            ),
          )
          .map((text) => text.data),
      ['30 FPS', '60 FPS', '90 FPS', '120 FPS', '原画'],
    );
    await _choose(tester, '原画');

    expect(quality.changes, [const VideoQualityPatch(maxFps: 0)]);
    expect(find.text('原画'), findsOneWidget);
    expect(find.text('60 FPS'), findsNothing);
  });

  testWidgets('已保存的非标准帧率列出并选中，改帧率只提交帧率，清晰度保持原档位', (tester) async {
    final quality = _Quality();
    await _pump(
      tester,
      quality,
      saved: const VideoQualityPreferences(maxSize: 1280, maxFps: 50),
      options: Future.value(_options(available: false)),
    );

    await _open(tester, '高级');
    expect(find.text('1280P'), findsOneWidget);
    expect(find.text('50 FPS'), findsOneWidget);
    // 手机暂不支持当前格式只显示提示，不禁用清晰度和帧率。
    expect(find.text('手机无法使用当前的画面格式，画面可能打不开。'), findsOneWidget);

    await _open(tester, '帧率上限');
    final rows = tester.widgetList<ChoiceRow<int>>(find.byType(ChoiceRow<int>));
    expect(rows.map((row) => row.value), [30, 50, 60, 90, 120, 0]);
    expect(rows.where((row) => row.selected).single.value, 50);
    await _choose(tester, '30 FPS');

    expect(quality.changes, [const VideoQualityPatch(maxFps: 30)]);
    expect(find.text('30 FPS'), findsOneWidget);
    expect(find.text('1280P'), findsOneWidget);
  });
  testWidgets('同名画面的更新失败合并成一条横幅，改解码方式成功后清除', (tester) async {
    final quality = _Quality()
      ..failures = [
        for (var index = 0; index < 3; index++)
          VideoQualityFailure(
            sessionId: 'window-$index',
            name: '手机屏幕',
            reason: 'failed',
          ),
      ];
    await _pump(
      tester,
      quality,
      options: Future.value(_options(available: true)),
    );
    await _open(tester, '高级');
    expect(find.text('H.264'), findsOneWidget);
    expect(find.text('自动（硬件优先）'), findsOneWidget);
    await _open(tester, '帧率上限');
    await _choose(tester, '30 FPS');
    expect(find.byType(AppBanner), findsOneWidget);
    expect(find.textContaining('画面设置未能更新'), findsOneWidget);

    quality.failures = [];
    await _open(tester, '视频解码');
    final software = find.widgetWithText(liquid.GlassContextMenuAction, '软件解码');
    await tester.ensureVisible(software);
    await tester.tap(software);
    await tester.pumpAndSettle();
    expect(
      quality.changes.last,
      const VideoQualityPatch(softwareDecoding: true),
    );
    expect(find.byType(AppBanner), findsNothing);
  });
}

const _offline = RequestFailure('disconnected', '这台设备当前没有可用连接。');

Future<void> _pump(
  WidgetTester tester,
  _Quality quality, {
  VideoQualityPreferences? saved,
  required Future<VideoQualityOptions> options,
}) async {
  tester.view
    ..physicalSize = const Size(320, 800)
    ..devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  // 错误 Future 在被页面读取前不能成为未处理异常。
  options.ignore();
  final container = ProviderContainer(
    overrides: [
      recoveryStateProvider.overrideWith(FixedRecovery.new),
      preferencesProvider.overrideWith(
        () =>
            _SavedPreferences(Preferences(deviceQuality: {_device.id: ?saved})),
      ),
      settingsManagementProvider.overrideWithValue(_Settings()),
      videoQualityControlProvider.overrideWithValue(quality),
      videoQualityProvider(deviceId: _device.id).overrideWith((_) => options),
    ],
  );
  addTearDown(container.dispose);
  quality.save = (patch) {
    final preferences = container.read(preferencesProvider.notifier);
    (preferences as _SavedPreferences).saveQuality(_device.id, patch);
  };
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: MaterialApp(
        theme: ConnectTokens.theme(Brightness.dark),
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(
            textScaler: const TextScaler.linear(2),
            disableAnimations: true,
          ),
          child: child!,
        ),
        home: const Scaffold(
          body: SingleChildScrollView(
            child: ControlSettingsSection(device: _device),
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> _open(WidgetTester tester, String title) async {
  final row = find.text(title);
  await Scrollable.ensureVisible(tester.element(row), alignment: 0.5);
  await tester.pumpAndSettle();
  await tester.tap(row);
  await tester.pumpAndSettle();
}

Future<void> _choose(WidgetTester tester, String label) async {
  final row =
      find
          .widgetWithText(liquid.GlassContextMenuAction, label)
          .evaluate()
          .isEmpty
      ? find.widgetWithText(ChoiceRow<int>, label)
      : find.widgetWithText(liquid.GlassContextMenuAction, label);
  await Scrollable.ensureVisible(tester.element(row));
  await tester.pumpAndSettle();
  await tester.tap(row);
  await tester.pumpAndSettle();
}

VideoQualityOptions _options({required bool available}) => VideoQualityOptions(
  current: const VideoQuality(
    maxSize: 1280,
    maxFps: 50,
    bitRate: 4000000,
    codec: VideoCodec.h264,
  ),
  codecs: [
    VideoCodecOption(
      codec: VideoCodec.h264,
      encoders: [
        if (available) const VideoEncoder(codec: VideoCodec.h264, name: 'h264'),
      ],
      decoder: const VideoDecoderCapability(
        codec: VideoCodec.h264,
        evidence: VideoDecoderEvidence.verified,
        canAttempt: true,
        reason: '',
      ),
    ),
  ],
  activeSessions: const [],
);

/// 宿主保存画质后会发布新偏好；这里直接更新偏好状态代替宿主事件。
class _SavedPreferences extends PreferencesNotifier {
  _SavedPreferences(this._initial);
  final Preferences _initial;

  @override
  PreferencesState build() => PreferencesState(values: _initial);

  void saveQuality(String deviceId, VideoQualityPatch patch) {
    final values = state.values;
    final saved =
        values.deviceQuality[deviceId] ?? const VideoQualityPreferences();
    state = PreferencesState(
      values: values.copyWith(
        deviceQuality: {
          ...values.deviceQuality,
          deviceId: saved.merge(
            VideoQualityPreferences(
              maxSize: patch.maxSize,
              maxFps: patch.maxFps,
              softwareVideoDecoding: patch.softwareDecoding,
            ),
          ),
        },
      ),
    );
  }
}

class _Quality implements VideoQualityControl {
  final changes = <VideoQualityPatch>[];
  List<VideoQualityFailure> failures = [];
  void Function(VideoQualityPatch)? save;

  @override
  Future<VideoQualityOptions> readVideoQualityOptions(String deviceId) =>
      throw StateError('页面只能通过 provider 读取手机画面选项');

  @override
  Future<VideoQualityApplication> changeVideoQuality(
    String deviceId,
    VideoQualityPatch patch,
  ) async {
    changes.add(patch);
    save!(patch);
    return VideoQualityApplication(
      current: const VideoQuality(
        maxSize: 720,
        maxFps: 60,
        bitRate: 4000000,
        codec: VideoCodec.h264,
      ),
      appliedToAll: failures.isEmpty,
      appliedSessions: [],
      failures: failures,
      skippedSessions: [],
      reason: '',
    );
  }
}

class _Settings implements SettingsManagement {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
