import 'dart:io';

import 'package:fscrcpy/core/platform/app_release.dart';
import 'package:fscrcpy/core/settings/preferences_notifier.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';

import 'app_update_installer.dart';
import 'app_update_target.dart';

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

final updateInstallerProvider =
    Provider<Future<AppInstallResult> Function(File, AppUpdateTarget)>(
      (ref) => installAppUpdate,
    );

/// 清单读取失败时仍能从已配置的 GitHub 仓库进入发布列表。
final appReleasePageProvider = Provider<Uri?>((ref) {
  const feed = String.fromEnvironment('APP_UPDATE_FEED');
  final url = Uri.tryParse(feed);
  if (url == null || url.host != 'github.com' || url.pathSegments.length < 2) {
    return null;
  }
  return Uri.https(
    'github.com',
    '/${url.pathSegments.take(2).join("/")}/releases',
  );
});
