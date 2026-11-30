import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:fscrcpy/core/platform/platform_window_host.dart';

final platformWindowHostProvider = Provider<PlatformWindowHost>(
  (ref) => const PlatformWindowHost(),
);
