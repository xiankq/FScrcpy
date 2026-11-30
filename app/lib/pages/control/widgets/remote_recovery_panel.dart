import 'package:material_ui/material_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:fscrcpy/pages/control/remote_presentation.dart';
import 'package:fscrcpy/pages/control/widgets/remote_opening_view.dart';
import 'package:fscrcpy/styles/generated/design_tokens.g.dart';
import 'package:fscrcpy/styles/theme.dart';
import 'package:fscrcpy/widgets/buttons.dart';
import 'package:fscrcpy/widgets/overlays.dart';
import 'package:fscrcpy/styles/locale.dart';

/// 画面上的恢复横幅最宽 340，不遮住整个画面。
const _bannerMaxWidth = 340.0;

class RemoteRecoveryPanel extends StatelessWidget {
  const RemoteRecoveryPanel({
    super.key,
    required this.presentation,
    required this.independent,
    required this.onManageActivities,
    required this.onContinueOnPhoneScreen,
    required this.onCloseUnknownAppLaunch,
    required this.onRetry,
    this.waitingForFirstFrame = false,
    this.onReturn,
    this.deviceLabel,
  });

  final RemotePresentation presentation;
  final bool independent;
  final VoidCallback onManageActivities;
  final VoidCallback onContinueOnPhoneScreen;
  final VoidCallback onCloseUnknownAppLaunch;
  final VoidCallback? onRetry;
  final bool waitingForFirstFrame;
  final VoidCallback? onReturn;

  /// 首帧失败的阶段卡片中「已连接」后的设备名。
  final String? deviceLabel;

  String _title(AppLocalizations l10n) => waitingForFirstFrame
      ? independent
            ? l10n.controlAppWindowOpenFailedTitle
            : l10n.controlPhoneScreenOpenFailedTitle
      : presentation.sessionEnded
      ? l10n.controlSessionEnded
      : presentation.qualityRetryable
      ? l10n.controlAdjustIncomplete
      : presentation.paused
      ? l10n.controlPaused
      : l10n.controlScreenOpenFailedTitle;

  String _retryLabel(AppLocalizations l10n) => presentation.qualityRetryable
      ? l10n.controlSettingsTitle
      : waitingForFirstFrame &&
            (presentation.appLaunchUnknown || presentation.stateUnverified)
      ? l10n.controlRecheck
      : presentation.appLaunchUnknown
      ? l10n.controlReadOnlyCheck
      // 原会话已关闭或核验确认已结束，按钮会重新打开画面。
      : presentation.appLaunchClosed || presentation.sessionEnded
      ? l10n.controlReopen
      : waitingForFirstFrame
      ? l10n.commonRetry
      : l10n.controlCheckConnection;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final type = AppTypography.of(context);
    // 首帧失败在页面底上原位显示：重试为唯一主动作，其余为次要胶囊；
    // 画面上的横幅用区块尺寸的文字按钮，避免遮住画面。
    final size = waitingForFirstFrame
        ? AppButtonSize.dock
        : AppButtonSize.section;
    final secondary = waitingForFirstFrame
        ? AppButtonRole.secondaryOnPage
        : AppButtonRole.text;
    Widget action(String label, VoidCallback callback) => AppButton(
      label: label,
      size: size,
      role: secondary,
      onPressed: presentation.connecting ? null : callback,
    );
    final retry = onRetry == null
        ? null
        : AppButton(
            label: _retryLabel(context.l10n),
            size: size,
            role: waitingForFirstFrame ? AppButtonRole.primary : secondary,
            icon: waitingForFirstFrame ? AppIcons.refresh : null,
            onPressed: presentation.connecting ? null : onRetry,
          );
    final actions = [
      if (presentation.errorCode == 'resource_busy')
        action(context.l10n.controlManageActivities, onManageActivities),
      if (independent &&
          presentation.error != null &&
          !presentation.qualityRetryable &&
          !presentation.appLaunchUnknown &&
          !presentation.stateUnverified)
        action(context.l10n.controlMoveToPhoneScreen, onContinueOnPhoneScreen),
      if (presentation.appLaunchUnknown)
        action(context.l10n.controlCloseLaunchRecord, onCloseUnknownAppLaunch),
      if (!waitingForFirstFrame) ?retry,
      if (waitingForFirstFrame && onReturn != null)
        AppButton(
          label: context.l10n.commonClose,
          size: size,
          role: AppButtonRole.secondaryOnPage,
          onPressed: onReturn,
        ),
    ];
    final message =
        presentation.error ?? context.l10n.controlResumesAfterReconnect;

    if (waitingForFirstFrame) {
      // 首帧失败在等待原位显示（Ardot R1 9:858）：示意屏中央为失败标记，下方原因与阶段卡片，
      // 底部「重试」为唯一主动作，其余为次要胶囊。
      final buttons = [?retry, ...actions];
      return RemoteOpeningLayout(
        scrollKey: const ValueKey('remote-recovery-content'),
        phone: const RemotePhoneMock(child: RemoteOpeningFailureMark()),
        title: _title(context.l10n),
        detail: Semantics(
          liveRegion: true,
          child: Text(
            message,
            textAlign: TextAlign.center,
            style: type.subheadline.copyWith(color: colors.textSecondary),
          ),
        ),
        steps: remoteOpeningSteps(
          presentation,
          deviceLabel: deviceLabel ?? context.l10n.controlPhone,
          failed: true,
        ),
        footer: buttons.isEmpty
            ? null
            : Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: DesignTokens.spacingSm,
                children: [
                  for (final button in buttons)
                    SizedBox(width: double.infinity, child: button),
                ],
              ),
      );
    }

    // 画面上的恢复提示是横幅：圆角 24、内距 18/12、`label` 标题（design.md「菜单、确认框与抽屉」）。
    return Align(
      alignment: Alignment.topCenter,
      child: SafeArea(
        minimum: const EdgeInsets.fromLTRB(
          DesignTokens.spacingLg,
          DesignTokens.spacingSm,
          DesignTokens.spacingLg,
          0,
        ),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: _bannerMaxWidth),
          child: ContentSurface(
            key: const ValueKey('remote-recovery-content'),
            radius: DesignTokens.componentBannerRounded,
            padding: EdgeInsets.fromLTRB(
              DesignTokens.componentBannerPadding,
              DesignTokens.spacingMd,
              DesignTokens.componentBannerPadding,
              actions.isEmpty ? DesignTokens.spacingMd : DesignTokens.spacingXs,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Semantics(
                  liveRegion: true,
                  child: Row(
                    spacing: DesignTokens.spacingSm,
                    children: [
                      Icon(
                        presentation.paused
                            ? LucideIcons.pause
                            : LucideIcons.monitorOff,
                        size: DesignTokens.componentSectionGlyphSize,
                        color: colors.primary,
                      ),
                      Expanded(
                        child: Text(_title(context.l10n), style: type.label),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: DesignTokens.spacingXxs),
                Text(
                  message,
                  style: type.footnote.copyWith(color: colors.textSecondary),
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                ),
                if (actions.isNotEmpty)
                  Align(
                    alignment: AlignmentDirectional.centerEnd,
                    child: Wrap(
                      alignment: WrapAlignment.end,
                      children: actions,
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
