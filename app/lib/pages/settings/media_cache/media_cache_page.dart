import 'package:material_ui/material_ui.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:scrcpy_connect/core/errors/failure_message.dart';
import 'package:scrcpy_connect/core/content/cache_status_provider.dart';
import 'package:scrcpy_connect/core/content/content_capabilities_provider.dart';
import 'package:scrcpy_connect/core/devices/device_list_notifier.dart';
import 'package:scrcpy_connect/core/devices/models/device_snapshot.dart';
import 'package:scrcpy_connect/router/app_router.dart';
import 'package:scrcpy_connect/styles/generated/design_tokens.g.dart';
import 'package:scrcpy_connect/styles/locale.dart';
import 'package:scrcpy_connect/styles/theme.dart';
import 'package:scrcpy_connect/widgets/buttons.dart';
import 'package:scrcpy_connect/widgets/content.dart';
import 'package:scrcpy_connect/widgets/device_labels.dart';
import 'package:scrcpy_connect/widgets/dialogs.dart';
import 'package:scrcpy_connect/widgets/documents/system_file_share_form.dart';
import 'package:scrcpy_connect/widgets/glass/glass_overlays.dart';
import 'package:scrcpy_connect/widgets/grouped_list.dart';
import 'package:scrcpy_connect/widgets/list_row.dart';
import 'package:scrcpy_connect/widgets/page_chrome.dart';
import 'package:scrcpy_connect/widgets/page_frame.dart';
import 'package:scrcpy_connect/widgets/page_loader.dart';
import 'package:scrcpy_connect/widgets/section_title.dart';
import 'package:scrcpy_connect/widgets/state_note.dart';

class MediaCachePage extends HookConsumerWidget {
  const MediaCachePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cache = ref.watch(contentCacheControlProvider);
    bool ownsScope() =>
        context.mounted &&
        identical(ref.read(contentCacheControlProvider), cache);
    final query = ref.watch(cacheStatusProvider);
    final busy = useValueNotifier(false, [cache]);
    useValueListenable(busy);
    final outcome = useValueNotifier<String?>(null, [cache]);
    useValueListenable(outcome);
    final data = query.asData?.value;
    final reclaimable = data?.reclaimableBytes ?? 0;
    final protected = data?.protectedBytes ?? 0;
    Future<void> clear() async {
      if (!await confirm(
            context,
            context.l10n.settingsCacheClearTitle(_size(reclaimable)),
            context.l10n.settingsCacheClearMessage(_size(protected)),
            action: context.l10n.settingsCacheClearAction(_size(reclaimable)),
            danger: true,
          ) ||
          (!context.mounted || !ownsScope())) {
        return;
      }
      busy.value = true;
      try {
        final deleted = await cache.clear();
        if ((!context.mounted || !ownsScope())) return;
        outcome.value = deleted == 0
            ? context.l10n.settingsCacheNothingReclaimed
            : context.l10n.settingsCacheReclaimed(_size(deleted));
        ref.invalidate(cacheStatusProvider);
      } catch (error) {
        if (context.mounted && ownsScope()) {
          feedback(
            context,
            failureMessage(
              error,
              fallback: context.l10n.settingsCacheClearFailed,
            ),
          );
        }
      } finally {
        if (context.mounted && ownsScope()) {
          busy.value = false;
        }
      }
    }

    return PageFrame(
      title: context.l10n.settingsMediaCacheTitle,
      actions: [
        GlassActionIcon(
          tooltip: context.l10n.settingsCacheRecheckTooltip,
          onPressed: busy.value
              ? null
              : () => ref.invalidate(cacheStatusProvider),
          icon: const Icon(AppIcons.refresh),
        ),
      ],
      child: query.when(
        loading: () => const PageChromeBody(child: PageLoader()),
        error: (error, _) => PageChromeBody(
          child: EmptyContent(
            icon: LucideIcons.circleAlert,

            scene: EmptyScene.alert,
            title: context.l10n.settingsCacheUnreadableTitle,
            message: failureMessage(
              error,
              fallback: context.l10n.settingsCacheUnreadable,
            ),
            action: AppButton(
              role: AppButtonRole.secondaryOnPage,
              onPressed: () => ref.invalidate(cacheStatusProvider),
              icon: AppIcons.refresh,
              label: context.l10n.settingsRecheckTooltip,
            ),
          ),
        ),
        data: (data) {
          final used = data.usedBytes;
          final protected = data.protectedBytes;
          final reclaimable = data.reclaimableBytes;
          final reserved = data.reservedBytes;
          final protectedItems = data.protectedItems;
          final colors = AppColors.of(context);
          final type = AppTypography.of(context);
          return GroupedListView(
            padding: const EdgeInsets.all(DesignTokens.componentPagePadding),
            children: [
              SettingsGroup(
                children: [
                  for (final (label, detail, amount) in [
                    (context.l10n.settingsCacheUsed, null, used),
                    (
                      context.l10n.settingsCacheReclaimable,
                      context.l10n.settingsCacheReclaimableDetail,
                      reclaimable,
                    ),
                    (
                      context.l10n.settingsCacheInUse,
                      context.l10n.settingsCacheInUseDetail,
                      protected,
                    ),
                    (context.l10n.settingsCacheReserved, null, reserved),
                  ])
                    AppListRow(
                      title: Text(label),
                      subtitle: detail == null ? null : Text(detail),
                      value: _size(amount),
                    ),
                ],
              ),
              SectionFooter(context.l10n.settingsCacheFooter),
              if (!data.spaceVerified)
                StateNote(context.l10n.settingsCacheSpaceUnverified),
              if (protectedItems.isNotEmpty)
                SectionTitle(context.l10n.settingsCacheProtectedSection),
              for (final item in protectedItems)
                Padding(
                  padding: const EdgeInsets.only(
                    bottom: DesignTokens.spacingMd,
                  ),
                  child: ContentPanel(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(item.name, style: type.headline),
                        const SizedBox(height: DesignTokens.spacingXxs),
                        // 只有这一行随来源设备的名称变化重建。
                        Consumer(
                          builder: (context, ref, _) => Text(
                            '${_cacheSourceLabel(ref.watch(deviceListProvider.select((state) => state.device(item.sourceLabel))), item)} · ${_size(item.bytes)}',
                            style: type.subheadline.copyWith(
                              color: colors.textSecondary,
                            ),
                          ),
                        ),
                        if (item.sourcePath?.isNotEmpty == true)
                          Text(
                            item.sourcePath!,
                            style: type.footnote.copyWith(
                              color: colors.textSecondary,
                            ),
                          ),
                        StateNote(item.reason),
                        Wrap(
                          spacing: DesignTokens.spacingSm,
                          runSpacing: DesignTokens.spacingSm,
                          children: [
                            if (item.transferId?.isNotEmpty == true)
                              AppButton(
                                size: AppButtonSize.section,
                                onPressed: () => TransferDetailsRoute(
                                  taskId: item.transferId!,
                                ).push<void>(context),
                                label: context.l10n.settingsCacheViewTransfer,
                              ),
                            if (supportsSystemDocumentSave &&
                                item.canExport &&
                                item.transferId?.isNotEmpty == true)
                              AppButton(
                                size: AppButtonSize.section,
                                onPressed: () => DocumentExportRoute(
                                  taskId: item.transferId!,
                                ).push<void>(context),
                                label: context.l10n.settingsCacheSaveToSystem,
                              ),
                            if (supportsSystemFileShare && item.canShare)
                              AppButton(
                                size: AppButtonSize.section,
                                onPressed: busy.value
                                    ? null
                                    : () async {
                                        busy.value = true;
                                        try {
                                          final result =
                                              await sharePreparedFile(
                                                context,
                                                ref,
                                                item.localPath,
                                              );
                                          if (context.mounted && ownsScope()) {
                                            feedback(context, result.message);
                                          }
                                        } catch (error) {
                                          if (context.mounted && ownsScope()) {
                                            feedback(
                                              context,
                                              failureMessage(
                                                error,
                                                fallback: context
                                                    .l10n
                                                    .settingsCacheShareUnconfirmed,
                                              ),
                                            );
                                          }
                                        } finally {
                                          if (context.mounted && ownsScope()) {
                                            busy.value = false;
                                          }
                                        }
                                      },
                                label: context.l10n.settingsCacheSystemShare,
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              if (outcome.value != null) StateNote(outcome.value!),
              const SizedBox(height: DesignTokens.componentListSectionGap),
              // 危险动作：页面上的通栏胶囊（design.md「列表」危险动作）。
              AppButton(
                role: AppButtonRole.destructiveOnPage,
                expand: true,
                icon: AppIcons.delete,
                onPressed: busy.value || reclaimable == 0 ? null : clear,
                label: busy.value
                    ? context.l10n.settingsCacheClearing
                    : context.l10n.settingsCacheClearReclaimable,
              ),
            ],
          );
        },
      ),
    );
  }
}

String _size(int bytes) {
  if (bytes < 1024) return '$bytes B';
  if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
  return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
}

String _cacheSourceLabel(DeviceSnapshot? device, ProtectedCacheItem item) =>
    device == null ? item.sourceLabel : deviceName(device);
