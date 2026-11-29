import 'package:material_ui/material_ui.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:scrcpy_connect/core/errors/failure_message.dart';
import 'package:scrcpy_connect/core/content/cache_status_provider.dart';
import 'package:scrcpy_connect/core/content/content_cache_failure.dart';
import 'package:scrcpy_connect/core/errors/request_failure.dart';
import 'package:scrcpy_connect/core/content/content_capabilities_provider.dart';
import 'package:scrcpy_connect/utils/formatters.dart';
import 'package:scrcpy_connect/widgets/content.dart';
import 'package:scrcpy_connect/widgets/dialogs.dart';
import 'package:scrcpy_connect/widgets/state_note.dart';
import 'package:scrcpy_connect/widgets/overlays.dart';
import 'package:scrcpy_connect/styles/locale.dart';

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
    final outcome = useValueNotifier<String?>(null, [cache]);
    useValueListenable(outcome);
    final status = ref.watch(cacheStatusProvider);
    final reclaimable = status.value?.reclaimableBytes ?? 0;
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
                          context.l10n.commonCacheCleanTitle,
                          context.l10n.commonCacheCleanMessage,
                          action: context.l10n.commonCacheCleanConfirm,
                        ) ||
                        (!context.mounted || !ownsScope())) {
                      return;
                    }
                    busy.value = true;
                    try {
                      final deleted = await cache.clear();
                      if ((!context.mounted || !ownsScope())) return;
                      outcome.value = context.l10n.commonCacheFreed(
                        bytes(deleted),
                      );
                      ref.invalidate(cacheStatusProvider);
                    } catch (error) {
                      if (ownsScope()) {
                        outcome.value = failureMessage(
                          error,
                          fallback: context.l10n.commonCacheCleanFailed,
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
        if (outcome.value != null) StateNote(outcome.value!),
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
          child: Text(context.l10n.commonHandleOnPhone),
        ),
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: Text(context.l10n.commonBack),
      ),
    ],
  ),
);
