import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart' as liquid;
import 'package:material_ui/material_ui.dart';
import 'package:fscrcpy/core/content/content_capabilities_provider.dart';
import 'package:fscrcpy/core/content/content_preview.dart';
import 'package:fscrcpy/core/devices/device_list_notifier.dart';
import 'package:fscrcpy/core/devices/models/device_snapshot.dart';
import 'package:fscrcpy/core/files/models/file_catalog_entry.dart';
import 'package:fscrcpy/pages/gallery/preview/media_preview_page.dart';
import 'package:fscrcpy/pages/gallery/preview/widgets/media_preview_toolbar.dart';
import 'package:fscrcpy/styles/theme.dart';
import 'package:fscrcpy/widgets/content.dart';
import 'package:fscrcpy/widgets/content/cached_file_image.dart';
import 'package:fscrcpy/widgets/glass/glass_menu.dart';
import 'package:fscrcpy/core/recovery/recovery_state_notifier.dart';

import '../../support/fixed_state.dart';

void main() {
  testWidgets('Duo 照片返回键移到侧边栏起点，画面仍可点击', (tester) async {
    var backTaps = 0;
    var mediaTaps = 0;
    await tester.pumpWidget(
      MaterialApp(
        theme: ConnectTokens.theme(Brightness.light),
        home: Scaffold(
          body: liquid.GlassVerticalBar(
            data: const liquid.GlassVerticalBarData(
              edge: liquid.GlassVerticalBarEdge.trailing,
              width: 84,
              top: 120,
            ),
            child: Stack(
              fit: StackFit.expand,
              children: [
                GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => mediaTaps++,
                ),
                MediaPreviewToolbar(
                  title: 'test.png',
                  onBack: () => backTaps++,
                ),
              ],
            ),
          ),
        ),
      ),
    );
    final back = find.byType(GlassToolbarIconButton);
    expect(tester.getTopLeft(back).dy, 120);
    expect(tester.getCenter(find.text('test.png')).dy, lessThan(120));
    await tester.tap(back);
    await tester.tapAt(const Offset(400, 400));
    expect(backTaps, 1);
    expect(mediaTaps, 1);
  });

  testWidgets('图片取回和系统分享位于底栏，画面可切换原尺寸', (tester) async {
    final content = _Content();
    final decoded = Completer<ImageInfo>();
    final image = CachedFileImage(File('/test.png'));
    final cache = PaintingBinding.instance.imageCache;
    cache.putIfAbsent(
      image,
      () => OneFrameImageStreamCompleter(decoded.future),
    );
    addTearDown(() => cache.evict(image));
    await tester.pumpWidget(
      ProviderScope(
        overrides: [contentReaderProvider.overrideWithValue(content)],
        child: MaterialApp(
          theme: ConnectTokens.theme(Brightness.light),
          home: const MediaPreviewPage(
            device: DeviceSnapshot(id: 'test'),
            file: FileCatalogEntry(
              name: 'test.png',
              path: '/test.png',
              mime: 'image/png',
            ),
          ),
        ),
      ),
    );
    final retrieve = find.widgetWithText(TextButton, '取回');
    expect(retrieve, findsOneWidget);
    expect(
      tester.getCenter(retrieve).dy,
      greaterThan(tester.getCenter(find.text('test.png')).dy),
    );
    content.response.complete(const CachedContent(path: '/test.png'));
    await tester.pump();
    await tester.pump();

    final viewer = find.byType(InteractiveViewer);
    final loader = find.byType(ContentLoadingIndicator);
    final viewport = find.byType(Scaffold);
    expect(tester.getCenter(loader), tester.getCenter(viewport));
    expect(viewer, findsNothing);
    await tester.tap(find.widgetWithText(TextButton, '原尺寸'));
    await tester.pump();
    expect(tester.getCenter(loader), tester.getCenter(viewport));
    expect(viewer, findsNothing);

    final frame = await tester.runAsync(
      () => createTestImage(width: 16, height: 32, cache: false),
    );
    decoded.complete(ImageInfo(image: frame!));
    await tester.pumpAndSettle();
    expect(loader, findsNothing);
    expect(tester.widget<InteractiveViewer>(viewer).constrained, isFalse);
    await tester.tap(find.widgetWithText(TextButton, '适合屏幕'));
    await tester.pump();
    expect(tester.widget<InteractiveViewer>(viewer).constrained, isTrue);
  });

  testWidgets('在相册里打开后用方向键或左右划换下一张，视频说明时长并可用本机播放器打开', (tester) async {
    const files = [
      FileCatalogEntry(name: 'a.png', path: '/a.png', mime: 'image/png'),
      FileCatalogEntry(
        name: 'b.mp4',
        path: '/b.mp4',
        mime: 'video/mp4',
        durationMs: 65000,
      ),
    ];
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          contentReaderProvider.overrideWithValue(_Content()),
          recoveryStateProvider.overrideWith(FixedRecovery.new),
          deviceListProvider.overrideWith(
            () => FixedDeviceList(devices: const [DeviceSnapshot(id: 'test')]),
          ),
        ],
        child: MaterialApp(
          theme: ConnectTokens.theme(Brightness.light),
          home: MediaPreviewPage(
            device: const DeviceSnapshot(id: 'test'),
            file: files.first,
            siblings: files,
          ),
        ),
      ),
    );
    expect(find.text('a.png'), findsOneWidget);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('b.mp4'), findsOneWidget);
    expect(find.textContaining('1:05'), findsOneWidget);
    expect(find.text('用本机播放器打开'), findsOneWidget);

    await tester.fling(find.byType(PageView), const Offset(400, 0), 1000);
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('a.png'), findsOneWidget);
  });
}

class _Content implements ContentReader {
  final response = Completer<CachedContent>();

  @override
  Future<CachedContent> preview({
    required String deviceId,
    required String path,
  }) => response.future;

  @override
  Future<CachedContent> thumbnail({
    required String deviceId,
    required String path,
    required String operationId,
    int maxSize = 0,
  }) => Completer<CachedContent>().future;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
