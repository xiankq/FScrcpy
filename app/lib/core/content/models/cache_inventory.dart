import 'package:path/path.dart' as p;
import 'package:scrcpy_connect/core/content/content_cache_failure.dart';
import 'package:scrcpy_connect/core/settings/app_locale.dart';

const maximumCacheBytes = 0x7fffffffffffffff;

typedef CacheFileUsage = ({String path, int bytes, DateTime modified});

/// 一次扫描得到的文件占用及仍由活动保护的路径，不持有文件句柄或租约。
final class CacheInventory {
  CacheInventory(
    Iterable<CacheFileUsage> files,
    Iterable<String> protectedPaths,
    this.reservedBytes,
  ) : files = List.unmodifiable(files),
      protectedPaths = Set.unmodifiable(protectedPaths);

  final List<CacheFileUsage> files;
  final Set<String> protectedPaths;
  final int reservedBytes;

  int get usedBytes =>
      files.fold(0, (sum, file) => addCacheBytes(sum, file.bytes));
  int get protectedBytes => files
      .where(
        (file) =>
            protectedPaths.any((path) => cacheContainsPath(path, file.path)),
      )
      .fold(0, (sum, file) => addCacheBytes(sum, file.bytes));
}

int addCacheBytes(int first, int second) {
  if (first > maximumCacheBytes - second) {
    throw ContentCacheFailure(
      'invalid_argument',
      l10n.coreCacheBytesOverCapacity,
    );
  }
  return first + second;
}

bool cacheContainsPath(String parent, String child) =>
    p.equals(parent, child) || p.isWithin(parent, child);
