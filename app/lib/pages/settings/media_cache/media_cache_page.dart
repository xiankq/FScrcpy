import 'package:fscrcpy/core/files/saved_copies.dart';
import 'package:path/path.dart' as p;
import 'package:fscrcpy/core/settings/models/preferences.dart';
import 'package:fscrcpy/core/settings/preferences_notifier.dart';
import 'package:fscrcpy/widgets/documents/document_picker.dart';
import 'package:fscrcpy/widgets/glass/glass_menu.dart';

import '../widgets/settings_row.dart';

import 'package:fscrcpy/core/settings/locale_format.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:fscrcpy/core/errors/failure_message.dart';
import 'package:fscrcpy/core/content/cache_status_provider.dart';
import 'package:fscrcpy/core/content/content_capabilities_provider.dart';
import 'package:fscrcpy/core/devices/device_list_notifier.dart';
import 'package:fscrcpy/core/devices/models/device_snapshot.dart';
import 'package:fscrcpy/router/app_router.dart';
import 'package:fscrcpy/styles/generated/design_tokens.g.dart';
import 'package:fscrcpy/styles/locale.dart';
import 'package:fscrcpy/styles/theme.dart';
import 'package:fscrcpy/widgets/buttons.dart';
import 'package:fscrcpy/widgets/choice_picker.dart';
import 'package:fscrcpy/widgets/content.dart';
import 'package:fscrcpy/widgets/media_cache_blocker.dart';
import 'package:fscrcpy/widgets/device_labels.dart';
import 'package:fscrcpy/widgets/dialogs.dart';
import 'package:fscrcpy/widgets/documents/system_file_share_form.dart';
import 'package:fscrcpy/widgets/glass/glass_overlays.dart';
import 'package:fscrcpy/widgets/grouped_list.dart';
import 'package:fscrcpy/widgets/list_row.dart';
import 'package:fscrcpy/widgets/page_chrome.dart';
import 'package:fscrcpy/widgets/page_frame.dart';
import 'package:fscrcpy/widgets/page_loader.dart';
import 'package:fscrcpy/widgets/section_title.dart';
import 'package:fscrcpy/widgets/state_note.dart';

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
    final outcome = useValueNotifier<Localized?>(null, [cache]);
    useValueListenable(outcome);
    final data = query.asData?.value;
    final reclaimable = data?.reclaimableBytes ?? 0;
    final protected = data?.protectedBytes ?? 0;
    Future<void> clear() async {
      if (!await confirm(
            context,
            (AppLocalizations l10n) =>
                l10n.settingsCacheClearTitle(_size(reclaimable)),
            (AppLocalizations l10n) =>
                l10n.settingsCacheClearMessage(_size(protected)),
            action: (AppLocalizations l10n) =>
                l10n.settingsCacheClearAction(_size(reclaimable)),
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
            ? (l10n) => l10n.settingsCacheNothingReclaimed
            : (l10n) => l10n.settingsCacheReclaimed(_size(deleted));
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
          onPressed: busy.value || query.isLoading
              ? null
              : () => ref.invalidate(cacheStatusProvider),
          icon: AppRefreshIcon(refreshing: query.isLoading),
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
              if (SavedCopies.direct) ...[
                const SettingsGroup(children: [_SaveLocationRow()]),
                const SizedBox(height: DesignTokens.componentListSectionGap),
              ],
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
                      subtitleMaxLines: null,
                      value: _size(amount),
                    ),
                ],
              ),
              SectionFooter(context.l10n.settingsCacheFooter),
              SettingsGroup(
                children: [
                  Builder(
                    builder: (anchor) => AppListRow(
                      title: Text(context.l10n.settingsCacheLimitTitle),
                      value: _size(data.budgetBytes),
                      chevron: true,
                      onTap: () async {
                        final next = await showChoicePicker<int>(
                          context: context,
                          anchor: anchor,
                          title: (l10n) => l10n.settingsCacheLimitTitle,
                          options: mediaCacheLimits(data),
                          label: (_, value) => _size(value),
                          isSelected: (value) => value == data.budgetBytes,
                        );
                        if (next == null || !context.mounted || !ownsScope()) {
                          return;
                        }
                        await performAction(
                          context,
                          () => cache.configure(budgetBytes: next),
                        );
                        ref.invalidate(cacheStatusProvider);
                      },
                    ),
                  ),
                ],
              ),
              SectionFooter(context.l10n.settingsCacheLimitHint),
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
                            '${_cacheSourceLabel(context, ref.watch(deviceListProvider.select((state) => state.device(item.sourceDeviceId ?? ''))), item)} · ${_size(item.bytes)}',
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
                        StateNote(context.text(item.reason)),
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
                                            feedback(
                                              context,
                                              result.message(context.l10n),
                                            );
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
              if (outcome.value case final text?) StateNote(text(context.l10n)),
              const SizedBox(height: DesignTokens.componentListSectionGap),
              // 危险动作：页面上的通栏胶囊（design.md「列表」危险动作）。
              AppButton(
                role: AppButtonRole.destructiveOnPage,
                expand: true,
                icon: AppIcons.delete,
                onPressed: busy.value || reclaimable == 0 ? null : clear,
                label: busy.value
                    ? context.l10n.settingsCacheClearing
                    : context.l10n.settingsCacheClearAction(_size(reclaimable)),
              ),
            ],
          );
        },
      ),
    );
  }
}

String _size(int amount) => bytes(amount);

String _cacheSourceLabel(
  BuildContext context,
  DeviceSnapshot? device,
  ProtectedCacheItem item,
) => device == null ? context.text(item.sourceLabel) : deviceName(device);

/// 取回和截图存到哪里；只影响桌面，手机和平板固定交给系统的「下载」。
class _SaveLocationRow extends ConsumerWidget {
  const _SaveLocationRow();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final chosen = ref.watch(
      preferencesProvider.select((state) => state.values.saveDirectory),
    );
    Future<void> save(Future<String?> Function() pick) =>
        performAction(context, () async {
          final path = await pick();
          if (path == null || !context.mounted) return;
          await ref
              .read(preferencesProvider.notifier)
              .update(PreferenceChanges(saveDirectory: path));
        });
    return GlassMenuButton.custom(
      tooltip: context.l10n.settingsSaveLocationTitle,
      triggerBuilder: (context, toggle) => SettingsRow(
        icon: LucideIcons.folderDown,
        title: context.l10n.settingsSaveLocationTitle,
        value: chosen == null
            ? context.l10n.filesDownloads
            : p.basename(chosen),
        onTap: toggle,
      ),
      actions: [
        GlassMenuAction(
          label: context.l10n.settingsSaveLocationChoose,
          onPressed: () => save(
            () => DocumentPicker.pickLocalDirectory(
              dialogTitle: context.l10n.filesChooseSaveLocation,
            ),
          ),
        ),
        if (chosen != null)
          GlassMenuAction(
            label: context.l10n.settingsSaveLocationReset,
            onPressed: () => save(SavedCopies.directory),
          ),
      ],
    );
  }
}
