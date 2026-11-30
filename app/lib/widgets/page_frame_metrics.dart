import 'package:material_ui/material_ui.dart';
import 'package:scrcpy_connect/widgets/adaptive_window.dart';

/// 可用高度低于此值时页头收成一行、根页标题改用 `title3`。
const _compactHeight = 400.0;

/// 页头排版用到的视图量。键盘开合、安全区底边变化逐帧改变 MediaQuery，
/// 而页头只关心这里的几项；只有它们真的变了，[PageFrameMetricsScope] 下面的页头才重建。
@immutable
class PageFrameMetrics {
  const PageFrameMetrics({
    required this.safeTop,
    required this.safeLeft,
    required this.safeRight,
    required this.compactBox,
    required this.compactView,
    required this.workspaceWindow,
  });

  /// 安全区的上、左、右边；底边随键盘变化，页头不使用。
  final double safeTop, safeLeft, safeRight;

  /// 页面自身高度扣掉键盘后低于 400：标题只排一行。
  final bool compactBox;

  /// 整个视图高度扣掉键盘后低于 400：根页标题不用大号。
  final bool compactView;

  /// 当前窗口形态使用工作区页头（`WindowEnvironment.usesWorkspaceToolbar`）。
  final bool workspaceWindow;

  static PageFrameMetrics of(BuildContext context) => context
      .dependOnInheritedWidgetOfExactType<_PageFrameMetricsData>()!
      .metrics;

  @override
  bool operator ==(Object other) =>
      other is PageFrameMetrics &&
      other.safeTop == safeTop &&
      other.safeLeft == safeLeft &&
      other.safeRight == safeRight &&
      other.compactBox == compactBox &&
      other.compactView == compactView &&
      other.workspaceWindow == workspaceWindow;

  @override
  int get hashCode => Object.hash(
    safeTop,
    safeLeft,
    safeRight,
    compactBox,
    compactView,
    workspaceWindow,
  );
}

/// 读取 MediaQuery 的只有这一层；它随键盘逐帧重建，但 [child] 是同一个实例，
/// 只在 [PageFrameMetrics] 变化时通知。
class PageFrameMetricsScope extends StatelessWidget {
  const PageFrameMetricsScope({
    super.key,
    required this.boxHeight,
    required this.child,
  });

  /// 页面拿到的最大高度。
  final double boxHeight;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final safe = MediaQuery.paddingOf(context);
    final keyboard = MediaQuery.viewInsetsOf(context).bottom;
    return _PageFrameMetricsData(
      metrics: PageFrameMetrics(
        safeTop: safe.top,
        safeLeft: safe.left,
        safeRight: safe.right,
        compactBox: boxHeight - keyboard < _compactHeight,
        compactView:
            MediaQuery.sizeOf(context).height - keyboard < _compactHeight,
        workspaceWindow: windowEnvironmentOf(context).usesWorkspaceToolbar,
      ),
      child: child,
    );
  }
}

class _PageFrameMetricsData extends InheritedWidget {
  const _PageFrameMetricsData({required this.metrics, required super.child});

  final PageFrameMetrics metrics;

  @override
  bool updateShouldNotify(_PageFrameMetricsData oldWidget) =>
      metrics != oldWidget.metrics;
}

/// 页头标题的排版高度。输入不变时直接返回上次结果，不重复排版。
final class PageTitleHeight {
  ({
    String text,
    TextStyle style,
    TextDirection direction,
    TextScaler scaler,
    int maxLines,
    double maxWidth,
  })?
  _input;
  double _height = 0;

  double measure({
    required String text,
    required TextStyle style,
    required TextDirection direction,
    required TextScaler scaler,
    required int maxLines,
    required double maxWidth,
  }) {
    final input = (
      text: text,
      style: style,
      direction: direction,
      scaler: scaler,
      maxLines: maxLines,
      maxWidth: maxWidth,
    );
    if (input == _input) return _height;
    final painter = TextPainter(
      text: TextSpan(text: text, style: style),
      textDirection: direction,
      textScaler: scaler,
      maxLines: maxLines,
    );
    try {
      painter.layout(maxWidth: maxWidth);
      _height = painter.height;
    } finally {
      painter.dispose();
    }
    _input = input;
    return _height;
  }
}
