import 'package:fscrcpy/pages/notifications/widgets/alerts_offer.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:fscrcpy/core/errors/failure_message.dart';
import 'package:fscrcpy/core/devices/device_notifications.dart';
import 'package:fscrcpy/core/devices/device_query_provider.dart';
import 'package:fscrcpy/core/devices/models/device_snapshot.dart';
import 'package:fscrcpy/core/devices/device_capabilities_provider.dart';
import 'package:fscrcpy/pages/notifications/widgets/notification_card.dart';
import 'package:fscrcpy/router/navigation.dart';
import 'package:fscrcpy/styles/locale.dart';
import 'package:fscrcpy/styles/generated/design_tokens.g.dart';
import 'package:fscrcpy/widgets/async_content.dart';
import 'package:fscrcpy/widgets/buttons.dart';
import 'package:fscrcpy/widgets/loading_skeleton.dart';
import 'package:fscrcpy/widgets/content.dart';
import 'package:fscrcpy/widgets/device_labels.dart';
import 'package:fscrcpy/widgets/dialogs.dart';
import 'package:fscrcpy/widgets/glass/glass_overlays.dart';
import 'package:fscrcpy/widgets/grouped_list.dart';
import 'package:fscrcpy/widgets/page_chrome.dart';
import 'package:fscrcpy/widgets/page_frame.dart';
import 'package:fscrcpy/widgets/section_title.dart';
import 'package:fscrcpy/widgets/state_note.dart';
import 'package:fscrcpy/widgets/system_notifications.dart';

class NotificationsPage extends HookConsumerWidget {
  const NotificationsPage({super.key, required this.device});
  final DeviceSnapshot device;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final alerts = useSystemNotifications(context, ref);
    final route = ModalRoute.of(context);
    final deviceId = device.id;
    useEffect(
      () => alerts.claimNotificationPage(
        deviceId,
        () => context.mounted && route?.isCurrent != false,
      ),
      [alerts, deviceId, route],
    );
    final notificationsAccess = ref.watch(deviceNotificationsProvider);
    final queryProvider = deviceNotificationsSnapshotProvider(device.id);
    final query = ref.watch(queryProvider);
    final snapshot = query.value;
    final (notifications, clearable) = useMemoized(() {
      final items = [
        for (final item
            in snapshot?.notifications ?? const <DeviceNotification>[])
          if (!item.groupSummary) item,
      ]..sort((a, b) => (b.postedAt ?? 0).compareTo(a.postedAt ?? 0));
      return (
        items,
        {
          if (snapshot?.live == true)
            for (final item in items)
              if (item.canDismiss == true) item.id,
        },
      );
    }, [snapshot]);
    void refresh() => ref.invalidate(queryProvider);
    final clearing = useValueNotifier(false, [notificationsAccess, device.id]);
    useListenable(clearing);
    final currentClearing = useRef(clearing);
    currentClearing.value = clearing;
    bool notificationsCurrent() =>
        context.mounted &&
        identical(currentClearing.value, clearing) &&
        identical(notificationsAccess, ref.read(deviceNotificationsProvider));

    Future<void> clearAll(Set<String> selected) async {
      if (clearing.value || !notificationsCurrent()) return;
      clearing.value = true;
      try {
        final current = await notificationsAccess.readNotifications(device.id);
        if (!context.mounted || !notificationsCurrent()) return;
        if (!current.live) {
          feedback(context, context.l10n.pagesNotificationsRefreshFirst);
          return;
        }
        var cleared = 0;
        var pending = 0;
        var failed = 0;
        final candidates = current.notifications
            .where(
              (item) => selected.contains(item.id) && item.canDismiss == true,
            )
            .toList();
        for (final item in candidates) {
          // 每个不透明引用都在手机再次核验，不本机隐藏项目，也不重试结果未知的动作。
          if (!context.mounted || !notificationsCurrent()) return;
          try {
            final dismissed = await notificationsAccess.dismissNotification(
              device.id,
              item.id,
            );
            if (!context.mounted || !notificationsCurrent()) return;
            if (dismissed) {
              cleared++;
            } else {
              pending++;
            }
          } catch (_) {
            if (!context.mounted || !notificationsCurrent()) return;
            failed++;
          }
        }
        if (context.mounted && notificationsCurrent()) {
          refresh();
          feedback(
            context,
            candidates.isEmpty
                ? context.l10n.pagesNotificationsNothingToClear
                : context.l10n.pagesNotificationsClearedSummary(
                    cleared,
                    [
                      if (pending > 0)
                        context.l10n.pagesNotificationsPendingDetail(pending),
                      if (failed > 0)
                        context.l10n.pagesNotificationsFailedDetail(failed),
                    ].join(),
                  ),
          );
        }
      } catch (error) {
        if (context.mounted && notificationsCurrent()) {
          feedback(
            context,
            failureMessage(
              error,
              fallback: context.l10n.pagesNotificationsClearAllUnconfirmed,
            ),
          );
        }
      } finally {
        if (notificationsCurrent()) clearing.value = false;
      }
    }

    Future<void> clearNotification(DeviceNotification notification) async {
      if (clearing.value || !notificationsCurrent()) return;
      clearing.value = true;
      try {
        final dismissed = await notificationsAccess.dismissNotification(
          device.id,
          notification.id,
        );
        if (context.mounted && notificationsCurrent()) {
          refresh();
          feedback(
            context,
            dismissed
                ? context.l10n.pagesNotificationCleared
                : context.l10n.pagesNotificationClearPending,
          );
        }
      } catch (error) {
        if (context.mounted && notificationsCurrent()) {
          refresh();
          feedback(
            context,
            failureMessage(
              error,
              fallback: context.l10n.pagesNotificationClearUnconfirmed,
            ),
          );
        }
      } finally {
        if (notificationsCurrent()) clearing.value = false;
      }
    }

    final observation = ref.watch(deviceObservationProvider);
    final starting = useValueNotifier(false, [observation, device.id]);
    useListenable(starting);
    final currentStarting = useRef(starting);
    currentStarting.value = starting;
    bool observationCurrent() =>
        context.mounted &&
        identical(currentStarting.value, starting) &&
        identical(observation, ref.read(deviceObservationProvider));
    return PageFrame(
      title: context.l10n.pagesNotificationsTitle,
      subtitle: deviceName(device),
      actions: [
        GlassActionIcon(
          tooltip: context.l10n.devicesRefresh,
          onPressed: query.isLoading ? null : refresh,
          icon: AppRefreshIcon(refreshing: query.isLoading),
        ),
        Semantics(
          liveRegion: true,
          value: clearing.value ? context.l10n.pagesNotificationsClearing : '',
          child: GlassActionIcon(
            tooltip: context.l10n.pagesNotificationsClearAllTooltip,
            onPressed: clearing.value || clearable.isEmpty
                ? null
                : () => clearAll(clearable),
            icon: const Icon(AppIcons.clearNotifications),
          ),
        ),
      ],
      child: AsyncContent(
        loadingPlaceholder: GroupedListView(
          padding: const EdgeInsets.all(DesignTokens.componentPagePadding),
          children: const [
            SkeletonRows(
              height: _notificationSkeletonHeight,
              leadingSize: notificationAppIconSize,
              lines: 3,
              cardRadius: DesignTokens.componentListGroupRounded,
              gap: _notificationGap,
            ),
          ],
        ),
        loading: query.isLoading,
        data: query.value,
        error: query.error,
        onRefresh: refresh,
        emptyTitle: context.l10n.pagesNotificationsSyncUnavailable,
        failure: context.l10n.pagesNotificationsSyncFailure,
        alternative: AppButton(
          role: AppButtonRole.text,
          onPressed: () => openRemoteRoute(context, deviceId: device.id),
          label: context.l10n.pagesContinueOnPhone,
        ),
        builder: (context, data) {
          Future<void> verify() async {
            if (starting.value) return;
            starting.value = true;
            try {
              await observation.startObservation(device.id);
              if (observationCurrent()) refresh();
            } catch (error) {
              if (context.mounted && observationCurrent()) {
                feedback(
                  context,
                  failureMessage(
                    error,
                    fallback: context.l10n.pagesNotificationsOpenOnPhoneFailed,
                  ),
                );
              }
            } finally {
              if (observationCurrent()) starting.value = false;
            }
          }

          final state = data.status;
          if (notifications.isEmpty && state != .available) {
            final l10n = context.l10n;
            if (state == .checking || state == .starting) {
              return PageChromeBody(
                child: EmptyContent(
                  icon: LucideIcons.bell,
                  title: state == .checking
                      ? l10n.commonStatusChecking
                      : l10n.commonStatusStarting,
                  action: const ContentLoadingIndicator(),
                ),
              );
            }
            final stopped = state == .stopped;
            return PageChromeBody(
              child: EmptyContent(
                icon: LucideIcons.bellOff,
                scene: EmptyScene.alert,
                title: switch (state) {
                  .stopped => l10n.pagesNotificationsStopped,
                  .needsSetup => l10n.pagesNotificationsNeedsSetup,
                  .limited => l10n.pagesNotificationsLimited,
                  _ => l10n.pagesNotificationsUnreadable,
                },
                message: state == .unknown
                    ? l10n.pagesNotificationsUnreadableMessage
                    : null,
                action: stopped
                    ? AppButton(
                        role: AppButtonRole.primary,
                        onPressed: starting.value ? null : verify,
                        label: l10n.pagesEnableNotificationsAndCalls,
                      )
                    : AppButton(
                        role: AppButtonRole.primary,
                        onPressed: () =>
                            openRemoteRoute(context, deviceId: device.id),
                        label: l10n.devicesOpenPhoneScreen,
                      ),
              ),
            );
          }
          if (notifications.isEmpty) {
            return GroupedListView(
              padding: const EdgeInsets.all(DesignTokens.componentPagePadding),
              children: [
                AlertsOffer(device: device),
                EmptyContent(
                  icon: LucideIcons.bell,

                  scene: EmptyScene.sway,
                  title: context.l10n.pagesNotificationsEmptyTitle,
                  action: AppButton(
                    role: AppButtonRole.secondaryOnPage,
                    onPressed: starting.value ? null : verify,
                    label: context.l10n.pagesRefreshCurrentNotifications,
                  ),
                ),
              ],
            );
          }
          final hasStatus =
              data.status == .limited && (data.reason?.isNotEmpty ?? false);
          final offset = hasStatus ? 2 : 1;
          final now = DateTime.now();
          final yesterday = DateTime(now.year, now.month, now.day - 1);
          Key notificationKey(DeviceNotification item) =>
              ValueKey((device.id, item.key ?? item.id));
          final indices = <Key, int>{
            for (var index = 0; index < notifications.length; index++)
              notificationKey(notifications[index]): index + offset,
          };
          return RefreshIndicator(
            onRefresh: verify,
            child: GroupedListView.builder(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(DesignTokens.componentPagePadding),
              itemCount: notifications.length + offset,
              findChildIndexCallback: (key) => indices[key],
              itemBuilder: (context, index) {
                if (index == 0) return AlertsOffer(device: device);
                if (hasStatus && index == 1) {
                  return StateNote(
                    context.l10n.pagesNotificationsPartial,
                    icon: LucideIcons.circleAlert,
                  );
                }
                final notification = notifications[index - offset];
                final position = index - offset;
                final posted = notification.postedTime;
                final firstOfDay =
                    posted != null &&
                    (position == 0 ||
                        !DateUtils.isSameDay(
                          posted,
                          notifications[position - 1].postedTime,
                        ));
                return Padding(
                  key: notificationKey(notification),
                  padding: const EdgeInsets.only(bottom: _notificationGap),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (firstOfDay)
                        SectionTitle(
                          DateUtils.isSameDay(posted, now)
                              ? context.l10n.pagesToday
                              : DateUtils.isSameDay(posted, yesterday)
                              ? context.l10n.pagesYesterday
                              : MaterialLocalizations.of(context)
                                    .formatShortMonthDay(posted),
                          first: position == 0,
                        ),
                      NotificationCard(
                        device: device,
                        notification: notification,
                        clearing: clearing.value,
                        onClear: () => clearNotification(notification),
                      ),
                    ],
                  ),
                );
              },
            ),
          );
        },
      ),
    );
  }
}

/// 通知卡之间的间距（Ardot C1 通知列表 2:1874：卡片间 12）。
const _notificationGap = DesignTokens.spacingMd;

/// 骨架卡高度：内距 16×2、标题一行与正文两行（Ardot 通知卡 37:1111）。
const _notificationSkeletonHeight = 96.0;
