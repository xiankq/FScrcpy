// Flutter 3.50 desktop windowing is experimental. Keep its imports here.
// ignore_for_file: implementation_imports, invalid_use_of_internal_member

import 'dart:async';
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' show ViewFocusEvent, ViewFocusState;

import 'package:flutter/rendering.dart' show PipelineOwner, RenderView;
import 'package:flutter/src/foundation/_features.dart' show isWindowingEnabled;
import 'package:flutter/src/widgets/_window.dart';
import 'package:material_ui/material_ui.dart';
import 'package:fscrcpy/styles/locale.dart';
import 'package:fscrcpy/core/platform/window_environment.dart';
import 'package:fscrcpy/router/desktop_window_level.dart';
import 'package:fscrcpy/widgets/desktop_window_frame.dart';
import 'package:fscrcpy/widgets/file_drop.dart';
import 'package:fscrcpy/widgets/window_environment_scope.dart';

/// Enable the single-engine desktop views while keeping the runner's main view.
void enableDesktopRemoteWindows() {
  if (Platform.isLinux || Platform.isWindows || Platform.isMacOS) {
    isWindowingEnabled = true;
  }
}

final class DesktopRemoteWindow
    with WindowControllerDelegate, WidgetsBindingObserver {
  // Flutter 3.50 的 macOS 嵌入层把所有窗口的读屏树都交给主窗口，子窗口的节点会被拒收
  // 并刷错误日志。macOS 上子窗口不提供读屏树，主窗口的读屏不受影响。
  static const _maxScreenShare = .75;

  static bool get sharesAccessibilityTree => Platform.isMacOS;

  DesktopRemoteWindow(
    this._navigationHeight, {
    required String title,
    required this.close,
    required this.destroyed,
    required Size? screenSize,
    int? extent,
    this.extentChanged,
  }) : _aspectRatio = screenSize?.aspectRatio {
    final portrait = _initialBounds(
      extent == null
          ? const Size(460, 780)
          : Size(extent.toDouble(), extent + _navigationHeight),
      share: extent == null ? _maxScreenShare : 1,
    );
    final aspect = _aspectRatio;
    final size = aspect == null
        ? portrait
        : _fitScreen(
            aspect >= 1 && extent == null ? portrait.flipped : portrait,
          );
    controller = WindowController(
      size: size,
      constraints: aspect == null
          ? const BoxConstraints(minWidth: 320, minHeight: 320)
          : null,
      title: title,
      delegate: this,
    );
    if (aspect != null) _watchRatio(size);
    controller.addListener(_watchExtent);
    if (windowHandle(controller) case final handle?) {
      _detachDrops = FileDrops.attach(handle, controller.rootView.viewId);
    }
  }

  void _watchRatio(Size size) {
    _lastSize = size;
    if (Platform.isLinux) {
      // GTK's configure signal can precede the Flutter view allocation.
      WidgetsBinding.instance.addObserver(this);
    } else {
      controller.addListener(_keepScreenRatio);
    }
  }

  late final WindowController controller;
  final VoidCallback close;
  final VoidCallback destroyed;

  /// 用户改了窗口大小后交付新的长边（不含导航栏），下次打开沿用。
  final void Function(int extent)? extentChanged;
  double? _aspectRatio;
  // The navigation bar occupies a separate strip below the phone image.
  double _navigationHeight;
  Size? _lastSize;
  Timer? _linuxResize;
  Timer? _extentSettled;
  int? _extent;
  VoidCallback? _detachDrops;
  final onTop = ValueNotifier(false);

  void setOnTop(bool value) {
    if (controller.isDestroyed) return;
    setWindowOnTop(controller, value);
    onTop.value = value;
  }

  static const _zoomStep = 1.15;
  static const _minimumExtent = 360.0;

  /// 按画面比例放大（1）、缩小（-1），或恢复首次打开时的大小（0）。
  void zoom(int direction) {
    final aspect = _aspectRatio;
    if (aspect == null || !_canResize) return;
    final view = controller.rootView;
    final available = view.display.size / view.display.devicePixelRatio;
    final size = controller.contentSize;
    final current = math.max(size.width, size.height - _navigationHeight);
    final target = switch (direction) {
      0 => _initialBounds(const Size(460, 780)).longestSide,
      > 0 => current * _zoomStep,
      _ => current / _zoomStep,
    };
    final extent = math.max(_minimumExtent, target);
    controller.setSize(
      _fitScreen(
        Size(
          math.min(extent, available.width),
          math.min(extent + _navigationHeight, available.height),
        ),
      ),
    );
  }

  void _watchExtent() {
    if (!_canResize) return;
    final size = controller.contentSize;
    final extent = math
        .max(size.width, size.height - _navigationHeight)
        .round();
    if (extent == _extent) return;
    final first = _extent == null;
    _extent = extent;
    if (first) return;
    _extentSettled?.cancel();
    _extentSettled = Timer(
      const Duration(milliseconds: 600),
      () => extentChanged?.call(extent),
    );
  }

  bool get focused => !controller.isDestroyed && controller.isActivated;

  void activate() {
    if (controller.isMinimized) controller.setMinimized(false);
    controller.activate();
  }

  /// 新窗口不能指定位置，系统会把它错开摆放；窗口最多占主窗口所在屏幕的 3/4，
  /// 免得下沿压到任务栏或伸出屏幕。
  static Size _initialBounds(Size preferred, {double share = _maxScreenShare}) {
    final dispatcher = WidgetsBinding.instance.platformDispatcher;
    final view = dispatcher.implicitView ?? dispatcher.views.firstOrNull;
    if (view == null) return preferred;
    final display = view.display.size / view.display.devicePixelRatio;
    final limit = math.min(display.width, display.height) * share;
    if (limit <= 0) return preferred;
    return Size(
      math.min(preferred.width, limit),
      math.min(preferred.height, limit),
    );
  }

  Size _fitScreen(Size bounds) {
    final aspect = _aspectRatio!;
    final width = math.min(
      bounds.width,
      (bounds.height - _navigationHeight) * aspect,
    );
    return Size(width, width / aspect + _navigationHeight);
  }

  bool get _canResize =>
      !controller.isDestroyed &&
      !controller.isMinimized &&
      !controller.isMaximized &&
      !controller.isFullscreen;

  void updateScreenGeometry(Size screenSize, double navigationHeight) {
    final previous = _aspectRatio;
    final aspect = screenSize.aspectRatio;
    if (previous == null) {
      // 打开时没读到屏幕尺寸：首帧到达后按画面比例设定窗口，之后保持比例。
      _aspectRatio = aspect;
      _navigationHeight = navigationHeight;
      if (!_canResize) return;
      final size = controller.contentSize;
      final fitted = _fitScreen(
        aspect >= 1 && size.height > size.width + navigationHeight
            ? size.flipped
            : size,
      );
      controller.setSize(fitted);
      _watchRatio(fitted);
      return;
    }
    if ((previous - aspect).abs() < .001 &&
        _navigationHeight == navigationHeight) {
      return;
    }
    _aspectRatio = aspect;
    final previousNavigationHeight = _navigationHeight;
    _navigationHeight = navigationHeight;
    if (!_canResize) return;
    final size = controller.contentSize;
    final view = controller.rootView;
    final available = view.display.size / view.display.devicePixelRatio;
    final longest = math.max(
      size.width,
      size.height - previousNavigationHeight,
    );
    controller.setSize(
      _fitScreen(
        Size(
          math.min(longest, available.width),
          math.min(longest + navigationHeight, available.height),
        ),
      ),
    );
  }

  void _keepScreenRatio() {
    if (!_canResize) return;
    final view = controller.rootView;
    final size = Platform.isLinux
        ? view.physicalSize / view.devicePixelRatio
        : controller.contentSize;
    final old = _lastSize;
    if (size == old) return;
    _lastSize = size;
    final aspect = _aspectRatio!;
    final contentHeight = size.height - _navigationHeight;
    if (contentHeight <= 0 ||
        (size.width - contentHeight * aspect).abs() <= math.max(1, aspect)) {
      return;
    }
    final widthChangedMore =
        old == null ||
        (size.width - old.width).abs() >
            (size.height - old.height).abs() * aspect;
    final corrected = widthChangedMore
        ? Size(size.width, size.width / aspect + _navigationHeight)
        : Size(contentHeight * aspect, size.height);
    scheduleMicrotask(() {
      if (_canResize && controller.contentSize == size) {
        controller.setSize(corrected);
      }
    });
  }

  @override
  void didChangeMetrics() {
    _linuxResize?.cancel();
    // Let GTK finish allocating the view before requesting the corrected size.
    _linuxResize = Timer(const Duration(milliseconds: 250), _keepScreenRatio);
  }

  void setTitle(String title) {
    if (!controller.isDestroyed && controller.title != title) {
      controller.setTitle(title);
    }
  }

  void dispose() {
    if (Platform.isLinux && _aspectRatio != null) {
      WidgetsBinding.instance.removeObserver(this);
      _linuxResize?.cancel();
    }
    _extentSettled?.cancel();
    _detachDrops?.call();
    onTop.dispose();
    controller.destroy();
    controller.dispose();
  }

  @override
  void onWindowCloseRequested(WindowController controller) => close();

  @override
  void onWindowDestroyed() => destroyed();
}

class DesktopRemoteWindowView extends StatefulWidget {
  const DesktopRemoteWindowView({
    super.key,
    required this.window,
    required this.builder,
  });

  final DesktopRemoteWindow window;
  final Widget Function({required bool visible, required bool focused}) builder;

  @override
  State<DesktopRemoteWindowView> createState() =>
      _DesktopRemoteWindowViewState();
}

class _DesktopRemoteWindowViewState extends State<DesktopRemoteWindowView>
    with WidgetsBindingObserver {
  bool? _focused;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeViewFocus(ViewFocusEvent event) {
    final viewId = widget.window.controller.rootView.viewId;
    final focused = event.state == ViewFocusState.focused;
    if (focused || viewId == event.viewId) {
      setState(() => _focused = focused && viewId == event.viewId);
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final controller = widget.window.controller;
    if (controller.isDestroyed) return const ViewCollection(views: []);
    final theme = Theme.of(context);
    // 子窗口沿用主窗口已确定的语言。
    final locale = Localizations.localeOf(context);
    final content = ExcludeSemantics(
      excluding: DesktopRemoteWindow.sharesAccessibilityTree,
      child: ListenableBuilder(
        listenable: controller,
        builder: (context, child) {
          final visible = !controller.isDestroyed && !controller.isMinimized;
          final focused = visible && (_focused ?? controller.isActivated);
          return MaterialApp(
            locale: locale,
            supportedLocales: appSupportedLocales,
            localizationsDelegates: appLocalizationsDelegates,
            debugShowCheckedModeBanner: false,
            theme: theme,
            builder: (context, _) => DesktopWindowInsets(
              left: 0,
              right: 0,
              top: 0,
              child: FlutterWindowEnvironment(
                mode: !controller.isDestroyed && controller.isFullscreen
                    ? WindowMode.fullScreen
                    : WindowMode.freeform,
                child: widget.builder(visible: visible, focused: focused),
              ),
            ),
          );
        },
      ),
    );
    if (!DesktopRemoteWindow.sharesAccessibilityTree) {
      return Window(controller: controller, child: content);
    }
    return WindowScope(
      controller: controller,
      child: _MacRemoteView(controller: controller, child: content),
    );
  }
}

/// Flutter 3.50 的 macOS 桥把多个视图的根节点都当成主窗口根节点。
/// ExcludeSemantics 仍提交空根，断线关窗时会造成主窗口重挂节点崩溃。
/// 只在子视图销毁更新，主窗口仍由标准 View 提交完整读屏树。
class _MacRemoteView extends StatefulWidget {
  const _MacRemoteView({required this.controller, required this.child});
  final WindowController controller;
  final Widget child;
  @override
  State<_MacRemoteView> createState() => _MacRemoteViewState();
}

class _MacRemoteViewState extends State<_MacRemoteView> {
  late final _view = RenderView(view: widget.controller.rootView);
  late final _owner = PipelineOwner(
    onSemanticsOwnerCreated: () {
      if (_view.attached) _view.scheduleInitialSemantics();
    },
    onSemanticsOwnerDisposed: _view.clearSemantics,
    onSemanticsUpdate: (update) => update.dispose(),
  );

  @override
  void dispose() {
    _owner.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => View(
    view: widget.controller.rootView,
    // Flutter 3.50 尚未提供其他逐视图配置语义回调的接口。
    // ignore: deprecated_member_use
    deprecatedDoNotUseWillBeRemovedWithoutNoticePipelineOwner: _owner,
    // ignore: deprecated_member_use
    deprecatedDoNotUseWillBeRemovedWithoutNoticeRenderView: _view,
    child: widget.child,
  );
}
