import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

/// 双栏窗口右侧的设备内容。文件、相册、通知等任务页在这一栏里打开和返回，
/// 左侧的设备列表一直在。
class DevicePane extends StatelessWidget {
  const DevicePane({
    super.key,
    required this.router,
    required this.showManagement,
  });

  /// 由这一栏持有，移除时释放。
  final GoRouter router;

  /// 设备管理按钮放在这一栏的页头；系统竖栏已经放了时不重复。
  final bool showManagement;

  static DevicePane? maybeOf(BuildContext context) =>
      context.findAncestorWidgetOfExactType<DevicePane>();

  @override
  Widget build(BuildContext context) => _PaneRouter(router: router);
}

class _PaneRouter extends StatefulWidget {
  const _PaneRouter({required this.router});
  final GoRouter router;

  @override
  State<_PaneRouter> createState() => _PaneRouterState();
}

class _PaneRouterState extends State<_PaneRouter> {
  ChildBackButtonDispatcher? _back;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // 系统返回先在这一栏里退一页，退到工作台后才交给外层。
    final parent = Router.maybeOf(context)?.backButtonDispatcher;
    if (_back == null && parent != null) {
      _back = parent.createChildBackButtonDispatcher()..takePriority();
    }
  }

  @override
  void dispose() {
    // 切换设备时旧内容还要淡出，路由跟着这一栏一起结束。
    widget.router.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Router<Object>(
    routeInformationProvider: widget.router.routeInformationProvider,
    routeInformationParser: widget.router.routeInformationParser,
    routerDelegate: widget.router.routerDelegate,
    backButtonDispatcher: _back,
  );
}
