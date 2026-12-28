import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:fscrcpy/styles/locale.dart';
import 'package:fscrcpy/core/devices/device_setup.dart';
import 'package:fscrcpy/core/devices/device_capabilities_provider.dart';
import 'package:fscrcpy/router/app_router.dart';

import 'qr_pairing_notifier.dart';

import 'package:fscrcpy/styles/generated/design_tokens.g.dart';
import 'package:fscrcpy/widgets/buttons.dart';
import 'package:fscrcpy/widgets/content.dart';
import 'package:fscrcpy/widgets/numbered_steps.dart';
import 'package:fscrcpy/widgets/state_note.dart';

/// 添加设备首屏的二维码卡片：左边扫码，右边两步说明；窄窗上下排。
///
/// 离开这种方式时（[active] 为假）返回空，配对尝试随之结束。
Widget? useQrPairingContent(
  BuildContext context,
  WidgetRef ref, {
  required Object scope,
  required bool active,
  required String? deviceId,
  required bool autoGenerate,
  required Future<bool> Function()? prepareConnection,
  required void Function(String, String?) onConnectionPort,
  required ValueChanged<PairingReceipt>? onPaired,
  required VoidCallback onHelp,
  required VoidCallback? onPairingCode,
}) {
  final deviceManagement = ref.watch(deviceManagementProvider);
  final setup = ref.watch(deviceSetupProvider);
  final viewScope = useRef((scope, active))..value = (scope, active);
  final checkingAccess = useValueNotifier(false, [scope, active]);
  final checking = useValueListenable(checkingAccess);
  final provider = qrPairingProvider(deviceId: deviceId, scope: scope);
  bool ownsView() =>
      context.mounted &&
      viewScope.value == (scope, true) &&
      identical(setup, ref.read(deviceSetupProvider)) &&
      identical(deviceManagement, ref.read(deviceManagementProvider));

  Future<void> generate({bool resume = false}) async {
    if (!ownsView() || checkingAccess.value || ref.read(provider).busy) return;
    checkingAccess.value = true;
    try {
      final allowed = await prepareConnection?.call() ?? true;
      if (allowed && ownsView()) {
        final actions = ref.read(provider.notifier);
        if (resume) {
          await actions.resume();
        } else {
          await actions.generate();
        }
      }
    } finally {
      if (ownsView()) checkingAccess.value = false;
    }
  }

  useEffect(() {
    if (active && autoGenerate) {
      Future.microtask(() {
        if (ownsView()) unawaited(generate(resume: true));
      });
    }
    return null;
  }, [scope, active, setup, deviceManagement, autoGenerate]);

  final state = ref.watch(provider);
  if (!active) return null;
  ref.listen(provider.select((state) => state.receipt), (_, paired) {
    if (paired == null) return;
    onPaired?.call(paired);
    if (paired.connected && paired.deviceId != null) {
      WorkspaceRoute(deviceId: paired.deviceId!).pushReplacement(context);
    }
  });
  final paired = state.receipt;
  final waiting = state.busy || checking;
  final code = !state.hasQr && !waiting
      ? Column(
          mainAxisSize: MainAxisSize.min,
          spacing: DesignTokens.spacingSm,
          children: [
            AppButton(
              role: AppButtonRole.primary,
              onPressed: generate,
              icon: AppIcons.refresh,
              label: state.message == null
                  ? context.l10n.setupGenerateQr
                  : context.l10n.setupRegenerate,
            ),
            if (onPairingCode != null)
              AppButton(
                role: AppButtonRole.secondary,
                onPressed: onPairingCode,
                label: context.l10n.setupCodePageTitle,
              ),
          ],
        )
      : SizedBox.square(
          dimension: _qrTileSize,
          child: state.hasQr
              ? DecoratedBox(
                  // 二维码固定在白底上，保证任何主题下都能被手机识别。
                  decoration: const ShapeDecoration(
                    color: DesignTokens.colorOnMedia,
                    shape: _qrShape,
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(DesignTokens.spacingLg),
                    child: QrImageView(
                      data: state.payload!,
                      size: _qrSize,
                      padding: EdgeInsets.zero,
                    ),
                  ),
                )
              : const Center(child: ContentLoadingIndicator()),
        );
  final guide = Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      if (paired == null)
        NumberedSteps([
          context.l10n.setupQrStepOpen,
          context.l10n.setupQrStepScan,
        ]),
      if (state.message != null) ...[
        const SizedBox(height: DesignTokens.spacingMd),
        StateNote(context.text(state.message!)),
      ],
      if (paired != null && paired.deviceId != null && !paired.connected)
        AppButton(
          role: AppButtonRole.secondary,
          onPressed: () => onConnectionPort(paired.address, paired.deviceId),
          label: context.l10n.setupEditConnectionInfo,
        )
      else
        TextButton(
          style: helpButtonStyle(context),
          onPressed: onHelp,
          child: Text(context.l10n.setupHelpEntry),
        ),
    ],
  );
  return ContentPanel(
    child: LayoutBuilder(
      builder: (context, constraints) {
        final scale = MediaQuery.textScalerOf(context).scale(1);
        if (paired != null) return guide;
        return constraints.maxWidth < _sideBySideMinWidth * scale
            ? Column(
                children: [
                  guide,
                  const SizedBox(height: DesignTokens.spacingSm),
                  code,
                ],
              )
            : Row(
                children: [
                  code,
                  const SizedBox(width: DesignTokens.spacingXxl),
                  Expanded(child: guide),
                ],
              );
      },
    ),
  );
}

/// 帮助入口：左对齐的 `button-text`，文字与正文起点对齐，不加箭头（design.md「按钮」）。
ButtonStyle helpButtonStyle(BuildContext context) =>
    AppButton.styleOf(context, role: AppButtonRole.text).copyWith(
      padding: const WidgetStatePropertyAll(EdgeInsets.zero),
      minimumSize: const WidgetStatePropertyAll(
        Size(
          DesignTokens.componentBarButtonSize,
          DesignTokens.componentBarButtonSize,
        ),
      ),
    );

/// 二维码与说明并排所需的最小宽度（按 1 倍字号计）。
const _sideBySideMinWidth = 460.0;
const _qrShape = RoundedSuperellipseBorder(
  borderRadius: BorderRadius.all(Radius.circular(DesignTokens.roundedMd)),
);
const _qrSize = 188.0;
const _qrTileSize = _qrSize + 2 * DesignTokens.spacingLg;
