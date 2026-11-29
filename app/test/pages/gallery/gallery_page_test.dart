import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:scrcpy_connect/core/devices/models/device_snapshot.dart';
import 'package:scrcpy_connect/core/errors/request_failure.dart';
import 'package:scrcpy_connect/core/files/models/file_catalog_entry.dart';
import 'package:scrcpy_connect/core/gallery/gallery_library.dart';
import 'package:scrcpy_connect/core/gallery/gallery_library_provider.dart';
import 'package:scrcpy_connect/core/recovery/recovery_state_notifier.dart';
import 'package:scrcpy_connect/pages/gallery/gallery_page.dart';
import 'package:scrcpy_connect/pages/gallery/widgets/gallery_media_tile.dart';
import 'package:scrcpy_connect/styles/theme.dart';

import '../../support/fixed_state.dart';

const _device = DeviceSnapshot(id: 'phone', guid: 'guid');

void main() {
  Future<GlobalKey<NavigatorState>> pumpApp(
    WidgetTester tester,
    _Library library,
  ) async {
    final navigator = GlobalKey<NavigatorState>();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          galleryLibraryProvider.overrideWithValue(library),
          recoveryStateProvider.overrideWith(FixedRecovery.new),
        ],
        child: MaterialApp(
          theme: ConnectTokens.theme(Brightness.light),
          navigatorKey: navigator,
          home: const Scaffold(),
        ),
      ),
    );
    return navigator;
  }

  Future<void> openGallery(
    WidgetTester tester,
    GlobalKey<NavigatorState> navigator,
  ) async {
    navigator.currentState!.push<void>(
      MaterialPageRoute(builder: (_) => const GalleryPage(device: _device)),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
  }

  Finder tile(String name) => find.byWidgetPredicate(
    (widget) => widget is GalleryMediaTile && widget.file.name == name,
  );

  testWidgets('进入相册直接显示照片宫格，不出现检查进度或检查范围', (tester) async {
    final library = _Library();
    final navigator = await pumpApp(tester, library);

    await openGallery(tester, navigator);
    library.reads.single.add([_photo('first.jpg')]);
    await tester.pump();
    expect(tile('first.jpg'), findsOneWidget);

    await library.reads.single.close();
    await tester.pumpAndSettle();
    expect(find.text('1 张照片'), findsOneWidget);
    for (final text in ['正在检查', '检查范围', '检查结果', '继续处理', '停止检查']) {
      expect(find.textContaining(text), findsNothing, reason: text);
    }
  });

  testWidgets('读不到相册时说明原因并可重试，重试后为空时显示空相册', (tester) async {
    final library = _Library();
    final navigator = await pumpApp(tester, library);

    await openGallery(tester, navigator);
    library.reads.single.addError(
      const RequestFailure('disconnected', 'transport closed'),
    );
    await tester.pumpAndSettle();
    expect(find.text('无法读取手机相册'), findsOneWidget);
    expect(find.text('没有照片或视频'), findsNothing);

    await tester.tap(find.text('重试'));
    await tester.pump();
    await library.reads.last.close();
    await tester.pumpAndSettle();
    expect(library.reads, hasLength(2));
    expect(find.text('没有照片或视频'), findsOneWidget);
    expect(find.text('无法读取手机相册'), findsNothing);
  });

  testWidgets('重进相册先显示上次的照片，后台读完再换成最新内容', (tester) async {
    final library = _Library();
    final navigator = await pumpApp(tester, library);
    await openGallery(tester, navigator);
    library.reads.single.add([_photo('old.jpg')]);
    await library.reads.single.close();
    await tester.pumpAndSettle();
    navigator.currentState!.pop();
    await tester.pumpAndSettle();

    await openGallery(tester, navigator);
    expect(tile('old.jpg'), findsOneWidget);
    expect(library.reads, hasLength(2));

    library.reads.last.add([_photo('new.jpg'), _photo('old.jpg')]);
    await tester.pump();
    expect(tile('new.jpg'), findsNothing);
    await library.reads.last.close();
    await tester.pumpAndSettle();
    expect(tile('new.jpg'), findsOneWidget);
  });
}

FileCatalogEntry _photo(String name) => FileCatalogEntry(
  name: name,
  path: '/sdcard/DCIM/$name',
  // 不加载缩略图，避免测试依赖缩略图队列。
  canOpen: false,
  mime: 'image/jpeg',
  modified: DateTime(2026, 11, 19, 12).millisecondsSinceEpoch ~/ 1000,
);

class _Library implements GalleryLibrary {
  final reads = <StreamController<List<FileCatalogEntry>>>[];

  @override
  Stream<List<FileCatalogEntry>> readMedia(String deviceId) {
    final read = StreamController<List<FileCatalogEntry>>();
    reads.add(read);
    return read.stream;
  }
}
