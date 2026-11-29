import 'package:scrcpy_connect/core/content/content_cache_failure.dart';
import 'package:scrcpy_connect/core/settings/app_locale.dart';

const defaultMediaCacheBudget = 512 * 1024 * 1024;

/// 已提交的缓存预算和原件保留记录；文件校验与提交由缓存所有者负责。
final class CacheConfiguration {
  CacheConfiguration({
    this.budgetBytes = defaultMediaCacheBudget,
    this.outgoingDirectory,
    Set<String> retainedShares = const {},
  }) : retainedShares = Set.unmodifiable(retainedShares);

  factory CacheConfiguration.fromJson(Object? value) {
    if (value is! Map ||
        value.keys.any(
          (key) => !const {
            'budgetBytes',
            'outgoingDirectory',
            'retainedShares',
          }.contains(key),
        ) ||
        value['budgetBytes'] is! int ||
        value['retainedShares'] is! List ||
        value['outgoingDirectory'] != null &&
            value['outgoingDirectory'] is! String) {
      throw ContentCacheFailure(
        'cache_storage_invalid',
        l10n.coreCacheOwnershipCorrupt,
      );
    }
    final retained = value['retainedShares'] as List;
    if (retained.any((path) => path is! String)) {
      throw ContentCacheFailure(
        'cache_storage_invalid',
        l10n.coreCacheKeepPathInvalid,
      );
    }
    return CacheConfiguration(
      budgetBytes: value['budgetBytes'] as int,
      outgoingDirectory: value['outgoingDirectory'] as String?,
      retainedShares: retained.cast<String>().toSet(),
    );
  }

  final int budgetBytes;
  final String? outgoingDirectory;
  final Set<String> retainedShares;

  Map<String, Object?> toJson() => {
    'budgetBytes': budgetBytes,
    'outgoingDirectory': outgoingDirectory,
    'retainedShares': retainedShares.toList()..sort(),
  };
}
