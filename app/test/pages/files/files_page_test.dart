import 'dart:async';
import 'dart:io';

import 'package:flutter/gestures.dart' show kSecondaryButton;
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:go_router/go_router.dart';
import 'package:fscrcpy/core/files/file_search.dart';
import 'package:fscrcpy/pages/files/search/file_search_page.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart' as liquid;
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:fscrcpy/core/devices/device_list_notifier.dart';
import 'package:fscrcpy/core/devices/device_readiness_provider.dart';
import 'package:fscrcpy/core/devices/models/device_snapshot.dart';
import 'package:fscrcpy/core/files/file_cancellation.dart';
import 'package:fscrcpy/core/files/file_capabilities_provider.dart';
import 'package:fscrcpy/core/files/file_changes_provider.dart';
import 'package:fscrcpy/core/files/file_directories.dart';
import 'package:fscrcpy/core/files/file_mutations.dart';
import 'package:fscrcpy/core/files/file_transfers.dart';
import 'package:fscrcpy/core/files/models/file_catalog_entry.dart';
import 'package:fscrcpy/core/recovery/recovery_state_notifier.dart';
import 'package:fscrcpy/core/settings/models/preferences.dart';
import 'package:fscrcpy/core/settings/preferences_notifier.dart';
import 'package:fscrcpy/pages/files/files_page.dart';
import 'package:fscrcpy/styles/theme.dart';
import 'package:fscrcpy/styles/generated/design_tokens.g.dart';
import 'package:fscrcpy/widgets/overlays.dart';

import '../../support/fixed_state.dart';

const _device = DeviceSnapshot(id: 'phone', name: '测试手机');

void main() {
  testWidgets('文件首页从页头进入搜索，自动聚焦，返回后保留原目录', (tester) async {
    final router = GoRouter(
      initialLocation: '/files',
      routes: [
        GoRoute(
          path: '/files',
          builder: (_, _) => const FilesPage(device: _device),
        ),
        GoRoute(
          path: '/devices/:deviceId/file-search',
          builder: (_, _) => const FileSearchPage(device: _device),
        ),
      ],
    );
    addTearDown(router.dispose);
    final directories = _Directories({
      '/sdcard': [_folder('/sdcard/相机')],
    });
    await _showFiles(tester, directories, router: router);
    expect(find.byType(EditableText), findsNothing);
    await tester.tap(find.byIcon(AppIcons.search).hitTestable());
    await tester.pumpAndSettle();
    final field = find.byKey(const ValueKey('page-search-field'));
    final editable = find.descendant(
      of: field,
      matching: find.byType(EditableText),
    );
    expect(tester.widget<EditableText>(editable).focusNode.hasFocus, isTrue);
    expect(tester.testTextInput.isVisible, isTrue);
    await tester.tap(find.byTooltip('关闭搜索'));
    await tester.pumpAndSettle();
    expect(find.text('相机'), findsOneWidget);
    expect(directories.reads, ['/sdcard']);

    for (final (label, option) in [('更多', '新建文件夹'), ('视图与排序', '名称')]) {
      await tester.tap(find.text(label));
      await tester.pumpAndSettle();
      final panel = find.ancestor(
        of: find.text(label),
        matching: find.byType(liquid.GlassPopover),
      );
      expect(panel, findsOneWidget);
      expect(
        tester.widget<liquid.GlassPopover>(panel).alignment,
        liquid.GlassMenuAlignment.bottomCenter,
      );
      expect(find.text(option).hitTestable(), findsOneWidget);
      await tester.tapAt(const Offset(32, 54));
      await tester.pumpAndSettle();
    }
  });

  testWidgets('从多级子目录返回时复用父目录列表和滚动位置', (tester) async {
    final directories = _Directories({
      '/sdcard': [_folder('/sdcard/相机')],
      '/sdcard/相机': [
        for (var index = 0; index < 35; index++)
          _folder('/sdcard/相机/folder${index.toString().padLeft(2, '0')}'),
        _folder('/sdcard/相机/相册'),
      ],
      '/sdcard/相机/相册': [_folder('/sdcard/相机/相册/子目录')],
      '/sdcard/相机/相册/子目录': [
        const FileCatalogEntry(
          name: 'photo.jpg',
          path: '/sdcard/相机/相册/子目录/photo.jpg',
        ),
      ],
    });
    await _showFiles(tester, directories);
    await tester.tap(find.text('相机'));
    await tester.pumpAndSettle();

    final scrollable = find
        .descendant(
          of: find.byType(CustomScrollView),
          matching: find.byType(Scrollable),
        )
        .first;
    await tester.scrollUntilVisible(
      find.text('相册'),
      320,
      scrollable: scrollable,
    );
    await tester.pumpAndSettle();
    double scrollOffset() =>
        tester.state<ScrollableState>(scrollable).position.pixels;
    final before = scrollOffset();
    expect(before, greaterThan(0));

    await tester.tap(find.text('相册').hitTestable());
    await tester.pumpAndSettle();
    await tester.tap(find.text('子目录').hitTestable());
    await tester.pumpAndSettle();
    expect(find.text('photo.jpg').hitTestable(), findsOneWidget);

    for (final label in ['子目录', '相册', '相机']) {
      await tester.binding.handlePopRoute();
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.text(label).hitTestable(), findsOneWidget);
      if (label == '相册') expect(scrollOffset(), closeTo(before, 1));
    }
    expect(directories.reads, [
      '/sdcard',
      '/sdcard/相机',
      '/sdcard/相机/相册',
      '/sdcard/相机/相册/子目录',
    ]);
  });

  testWidgets('后台核验时显示旧目录，新结果原位合并到现有列表', (tester) async {
    const retained = FileCatalogEntry(
      name: 'retained.jpg',
      path: '/sdcard/retained.jpg',
    );
    const removed = FileCatalogEntry(
      name: 'zz-removed.jpg',
      path: '/sdcard/zz-removed.jpg',
    );
    final folder = _folder('/sdcard/相机');
    final directories = _Directories({
      '/sdcard': [folder, retained, removed],
      '/sdcard/相机': [],
    });
    final changes = StreamController<FileChange>.broadcast(sync: true);
    addTearDown(changes.close);
    await _showFiles(tester, directories, changes: changes.stream);
    final row = find.text('retained.jpg').hitTestable();
    final originalPosition = tester.getTopLeft(row);
    await tester.tap(find.text('相机'));
    await tester.pumpAndSettle();

    changes.add(
      const FileChange(
        FileChangeKind.directory,
        deviceId: 'phone',
        path: '/sdcard',
      ),
    );
    await tester.pump();
    await tester.binding.handlePopRoute();
    await tester.pump(const Duration(milliseconds: 200));

    expect(row, findsOneWidget);
    expect(find.text('zz-removed.jpg').hitTestable(), findsOneWidget);
    expect(tester.getTopLeft(row), originalPosition);
    final oldElement = tester.element(row);

    directories.pending['/sdcard']!.complete(
      FileDirectorySnapshot(
        deviceId: _device.id,
        path: '/sdcard',
        entries: [
          folder,
          retained,
          const FileCatalogEntry(name: 'new.jpg', path: '/sdcard/new.jpg'),
        ],
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('new.jpg').hitTestable(), findsOneWidget);
    expect(find.text('zz-removed.jpg'), findsNothing);
    expect(tester.element(row), same(oldElement));
    expect(tester.getTopLeft(row).dy, greaterThan(originalPosition.dy));
    expect(directories.reads, ['/sdcard', '/sdcard/相机', '/sdcard']);
  });

  testWidgets('右键条目直接列出能做的事，取回后留在原页并说明存到哪里', (tester) async {
    final downloads = Directory.systemTemp.createTempSync('fscrcpy-downloads');
    addTearDown(() => downloads.deleteSync(recursive: true));
    final transfers = _Transfers();
    final changes = StreamController<FileChange>.broadcast(sync: true);
    addTearDown(changes.close);
    await _showFiles(
      tester,
      _Directories({
        '/sdcard': [_file('a.txt'), _file('b.txt')],
      }),
      transfers: transfers,
      changes: changes.stream,
      preferences: Preferences(
        fileViewMode: .list,
        saveDirectory: downloads.path,
      ),
    );
    await tester.tap(find.text('a.txt'), buttons: kSecondaryButton);
    await tester.pumpAndSettle();
    for (final label in ['打开', '取回', '取回到…', '重命名', '选择', '删除']) {
      expect(
        find.widgetWithText(liquid.GlassContextMenuAction, label),
        findsOneWidget,
      );
    }
    await tester.tap(find.widgetWithText(liquid.GlassContextMenuAction, '取回'));
    // 目录检查走真实文件系统，要在测试时钟之外等它完成。
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 50)),
    );
    await tester.pumpAndSettle();
    final plan = transfers.plans.single;
    expect(plan.direction, FileTransferDirection.pull);
    expect(plan.conflict, FileTransferConflict.keepBoth, reason: '同名时不打断');
    expect(plan.items.single.destination, p.join(downloads.path, 'a.txt'));

    transfers.task = FileTransferSnapshot(
      id: 'task',
      batchId: 'batch',
      name: 'a.txt',
      status: .completed,
      destination: p.join(downloads.path, 'a.txt'),
    );
    changes.add(const FileChange(FileChangeKind.transfer));
    await tester.pumpAndSettle();
    expect(find.text('已保存到「${p.basename(downloads.path)}」'), findsOneWidget);
    expect(find.text('b.txt'), findsOneWidget);
    await tester.pump(const Duration(seconds: 10));
    await tester.pumpAndSettle();
  }, variant: TargetPlatformVariant.only(TargetPlatform.macOS));

  testWidgets('只用键盘就能连选、全选、退出选择和删除', (tester) async {
    await _showFiles(
      tester,
      _Directories({
        '/sdcard': [for (final name in 'abcd'.split('')) _file('$name.txt')],
      }),
    );
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    await tester.pump();
    await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
    await tester.pumpAndSettle();
    expect(find.text('已选择 3 项'), findsOneWidget);

    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(find.textContaining('已选择'), findsNothing);

    await tester.sendKeyDownEvent(LogicalKeyboardKey.metaLeft);
    await tester.sendKeyEvent(LogicalKeyboardKey.keyA);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.metaLeft);
    await tester.pumpAndSettle();
    expect(find.text('已选择 4 项'), findsOneWidget);

    await tester.sendKeyEvent(LogicalKeyboardKey.delete);
    await tester.pumpAndSettle();
    expect(find.byType(AppAlertDialog), findsOneWidget);
    expect(find.text('删除 4 项'), findsOneWidget);
    expect(find.textContaining('删除后无法在本机恢复。'), findsOneWidget);
    expect(find.textContaining('a.txt\nb.txt\nc.txt\n…'), findsOneWidget);
    await tester.tap(find.text('取消'));
    await tester.pumpAndSettle();
    expect(find.text('已选择 4 项'), findsOneWidget);
  }, variant: TargetPlatformVariant.only(TargetPlatform.macOS));

  testWidgets('长按后不抬手继续拖动，一路连选', (tester) async {
    await _showFiles(
      tester,
      _Directories({
        '/sdcard': [for (final name in 'abcd'.split('')) _file('$name.txt')],
      }),
    );
    final gesture = await tester.startGesture(
      tester.getCenter(find.text('b.txt')),
    );
    await tester.pump(const Duration(seconds: 1));
    await gesture.moveTo(tester.getCenter(find.text('d.txt')));
    await tester.pump();
    await gesture.up();
    await tester.pumpAndSettle();
    expect(find.text('已选择 3 项'), findsOneWidget);
  });
}

FileCatalogEntry _file(String name) =>
    FileCatalogEntry(name: name, path: '/sdcard/$name', mime: 'text/plain');

FileCatalogEntry _folder(String path) => FileCatalogEntry(
  name: path.split('/').last,
  path: path,
  kind: 'directory',
  isDirectory: true,
);

Future<void> _showFiles(
  WidgetTester tester,
  FileDirectories directories, {
  Stream<FileChange> changes = const Stream.empty(),
  GoRouter? router,
  FileTransfers? transfers,
  Preferences? preferences,
}) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        deviceListProvider.overrideWith(
          () => FixedDeviceList(devices: [_device]),
        ),
        deviceReadinessProvider(_device.id).overrideWith(
          (_) => const DeviceReadiness(
            connectionId: 'connection',
            status: DeviceConnectionStatus.connected,
          ),
        ),
        preferencesProvider.overrideWith(
          () =>
              FixedPreferences(preferences ?? Preferences(fileViewMode: .list)),
        ),
        recoveryStateProvider.overrideWith(FixedRecovery.new),
        fileChangesProvider.overrideWithValue(changes),
        fileDirectoriesProvider.overrideWithValue(directories),
        fileSearchSourceProvider.overrideWithValue(_UnusedSearch()),
        fileMutationsProvider.overrideWithValue(_Mutations()),
        fileTransfersProvider.overrideWithValue(transfers ?? _Transfers()),
      ],
      child: router == null
          ? MaterialApp(
              theme: ConnectTokens.theme(Brightness.light),
              home: const FilesPage(device: _device),
            )
          : MaterialApp.router(
              theme: ConnectTokens.theme(Brightness.light),
              routerConfig: router,
            ),
    ),
  );
  await tester.pumpAndSettle();
}

class _Directories implements FileDirectories {
  _Directories(this.entries);
  final Map<String, List<FileCatalogEntry>> entries;
  final reads = <String>[];
  final pending = <String, Completer<FileDirectorySnapshot>>{};

  @override
  Future<FileDirectorySnapshot> readDirectory(
    FileDirectoryTarget target, {
    FileCatalogFilter filter = .all,
    FileDirectorySort sort = .name,
    bool descending = false,
    int offset = 0,
    int limit = 10000,
    FileCancellation? cancellation,
  }) async {
    final path = target.path;
    final repeat = reads.contains(path);
    reads.add(path);
    if (repeat) return (pending[path] = Completer()).future;
    return FileDirectorySnapshot(
      deviceId: target.deviceId,
      path: path,
      entries: entries[path]!,
    );
  }
}

class _Mutations implements FileMutations {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Transfers implements FileTransfers {
  final plans = <FileTransferPlan>[];
  FileTransferSnapshot? task;

  @override
  Future<FileTransferSubmission> startTransfer(
    FileTransferPlan plan, {
    String? shareId,
  }) async {
    plans.add(plan);
    return const FileTransferSubmission(
      batchId: 'batch',
      transferId: 'task',
      itemCount: 1,
      status: .queued,
    );
  }

  @override
  Future<FileTransferCollection> readTransfers() async =>
      FileTransferCollection(transfers: [?task]);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _UnusedSearch implements FileSearch {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
