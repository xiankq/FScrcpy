import 'package:material_ui/material_ui.dart';
import 'package:fscrcpy/widgets/glass/glass_tooltip.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:fscrcpy/core/errors/failure_message.dart';
import 'package:fscrcpy/core/activities/activities_provider.dart';
import 'package:fscrcpy/core/control/models/session_activity.dart';
import 'package:fscrcpy/core/devices/models/device_snapshot.dart';
import 'package:fscrcpy/core/activities/activity_management_provider.dart';
import 'package:fscrcpy/core/devices/device_list_notifier.dart';
import 'package:fscrcpy/pages/devices/workspace/widgets/workspace_call_card.dart';
import 'package:fscrcpy/router/navigation.dart';
import 'package:fscrcpy/styles/locale.dart';
import 'package:fscrcpy/styles/generated/design_tokens.g.dart';
import 'package:fscrcpy/styles/theme.dart';
import 'package:fscrcpy/widgets/list_row.dart';
import 'package:fscrcpy/widgets/single_line_text.dart';
import 'package:fscrcpy/widgets/buttons.dart';
import 'package:fscrcpy/widgets/list_icon_badge.dart';
import 'package:fscrcpy/widgets/async_content.dart';
import 'package:fscrcpy/widgets/loading_skeleton.dart';
import 'package:fscrcpy/widgets/content.dart';
import 'package:fscrcpy/widgets/device_labels.dart';
import 'package:fscrcpy/widgets/dialogs.dart';
import 'package:fscrcpy/widgets/grouped_list.dart';
import 'package:fscrcpy/widgets/page_frame.dart';
import 'package:fscrcpy/widgets/section_title.dart';

/// 页面内容内距：左右 16（design.md「页面结构」）。
const _contentPadding = EdgeInsets.symmetric(
  horizontal: DesignTokens.componentPagePadding,
);

class ActivitiesPage extends HookConsumerWidget {
  const ActivitiesPage({super.key, required this.deviceId});
  final String deviceId;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final management = ref.watch(activityManagementProvider);
    final device =
        ref
            .watch(deviceListProvider)
            .devices
            .where((item) => item.id == deviceId)
            .firstOrNull ??
        DeviceSnapshot(id: deviceId);
    bool ownsScope() =>
        context.mounted &&
        identical(ref.read(activityManagementProvider), management);
    final provider = activitiesProvider(deviceId: deviceId);
    final query = ref.watch(provider);
    Future<void> refresh() => ref
        .refresh(provider.future)
        .then<void>((_) {}, onError: (Object _, StackTrace _) {});
    return PageFrame(
      title: context.l10n.pagesActivitiesTitle,
      subtitle: deviceName(device),
      child: AsyncContent<ActivityCollection>(
        loadingPlaceholder: GroupedListView(
          padding: _contentPadding,
          children: [
            WorkspaceCallCard(device: device),
            const SkeletonRows(lines: 1, trailing: true),
          ],
        ),
        loading: query.isLoading,
        data: query.value,
        error: query.error,
        onRefresh: refresh,
        emptyTitle: context.l10n.pagesActivitiesUnreadable,
        builder: (context, data) {
          final unresolved = data.pendingApplications;
          final unresolvedIds = unresolved
              .map((item) => item.sessionId)
              .toSet();
          final activities = data.activities
              .where(
                (activity) =>
                    activity.target is! SessionActivityTarget ||
                    !unresolvedIds.contains(
                      (activity.target as SessionActivityTarget).sessionId,
                    ),
              )
              .toList();
          if (activities.isEmpty && unresolved.isEmpty) {
            return GroupedListView(
              padding: _contentPadding,
              children: [
                WorkspaceCallCard(device: device),
                EmptyContent(
                  icon: LucideIcons.activity,
                  title: context.l10n.pagesActivitiesEmpty,
                  action: AppButton(
                    role: AppButtonRole.secondaryOnPage,
                    size: AppButtonSize.section,
                    onPressed: refresh,
                    label: context.l10n.pagesRecheck,
                  ),
                ),
              ],
            );
          }
          final colors = AppColors.of(context);
          final type = AppTypography.of(context);
          return GroupedListView(
            padding: _contentPadding,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: DesignTokens.componentListHeaderPadding,
                ),
                child: Text(switch (activities.firstOrNull?.deviceName) {
                  final name? => context.text(name),
                  null => context.l10n.pagesThisDevice,
                }, style: type.footnote.copyWith(color: colors.textSecondary)),
              ),
              WorkspaceCallCard(device: device),
              if (unresolved.isNotEmpty) ...[
                SectionTitle(context.l10n.pagesActivitiesPendingSection),
                for (final (index, session) in unresolved.indexed) ...[
                  if (index > 0) const SizedBox(height: DesignTokens.spacingMd),
                  _PendingLaunch(
                    deviceId: deviceId,
                    session: session,
                    refresh: refresh,
                  ),
                ],
              ],
              if (activities.isNotEmpty) ...[
                SectionTitle(context.l10n.pagesActivitiesOngoingSection),
                SettingsGroup(
                  children: [
                    for (final activity in activities)
                      AppListRow(
                        key: ValueKey(activity.target),
                        leading: const ListIconBadge(
                          icon: LucideIcons.activity,
                          backgroundColor: FunctionTone.connection,
                        ),
                        title: Wrap(
                          alignment: WrapAlignment.spaceBetween,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          spacing: DesignTokens.componentListRowGap,
                          children: [
                            WordFitText(Text(context.text(activity.name))),
                            AppTooltip(
                              message: statusText(activity.status),
                              child: AppButton(
                                size: AppButtonSize.section,
                                onPressed: () async {
                                  if (await confirm(
                                        context,
                                        (AppLocalizations l10n) =>
                                            l10n.pagesActivityStopTitle(
                                              activity.name.of(l10n),
                                            ),
                                        activity.stopImpact.of,
                                        action: (AppLocalizations l10n) =>
                                            l10n.pagesActivityStopAction,
                                      ) &&
                                      context.mounted &&
                                      ownsScope()) {
                                    await performAction(
                                      context,
                                      () => management.stopActivity(
                                        activity.target,
                                      ),
                                    );
                                    if (ownsScope()) refresh();
                                  }
                                },
                                label: context.l10n.pagesStop,
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ],
            ],
          );
        },
      ),
    );
  }
}

class _PendingLaunch extends HookConsumerWidget {
  const _PendingLaunch({
    required this.deviceId,
    required this.session,
    required this.refresh,
  });
  final String deviceId;
  final SessionActivity session;
  final VoidCallback refresh;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final management = ref.watch(activityManagementProvider);
    final busy = useValueNotifier(false, [
      management,
      deviceId,
      session.sessionId,
    ]);
    useValueListenable(busy);
    bool ownsScope() =>
        context.mounted &&
        identical(ref.read(activityManagementProvider), management);
    Future<void> run(Future<void> Function() operation) async {
      if (busy.value) return;
      busy.value = true;
      try {
        await operation();
      } catch (error) {
        if (context.mounted && ownsScope()) {
          feedback(
            context,
            failureMessage(
              error,
              fallback: context.l10n.pagesWindowCloseUnconfirmed,
            ),
          );
        }
      } finally {
        if (ownsScope()) busy.value = false;
      }
    }

    final id = session.sessionId;
    final colors = AppColors.of(context);
    final type = AppTypography.of(context);
    // 待核对的打开记录：一张 `card`（圆角 16、内距 16），标题、说明与两个区块按钮。
    return Material(
      color: colors.card,
      shape: const RoundedSuperellipseBorder(
        borderRadius: BorderRadius.all(
          Radius.circular(DesignTokens.componentCardRounded),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(DesignTokens.componentCardPadding),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(session.name, style: type.headline),
            const SizedBox(height: DesignTokens.spacingXs),
            Text(
              context.l10n.pagesAppOpenUnconfirmed,
              style: type.subheadline.copyWith(color: colors.textSecondary),
            ),
            const SizedBox(height: DesignTokens.spacingMd),
            Wrap(
              spacing: DesignTokens.spacingSm,
              runSpacing: DesignTokens.spacingSm,
              children: [
                AppButton(
                  size: AppButtonSize.section,
                  onPressed: busy.value
                      ? null
                      : () => run(() async {
                          final result = await management.readActivities(
                            deviceId: deviceId,
                          );
                          if (!context.mounted || !ownsScope()) return;
                          final linked = session.linkedSessionId ?? id;
                          final pendingIds = result.pendingApplications
                              .map((item) => item.sessionId)
                              .toSet();
                          final live = result.activities
                              .where(
                                (item) =>
                                    item.target is SessionActivityTarget &&
                                    (item.target as SessionActivityTarget)
                                            .sessionId ==
                                        linked &&
                                    !pendingIds.contains(linked) &&
                                    !const {
                                      'failed',
                                      'stopped',
                                      'error',
                                    }.contains(item.status),
                              )
                              .firstOrNull;
                          if (ownsScope()) refresh();
                          if (live != null) {
                            await openRemoteRoute(
                              context,
                              deviceId: deviceId,
                              sessionId: (live.target as SessionActivityTarget)
                                  .sessionId,
                            );
                          } else {
                            feedback(
                              context,
                              context.l10n.pagesLaunchStillPending,
                            );
                          }
                        }),
                  label: context.l10n.pagesRecheckAction,
                ),
                AppButton(
                  role: AppButtonRole.destructive,
                  size: AppButtonSize.section,
                  onPressed: busy.value
                      ? null
                      : () => run(() async {
                          if (!await confirm(
                                context,
                                (AppLocalizations l10n) =>
                                    l10n.pagesLaunchCloseTitle,
                                (AppLocalizations l10n) =>
                                    l10n.pagesLaunchCloseMessage,
                                action: (AppLocalizations l10n) =>
                                    l10n.pagesLaunchCloseAction,
                              ) ||
                              !context.mounted ||
                              !ownsScope()) {
                            return;
                          }
                          await management.stopActivity(
                            ActivityTarget.session(id),
                          );
                          if (ownsScope()) refresh();
                        }),
                  label: context.l10n.pagesLaunchCloseAction,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
