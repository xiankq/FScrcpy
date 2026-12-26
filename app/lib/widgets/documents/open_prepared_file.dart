import 'dart:io';

import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:open_filex/open_filex.dart';
import 'package:fscrcpy/core/content/content_capabilities_provider.dart';
import 'package:fscrcpy/core/content/content_cache.dart';
import 'package:fscrcpy/core/errors/request_failure.dart';
import 'package:fscrcpy/core/platform/platform_channels.dart';

Future<void> openPreparedFile(
  BuildContext context,
  WidgetRef ref,
  String path,
) async {
  final cache = ref.read(contentCacheControlProvider);
  await openLocalFile(
    cache,
    path,
    current: () =>
        context.mounted &&
        identical(ref.read(contentCacheControlProvider), cache),
  );
}

/// 用主控系统的应用打开；暂存里的文件先留住，避免外部应用读到一半被清理。
Future<void> openLocalFile(
  ContentCacheControl cache,
  String path, {
  bool Function()? current,
}) async {
  await cache.retain(path, ifManaged: true);
  if (current?.call() == false) return;
  if (Platform.isAndroid) {
    await const PlatformChannels().request(
      'documents.platform.openPreparedFile',
      {'path': path},
    );
    return;
  }
  final result = await OpenFilex.open(path);
  if (result.type != ResultType.done) {
    throw RequestFailure('open_failed', result.message);
  }
}
