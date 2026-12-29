// ignore_for_file: implementation_imports, invalid_use_of_internal_member

import 'dart:ui' show FlutterView;

import 'package:flutter/src/foundation/_features.dart' show isWindowingEnabled;
import 'package:flutter/src/widgets/_window.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fscrcpy/router/desktop_remote_window.dart';

void main() {
  late DesktopRemoteWindow window;
  late _Host host;

  setUp(() {
    final binding = TestWidgetsFlutterBinding.instance;
    final enabled = isWindowingEnabled;
    enableDesktopRemoteWindows();
    final owner = binding.windowingOwner;
    final display = binding.platformDispatcher.implicitView!.display;
    display.size = const Size(1440, 900);
    display.devicePixelRatio = 1;
    host = _Host(binding.platformDispatcher.implicitView!);
    binding.windowingOwner = host;
    window = DesktopRemoteWindow(
      48,
      title: '手机屏幕',
      screenSize: const Size(1080, 2400),
      close: () {},
      destroyed: () {},
    );
    addTearDown(() {
      window.dispose();
      display.reset();
      binding.windowingOwner = owner;
      isWindowingEnabled = enabled;
    });
  });

  testWidgets('系统正在处理拖边时，窗口不会被应用再次改大或拉出屏幕', (tester) async {
    final height = host.contentSize.height;
    for (final width in [360.0, 420.0, 480.0]) {
      host.resize(Size(width, height));
      await tester.pump();
      expect(host.contentSize, Size(width, height));
    }
  });

  testWidgets('GTK 未执行比例约束时，拖边停稳后按最后一次宽度等比调整并限制在屏幕内', (tester) async {
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    Future<void> drag(double width) async {
      final size = Size(width, host.contentSize.height);
      host.resize(size);
      tester.view.physicalSize = size;
      window.didChangeMetrics();
      await tester.pump(const Duration(milliseconds: 100));
      expect(host.contentSize, size);
    }

    await drag(240);
    await drag(225);
    await tester.pump(const Duration(milliseconds: 300));
    expect(host.contentSize, const Size(225, 548));

    await drag(480);
    await tester.pump(const Duration(milliseconds: 300));
    final size = host.contentSize;
    expect(size.height, lessThanOrEqualTo(900));
    expect(size.width / (size.height - 48), closeTo(.45, .001));
  });

  testWidgets('带导航栏的窗口缩放后能恢复首次打开的大小', (tester) async {
    final initial = host.contentSize;
    window.zoom(1);
    expect(host.contentSize.height, greaterThan(initial.height));
    window.zoom(0);
    expect(host.contentSize, initial);
  });

  testWidgets('手动拖小窗口后，缩小快捷键不会反过来放大窗口', (tester) async {
    const small = Size(135, 348);
    host.resize(small);
    window.zoom(-1);
    expect(host.contentSize.height, lessThanOrEqualTo(small.height));
  });

  testWidgets('手机旋转、收起导航栏后缩放沿用新的画面比例', (tester) async {
    const landscape = Size(2400, 1080);
    final extent = host.contentSize.height - 48;
    window.updateScreenGeometry(landscape, 48);
    expect(host.contentSize.width, extent);
    expect(host.contentSize.height, closeTo(extent * .45 + 48, .001));
    window.updateScreenGeometry(landscape, 0);
    window.zoom(1);
    expect(host.contentSize.width, greaterThan(extent));
    expect(host.contentSize.aspectRatio, closeTo(landscape.aspectRatio, .001));
  });
}

class _Host extends ChangeNotifier implements WindowingOwner, WindowController {
  _Host(this.rootView);

  @override
  final FlutterView rootView;

  @override
  late Size contentSize;

  @override
  WindowController createWindowController({
    required WindowControllerDelegate delegate,
    Size? size,
    BoxConstraints? constraints,
    required bool resizable,
    String? title,
  }) {
    contentSize = size!;
    return this;
  }

  void resize(Size size) {
    contentSize = size;
    notifyListeners();
  }

  @override
  void setSize(Size size) => resize(size);

  @override
  bool get isDestroyed => false;
  @override
  bool get isMinimized => false;
  @override
  bool get isMaximized => false;
  @override
  bool get isFullscreen => false;
  @override
  void destroy() {}
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
