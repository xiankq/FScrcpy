import 'package:flutter/foundation.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:fscrcpy/styles/locale.dart';
import 'package:fscrcpy/core/devices/models/device_setup_receipt.dart';
import 'package:fscrcpy/core/errors/request_failure.dart';
import 'package:fscrcpy/styles/generated/design_tokens.g.dart';
import 'package:fscrcpy/styles/theme.dart';
import 'package:fscrcpy/widgets/buttons.dart';
import 'package:fscrcpy/widgets/content.dart';
import 'package:fscrcpy/widgets/content_arrival.dart';
import 'package:fscrcpy/widgets/desktop_window_frame.dart';

import 'connection_failure_note.dart';

/// 连接过程正文的纵向位置：居中略偏上（与空态同为纵向 40%）。
const _contentAlignment = Alignment(0, -.2);

/// 并排的两个底部按钮在字号超过此倍数时改为纵排（design.md「文字」：横排可改为纵排）。
const _stackedButtonsScale = 1.5;

/// 连接过程（Ardot 2:965、9:264、2:2801）：全屏、无页头；中央为本机与手机的连线，
/// 下方 `large-title` 标题和 `subheadline` 阶段文字，底部为停靠尺寸按钮。
class ConnectionAttemptStatus extends StatelessWidget {
  const ConnectionAttemptStatus({
    super.key,
    required this.busy,
    required this.checking,
    required this.cancelling,
    required this.address,
    required this.paired,
    required this.pairing,
    required this.legacyTcp,
    required this.onCancel,
    required this.onEdit,
    required this.onRetry,
    required this.onRecheck,
    this.onRestart,
    this.awaitingApproval = false,
    this.failure,
  });

  final bool busy, checking, cancelling, paired, pairing, legacyTcp;

  /// 手机正在显示授权提示，等用户点「允许」。
  final bool awaitingApproval;

  /// 结束本次握手并立即重新发起，让手机再次显示授权提示。
  final VoidCallback? onRestart;
  final String address;
  final SetupIssue? failure;
  final VoidCallback onCancel, onEdit, onRetry, onRecheck;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final type = AppTypography.of(context);
    final code = failure?.code ?? '';
    final identityMismatch =
        code == 'device_identity_mismatch' || code == 'identity_mismatch';
    // 连到了运行本应用的这部手机：重试也还是自己，只能返回修改目标。
    final selfDevice = code == 'self_device';
    final needsCheck =
        code.contains('unknown') ||
        code.contains('unconfirmed') ||
        code == 'configuration_unverified';
    final pending = busy || checking || cancelling;
    final approving = busy && awaitingApproval && !cancelling;
    final title = cancelling
        ? context.l10n.setupCancellingConnection
        : approving
        ? context.l10n.setupTapAllowOnPhone
        : pending
        ? context.l10n.setupConnecting
        : needsCheck
        ? context.l10n.setupCheckConnection
        : context.l10n.setupConnectionFailed;
    final subtitle = approving
        ? context.l10n.setupApprovalPrompt
        : switch ((
            pending,
            checking,
            cancelling,
            pairing,
            identityMismatch,
            needsCheck,
          )) {
            (true, _, true, _, _, _) => context.l10n.setupEndingAttempt,
            (true, true, _, _, _, _) => context.l10n.setupVerifyingConnection,
            (true, _, _, true, _, _) => context.l10n.setupPairingAndLocating,
            (true, _, _, _, _, _) => context.l10n.setupEstablishing,
            (_, _, _, _, true, _) => context.l10n.setupIdentityMismatch,
            (_, _, _, _, _, true) => context.l10n.setupConnectedUnconfirmed,
            _ => connectionFailureMessage(
              RequestFailure(code, failure?.message ?? ''),
              pairing: pairing && !paired,
              legacyTcp: legacyTcp,
            ),
          };
    final stage = approving
        ? _DiagramStage.attention
        : pending
        ? _DiagramStage.connecting
        : identityMismatch || needsCheck
        ? _DiagramStage.attention
        : _DiagramStage.failed;
    final retry = !pending && !identityMismatch && !selfDevice && !paired;
    final stacked =
        MediaQuery.textScalerOf(context).scale(1) > _stackedButtonsScale;
    final primary = AppButton(
      role: AppButtonRole.primary,
      expand: true,
      onPressed: retry
          ? needsCheck
                ? onRecheck
                : onRetry
          : onEdit,
      label: retry
          ? needsCheck
                ? context.l10n.setupRecheck
                : context.l10n.setupRetryConnection
          : context.l10n.setupGoBackEdit,
    );
    final edit = AppButton(
      role: AppButtonRole.secondaryOnPage,
      expand: true,
      onPressed: onEdit,
      icon: LucideIcons.pencil,
      label: context.l10n.setupGoBackEdit,
    );
    final cancel = AppButton(
      role: AppButtonRole.secondaryOnPage,
      expand: true,
      onPressed: cancelling ? null : onCancel,
      icon: LucideIcons.x,
      label: context.l10n.setupCancelConnection,
    );
    final restart = AppButton(
      role: AppButtonRole.primary,
      expand: true,
      onPressed: onRestart,
      icon: AppIcons.refresh,
      label: context.l10n.setupRecheck,
    );
    final Widget actions = approving && onRestart != null
        ? stacked
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    restart,
                    const SizedBox(
                      height: DesignTokens.componentAlertActionsGap,
                    ),
                    cancel,
                  ],
                )
              : Row(
                  children: [
                    Expanded(child: cancel),
                    const SizedBox(
                      width: DesignTokens.componentAlertActionsGap,
                    ),
                    Expanded(child: restart),
                  ],
                )
        : pending
        ? cancel
        : !retry
        ? primary
        : stacked
        ? Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              primary,
              const SizedBox(height: DesignTokens.componentAlertActionsGap),
              edit,
            ],
          )
        : Row(
            children: [
              Expanded(child: edit),
              const SizedBox(width: DesignTokens.componentAlertActionsGap),
              Expanded(child: primary),
            ],
          );
    return Scaffold(
      backgroundColor: colors.page,
      body: DesktopStage(
        child: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                maxWidth: DesignTokens.componentPageMaxWidth,
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: DesignTokens.componentPagePadding,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(
                      child: LayoutBuilder(
                        builder: (context, constraints) => Align(
                          alignment: _contentAlignment,
                          child: SingleChildScrollView(
                            padding: const EdgeInsets.symmetric(
                              vertical: DesignTokens.spacingSm,
                            ),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                ConstrainedBox(
                                  constraints: BoxConstraints(
                                    maxHeight:
                                        constraints.maxHeight /
                                        (2 *
                                            MediaQuery.textScalerOf(context)
                                                .scale(1)),
                                  ),
                                  child: _ConnectionDiagram(stage: stage),
                                ),
                                const SizedBox(
                                  height: DesignTokens.spacingXxxl,
                                ),
                                ContentArrival(
                                  state: title,
                                  child: Semantics(
                                    liveRegion: true,
                                    label: address.isEmpty ? null : address,
                                    child: Text(
                                      title,
                                      style: type.largeTitle,
                                      textAlign: TextAlign.center,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: DesignTokens.spacingSm),
                                Semantics(
                                  liveRegion: pending,
                                  child: Text(
                                    subtitle,
                                    style: type.subheadline,
                                    textAlign: TextAlign.center,
                                  ),
                                ),
                                if (!pending && identityMismatch) ...[
                                  const SizedBox(
                                    height: DesignTokens.spacingSm,
                                  ),
                                  Text(
                                    context.l10n.setupNotSavedPhone,
                                    textAlign: TextAlign.center,
                                    style: type.subheadline.copyWith(
                                      color: colors.textSecondary,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                    Padding(
                      // 底部固定动作：底边留出安全区和 8（design.md「页面结构」）。
                      padding: const EdgeInsets.only(
                        top: DesignTokens.spacingSm,
                        bottom: DesignTokens.spacingSm,
                      ),
                      child: actions,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

enum _DiagramStage { connecting, failed, attention }

/// 连接示意（Ardot 37:2557）各部件尺寸。
const _hostSize = 72.0;
const _hostRounded = DesignTokens.roundedLg;
const _hostGlyphSize = 32.0;
const _slotSize = 32.0;
const _lineWidth = 32.0;
const _lineHeight = 3.0;
const _phoneWidth = 64.0;
const _phoneHeight = 112.0;
const _phoneRounded = DesignTokens.roundedMd;
const _phoneBorder = 2.0;

class _ConnectionDiagram extends StatelessWidget {
  const _ConnectionDiagram({required this.stage});

  final _DiagramStage stage;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final label = AppTypography.of(context).footnote
        .copyWith(color: colors.textSecondary);
    final connecting = stage == _DiagramStage.connecting;
    Widget line(Color color) => Container(
      width: _lineWidth,
      height: _lineHeight,
      decoration: ShapeDecoration(color: color, shape: const StadiumBorder()),
    );
    final slot = switch (stage) {
      _DiagramStage.connecting => const ExcludeSemantics(
        child: ContentLoadingIndicator(),
      ),
      _DiagramStage.failed => Icon(
        LucideIcons.circleX,
        size: DesignTokens.componentBarGlyphSize,
        color: colors.destructive,
      ),
      _DiagramStage.attention => Icon(
        LucideIcons.triangleAlert,
        size: DesignTokens.componentBarGlyphSize,
        color: colors.warning,
      ),
    };
    return FittedBox(
      fit: BoxFit.scaleDown,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: _hostSize,
                height: _hostSize,
                decoration: ShapeDecoration(
                  color: colors.card,
                  shape: const RoundedSuperellipseBorder(
                    borderRadius: BorderRadius.all(
                      Radius.circular(_hostRounded),
                    ),
                  ),
                ),
                child: Icon(
                  switch (defaultTargetPlatform) {
                    .android || .iOS =>
                      MediaQuery.sizeOf(context).shortestSide >= 600
                          ? LucideIcons.tablet
                          : LucideIcons.smartphone,
                    _ => LucideIcons.monitor,
                  },
                  size: _hostGlyphSize,
                  color: colors.text,
                ),
              ),
              const SizedBox(width: DesignTokens.spacingMd),
              line(connecting ? colors.primary : colors.separator),
              const SizedBox(width: DesignTokens.spacingSm),
              Container(
                width: _slotSize,
                height: _slotSize,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: colors.card,
                  shape: BoxShape.circle,
                ),
                child: slot,
              ),
              const SizedBox(width: DesignTokens.spacingSm),
              line(connecting ? colors.primaryContainer : colors.separator),
              const SizedBox(width: DesignTokens.spacingMd),
              Container(
                width: _phoneWidth,
                height: _phoneHeight,
                decoration: ShapeDecoration(
                  color: DesignTokens.colorDeviceScreen,
                  shape: RoundedSuperellipseBorder(
                    side: BorderSide(
                      color: colors.outline,
                      width: _phoneBorder,
                    ),
                    borderRadius: const BorderRadius.all(
                      Radius.circular(_phoneRounded),
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: DesignTokens.spacingSm),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                width: _hostSize,
                child: Text(
                  context.l10n.setupThisDevice,
                  style: label,
                  textAlign: TextAlign.center,
                ),
              ),
              const SizedBox(
                width:
                    2 * DesignTokens.spacingMd +
                    2 * _lineWidth +
                    2 * DesignTokens.spacingSm +
                    _slotSize,
              ),
              SizedBox(
                width: _phoneWidth,
                child: Text(
                  context.l10n.setupPhone,
                  style: label,
                  textAlign: TextAlign.center,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
