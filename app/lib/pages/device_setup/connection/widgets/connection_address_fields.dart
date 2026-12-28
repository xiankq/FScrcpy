import 'package:flutter/services.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:material_ui/material_ui.dart';
import 'package:fscrcpy/styles/locale.dart';
import 'package:fscrcpy/core/devices/connection_validation.dart';
import 'package:fscrcpy/styles/generated/design_tokens.g.dart';
import 'package:fscrcpy/styles/theme.dart';
import 'package:fscrcpy/widgets/input_field.dart';

/// 地址与端口并排所需的最小宽度（按 1 倍字号计）；不足时改为纵排（Ardot 2:2468）。
const _sideBySideMinWidth = 275.0;

/// 连接表单字段（Ardot 2:828、2:927）：地址与端口 2:1 并排、间距 12，字段之间 16，
/// 字段下方为 `subheadline` 次要色说明。
class ConnectionAddressFields extends HookWidget {
  const ConnectionAddressFields({
    super.key,
    required this.address,
    required this.port,
    required this.pairingCode,
    required this.pairing,
    required this.legacyTcp,
    required this.enabled,
    required this.onAddressChanged,
  });

  final TextEditingController address;
  final TextEditingController port;
  final TextEditingController pairingCode;
  final bool pairing;
  final bool legacyTcp;
  final bool enabled;
  final ValueChanged<String> onAddressChanged;

  @override
  Widget build(BuildContext context) {
    final focus = (
      address: useFocusNode(),
      port: useFocusNode(),
      pairingCode: useFocusNode(),
    );
    final colors = AppColors.of(context);
    final type = AppTypography.of(context);
    final addressField = AppTextField(
      focusNode: focus.address,
      controller: address,
      label: pairing
          ? context.l10n.setupPhoneAddress
          : context.l10n.setupIpOrHost,
      validator: validateAddress,
      enabled: enabled,
      hintText: '192.168.1.8',
      autocorrect: false,
      onChanged: onAddressChanged,
      inputFormatters: [
        TextInputFormatter.withFunction((previous, next) {
          final replaced = previous.selection.isValid
              ? previous.selection.end - previous.selection.start
              : 0;
          if (!next.composing.isCollapsed ||
              next.text.length - previous.text.length + replaced <= 1) {
            return next;
          }
          final input = next.text;
          // 仅拆分完整粘贴或一次输入的地址，不把 IPv6 最后一段当成端口。
          final pair = RegExp(r'^(\[[^\]]+\]|[^:]+):([0-9]{1,5})$')
              .firstMatch(input.trim());
          if (pair != null &&
              validateAddress(pair[1]) == null &&
              validatePort(pair[2]) == null) {
            final host = pair[1]!;
            port.text = pair[2]!;
            return TextEditingValue(
              text: host,
              selection: TextSelection.collapsed(offset: host.length),
            );
          }
          return next;
        }),
      ],
    );
    final portField = AppTextField(
      focusNode: focus.port,
      controller: port,
      label: pairing
          ? context.l10n.setupPairingPort
          : context.l10n.setupConnectionPort,
      validator: validatePort,
      enabled: enabled,
      keyboardType: TextInputType.number,
      inputFormatters: [
        FilteringTextInputFormatter.digitsOnly,
        LengthLimitingTextInputFormatter(5),
      ],
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          pairing
              ? context.l10n.setupPairingCodeHint
              : legacyTcp
              ? context.l10n.setupLegacyTcpHint
              : context.l10n.setupWirelessHint,
          style: type.subheadline.copyWith(color: colors.textSecondary),
        ),
        const SizedBox(height: DesignTokens.spacingLg),
        LayoutBuilder(
          builder: (context, constraints) {
            final scale = MediaQuery.textScalerOf(context).scale(1);
            return constraints.maxWidth < _sideBySideMinWidth * scale
                ? Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      addressField,
                      const SizedBox(height: DesignTokens.spacingLg),
                      portField,
                    ],
                  )
                : Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(flex: 2, child: addressField),
                      const SizedBox(width: DesignTokens.spacingMd),
                      Expanded(child: portField),
                    ],
                  );
          },
        ),
        if (pairing) ...[
          const SizedBox(height: DesignTokens.spacingLg),
          AppTextField(
            focusNode: focus.pairingCode,
            autofocus:
                enabled && address.text.isNotEmpty && port.text.isNotEmpty,
            controller: pairingCode,
            label: context.l10n.setupPairingCodeLabel,
            enabled: enabled,
            keyboardType: TextInputType.number,
            maxLength: 6,
            validator: (value) => RegExp(r'^\d{6}$').hasMatch(value ?? '')
                ? null
                : context.l10n.setupPairingCodeInvalid,
          ),
        ],
      ],
    );
  }
}
