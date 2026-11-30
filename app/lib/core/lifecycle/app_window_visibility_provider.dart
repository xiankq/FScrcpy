import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:fscrcpy/core/lifecycle/app_window_visibility.dart';

export 'package:fscrcpy/core/lifecycle/app_window_visibility.dart';

final appWindowVisibilityProvider = Provider<AppWindowVisibility>(
  (ref) => throw StateError('应用作用域须由启动入口提供。'),
);
