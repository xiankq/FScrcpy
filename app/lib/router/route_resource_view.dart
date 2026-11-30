import 'package:fscrcpy/core/devices/device_readiness_provider.dart';
import 'package:fscrcpy/widgets/content_arrival.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:fscrcpy/core/errors/failure_message.dart';
import 'package:fscrcpy/pages/route_error/route_error_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:fscrcpy/styles/locale.dart';

/// 主题或事件重建时保留同一次查询及其页面。
/// 给了 [deviceId] 时，读取失败后设备重新就绪会自动重读一次（例如断线期间打开的预览）。
class RouteResourceView<T extends Object> extends ConsumerStatefulWidget {
  const RouteResourceView({
    super.key,
    required this.identity,
    required this.load,
    required this.builder,
    this.preserveContent = false,
    this.deviceId,
  });
  final String identity;
  final String? deviceId;
  final bool preserveContent;
  final Future<T> Function() load;
  final Widget Function(BuildContext, T) builder;
  @override
  ConsumerState<RouteResourceView<T>> createState() =>
      _RouteResourceViewState<T>();
}

class _RouteResourceViewState<T extends Object>
    extends ConsumerState<RouteResourceView<T>> {
  late Future<T> resource = widget.load();
  Widget? content;
  bool failed = false;
  @override
  void didUpdateWidget(RouteResourceView<T> oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.identity != widget.identity) {
      resource = widget.load();
      content = null;
    }
  }

  @override
  Widget build(BuildContext context) {
    if (widget.deviceId case final id?) {
      ref.listen(deviceReadinessProvider(id), (previous, next) {
        if (failed && previous?.ready != true && next.ready) {
          setState(() {
            resource = widget.load();
          });
        }
      });
    }
    return FutureBuilder<T>(
      key: ValueKey(widget.identity),
      future: resource,
      builder: (context, snapshot) {
        final waiting = !snapshot.hasData && !snapshot.hasError;
        failed = snapshot.hasError;
        final Widget child;

        if (snapshot.hasError) {
          child = RouteErrorPage(
            message: failureMessage(
              snapshot.error,
              fallback: context.l10n.routerPageOpenFailed,
            ),
            onRetry: () => setState(() {
              resource = widget.load();
            }),
          );
        } else if (waiting) {
          child = const Scaffold(
            body: SafeArea(
              child: Center(child: CircularProgressIndicator.adaptive()),
            ),
          );
        } else if (widget.preserveContent) {
          // 路由刷新可能重新解析 extra；已附着画面保留原打开决定，并继续拥有会话。
          child = content ??= widget.builder(context, snapshot.data!);
        } else {
          child = widget.builder(context, snapshot.data!);
        }
        return ContentArrival(
          state: snapshot.connectionState,
          waiting: waiting,
          child: child,
        );
      },
    );
  }
}
