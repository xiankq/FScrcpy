import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:fscrcpy/core/lifecycle/app_session_provider.dart';
import 'package:fscrcpy/core/lifecycle/state_subscription.dart';

part 'state_subscription_provider.g.dart';

@Riverpod(keepAlive: true)
StateSubscription stateSubscription(Ref ref) {
  final session = StateSubscription(ref.watch(appSessionProvider));
  ref.onDispose(session.dispose);
  return session;
}
