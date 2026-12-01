import 'package:flutter/widgets.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:fscrcpy/core/content/content_cache_lease.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:fscrcpy/core/files/file_capabilities_provider.dart';
import 'package:fscrcpy/core/content/content_capabilities_provider.dart';

/// 任务页或导出表单使用已准备原件时持有其缓存保护。
/// [attempt] 变化时重新申请，供页面在申请失败后重试。
AsyncSnapshot<String> useTransferCacheLease(
  WidgetRef ref,
  String? transferId, {
  int attempt = 0,
}) {
  final source = transferId == null || transferId.isEmpty
      ? null
      : (
          id: transferId,
          acquire: ref.watch(transferCacheLeaseProvider),
          content: ref.watch(contentReaderProvider),
        );
  final request = useMemoized(
    () => source == null
        ? null
        : ContentCacheRequest(() => source.acquire(source.id), (id) async {
            await source.content.releaseLease(id);
          }, leaseId: (id) => id),
    [source, attempt],
  );
  useEffect(() => request?.dispose, [request]);
  return useFuture(request?.result, preserveState: false);
}
