import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:fscrcpy/core/platform/app_release.dart';
import 'package:fscrcpy/core/settings/preferences_notifier.dart';

final appUpdateReaderProvider = Provider<Future<List<AppRelease>> Function()?>((
  ref,
) {
  const feed = String.fromEnvironment('APP_UPDATE_FEED');
  if (feed.isEmpty) return null;
  final includePreviews = ref.watch(
    preferencesProvider.select((state) => state.values.previewUpdates),
  );
  return () =>
      readAppReleases(Uri.parse(feed), includePreviews: includePreviews);
});
