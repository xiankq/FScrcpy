import 'package:material_ui/material_ui.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:fscrcpy/widgets/single_line_text.dart';
import 'package:fscrcpy/core/errors/failure_message.dart';
import 'package:fscrcpy/core/content/cache_status_provider.dart';
import 'package:fscrcpy/core/content/content_cache.dart';
import 'package:fscrcpy/core/content/content_cache_failure.dart';
import 'package:fscrcpy/core/errors/request_failure.dart';
import 'package:fscrcpy/core/content/content_capabilities_provider.dart';
import 'package:fscrcpy/core/settings/locale_format.dart';
import 'package:fscrcpy/widgets/content.dart';
import 'package:fscrcpy/widgets/dialogs.dart';
import 'package:fscrcpy/widgets/state_note.dart';
import 'package:fscrcpy/widgets/overlays.dart';
import 'package:fscrcpy/styles/locale.dart';

bool isMediaCacheAdmissionFailure(Object? error) {
  final code = switch (error) {
    RequestFailure() => error.code,
    ContentCacheFailure() => error.code,
    _ => '$error'.split(':').first,
  };
  return const {
    'cache_budget_exceeded',
    'cache_space_unknown',
    'cache_capacity',
  }.contains(code);
}

const _gib = 1024 * 1024 * 1024;

/// 可选的暂存上限：固定几档，加上当前值；不超过本机还能放下的量。
List<int> mediaCacheLimits(CacheStatus status) {
  final free = status.freeBytes;
  final room = free == null ? null : free + status.usedBytes;
  return {
    status.budgetBytes,
    for (final limit in [
      defaultMediaCacheBudget,
      for (final size in [2, 5, 10, 20, 50]) size * _gib,
    ])
      if (room == null || limit <= room) limit,
  }.toList()..sort();
}

/// 阻断处重新读取真实可回收量；清理仍由缓存所有者核验保护，页面不选择删除路径。
class MediaCacheBlocker extends HookConsumerWidget {
  const MediaCacheBlocker({super.key, this.onReduceSelection});
  final VoidCallback? onReduceSelection;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cache = ref.watch(contentCacheControlProvider);
    bool ownsScope() =>
        context.mounted &&
        identical(ref.read(contentCacheControlProvider), cache);
    final busy = useValueNotifier(false, [cache]);
    useValueListenable(busy);
    // 结果说明按当前界面语言显示，切换语言后跟着换。
    final outcome = useValueNotifier<Localized?>(null, [cache]);
    useValueListenable(outcome);
    final status = ref.watch(cacheStatusProvider);
    final reclaimable = status.value?.reclaimableBytes ?? 0;
    // 直接给出下一档，不用先离开去设置里找。
    final raised = switch (status.value) {
      final value? => mediaCacheLimits(
        value,
      ).where((limit) => limit > value.budgetBytes).firstOrNull,
      null => null,
    };
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (status.isLoading) const ContentLoadingIndicator(),
        if (status.hasError) StateNote(context.l10n.commonCacheStatusFailed),
        if (status.hasValue && reclaimable == 0)
          StateNote(context.l10n.commonCacheNothingToClean),
        if (reclaimable > 0)
          OutlinedButton(
            onPressed: busy.value
                ? null
                : () async {
                    if (!await confirm(
                          context,
                          (AppLocalizations l10n) => l10n.commonCacheCleanTitle,
                          (AppLocalizations l10n) =>
                              l10n.commonCacheCleanMessage,
                          action: (AppLocalizations l10n) =>
                              l10n.commonCacheCleanConfirm,
                        ) ||
                        (!context.mounted || !ownsScope())) {
                      return;
                    }
                    busy.value = true;
                    try {
                      final deleted = await cache.clear();
                      if ((!context.mounted || !ownsScope())) return;
                      outcome.value = (l10n) =>
                          l10n.commonCacheFreed(bytes(deleted));
                      ref.invalidate(cacheStatusProvider);
                    } catch (error) {
                      if (ownsScope()) {
                        outcome.value = (l10n) => failureMessage(
                          error,
                          fallback: l10n.commonCacheCleanFailed,
                        );
                      }
                    } finally {
                      if (ownsScope()) busy.value = false;
                    }
                  },
            child: Text(
              busy.value
                  ? context.l10n.commonCacheCleaning
                  : context.l10n.commonCacheCleanAction,
            ),
          ),
        if (raised != null)
          TextButton(
            onPressed: busy.value
                ? null
                : () async {
                    busy.value = true;
                    try {
                      await cache.configure(budgetBytes: raised);
                      if (!ownsScope()) return;
                      outcome.value = (l10n) =>
                          l10n.commonCacheLimitRaised(bytes(raised));
                      ref.invalidate(cacheStatusProvider);
                    } catch (error) {
                      if (ownsScope()) {
                        outcome.value = (l10n) => failureMessage(
                          error,
                          fallback: l10n.commonCacheLimitFailed,
                        );
                      }
                    } finally {
                      if (ownsScope()) busy.value = false;
                    }
                  },
            child: Text(context.l10n.commonCacheRaiseLimit(bytes(raised))),
          ),
        if (outcome.value case final text?) StateNote(text(context.l10n)),
        if (onReduceSelection != null)
          TextButton(
            onPressed: busy.value ? null : onReduceSelection,
            child: Text(context.l10n.commonCacheReduceSelection),
          ),
      ],
    );
  }
}

Future<void> showMediaCacheAdmissionFailure(
  BuildContext context,
  Object error, {
  bool canReduceSelection = false,
  VoidCallback? onOpenPhone,
}) => showAppDialog<void>(
  context: context,
  builder: (context) => AppAlertDialog(
    title: Text(context.l10n.commonCachePrepareFailedTitle),
    content: SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            failureMessage(
              error,
              fallback: context.l10n.commonCachePrepareFailed,
            ),
          ),
          MediaCacheBlocker(
            onReduceSelection: canReduceSelection
                ? () => Navigator.pop(context)
                : null,
          ),
        ],
      ),
    ),
    actions: [
      if (onOpenPhone != null)
        TextButton(
          onPressed: () {
            Navigator.pop(context);
            onOpenPhone();
          },
          child: SingleLineText(context.l10n.commonHandleOnPhone),
        ),
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: SingleLineText(context.l10n.commonBack),
      ),
    ],
  ),
);
