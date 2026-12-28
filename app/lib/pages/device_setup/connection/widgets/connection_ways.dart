import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:fscrcpy/styles/generated/design_tokens.g.dart';
import 'package:fscrcpy/styles/locale.dart';
import 'package:fscrcpy/widgets/grouped_list.dart';
import 'package:fscrcpy/widgets/list_icon_badge.dart';
import 'package:fscrcpy/widgets/list_row.dart';
import 'package:fscrcpy/widgets/section_title.dart';

import '../models/add_device_mode.dart';

export '../models/add_device_mode.dart';

/// 「其他方式」：列出当前没在用的连接方式，每行说明什么时候该用它。
class ConnectionWays extends StatelessWidget {
  const ConnectionWays({
    super.key,
    required this.current,
    required this.showPairingCode,
    required this.onSelected,
  });

  final AddDeviceMode current;
  final bool showPairingCode;
  final ValueChanged<AddDeviceMode>? onSelected;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    // iOS 不能作 USB 主机，不列出走不通的方式。
    final usb = kIsWeb || defaultTargetPlatform != TargetPlatform.iOS;
    final ways = [
      (
        AddDeviceMode.qr,
        AppIcons.connectionScan,
        l10n.setupWayQrTitle,
        l10n.setupWayQrHint,
      ),
      if (usb)
        (
          AddDeviceMode.usb,
          AppIcons.connectionUsb,
          l10n.setupWayUsbTitle,
          l10n.setupWayUsbHint,
        ),
      if (showPairingCode)
        (
          AddDeviceMode.pairing,
          AppIcons.connectionPairing,
          l10n.setupWayCodeTitle,
          l10n.setupWayCodeHint,
        ),
      (
        AddDeviceMode.ip,
        AppIcons.connectionIp,
        l10n.setupWayIpTitle,
        l10n.setupWayIpHint,
      ),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionTitle(l10n.setupOtherWays),
        SettingsGroup(
          children: [
            for (final (mode, icon, title, hint) in ways)
              if (mode != current)
                AppListRow(
                  key: ValueKey(mode),
                  leading: ListIconBadge(icon: icon),
                  title: Text(title),
                  subtitleMaxLines: null,
                  subtitle: Text(hint),
                  chevron: true,
                  onTap: onSelected == null ? null : () => onSelected!(mode),
                ),
          ],
        ),
      ],
    );
  }
}
