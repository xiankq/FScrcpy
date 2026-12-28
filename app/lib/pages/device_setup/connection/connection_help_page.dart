import 'package:material_ui/material_ui.dart';
import 'package:fscrcpy/styles/generated/design_tokens.g.dart';
import 'package:fscrcpy/styles/locale.dart';
import 'package:fscrcpy/widgets/content.dart';
import 'package:fscrcpy/widgets/grouped_list.dart';
import 'package:fscrcpy/widgets/list_row.dart';
import 'package:fscrcpy/widgets/numbered_steps.dart';
import 'package:fscrcpy/widgets/page_frame.dart';
import 'package:fscrcpy/widgets/section_title.dart';

import 'models/add_device_mode.dart';

/// 连接帮助。各品牌的菜单层级不同，步骤统一用「设置」里的搜索；
/// 只有搜索解决不了的差别才按品牌列出。
class ConnectionHelpPage extends StatelessWidget {
  const ConnectionHelpPage({
    super.key,
    required this.mode,
    required this.legacyTcp,
  });
  final AddDeviceMode mode;
  final bool legacyTcp;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final byAddress = mode == AddDeviceMode.ip;
    final usb = mode == AddDeviceMode.usb;
    return PageFrame(
      title: byAddress
          ? l10n.setupIpHelp
          : usb
          ? l10n.setupUsbHelpTitle
          : l10n.setupHelpTitle,
      onBack: () => Navigator.pop(context),
      child: GroupedListView(
        padding: const EdgeInsets.fromLTRB(
          DesignTokens.componentPagePadding,
          DesignTokens.spacingMd,
          DesignTokens.componentPagePadding,
          DesignTokens.componentPagePadding,
        ),
        children: [
          ContentPanel(
            child: NumberedSteps(
              byAddress
                  ? [
                      legacyTcp
                          ? l10n.setupIpHelpStep1Legacy
                          : l10n.setupIpHelpStep1,
                      l10n.setupIpHelpStep2,
                      l10n.setupIpHelpStep3,
                    ]
                  : [
                      l10n.setupHelpStepDeveloper,
                      if (usb)
                        l10n.setupHelpStepUsb
                      else ...[
                        l10n.setupHelpStepWireless,
                        if (mode == AddDeviceMode.qr)
                          l10n.setupQrStepScan
                        else
                          l10n.setupPairingCodeHint,
                      ],
                    ],
            ),
          ),
          SectionTitle(l10n.setupHelpBrands),
          SettingsGroup(
            separatorIndent: DesignTokens.spacingLg,
            children: [
              for (final (brand, note) in [
                (l10n.setupHelpXiaomi, l10n.setupHelpXiaomiNote),
                (l10n.setupHelpOppo, l10n.setupHelpOppoNote),
                (l10n.setupHelpVivo, l10n.setupHelpVivoNote),
                (l10n.setupHelpSamsung, l10n.setupHelpSamsungNote),
                (l10n.setupHelpHuawei, l10n.setupHelpHuaweiNote),
              ])
                _BrandHelp(brand: brand, note: note, expanded: usb),
            ],
          ),
        ],
      ),
    );
  }
}

class _BrandHelp extends StatefulWidget {
  const _BrandHelp({
    required this.brand,
    required this.note,
    required this.expanded,
  });
  final String brand;
  final String note;
  final bool expanded;

  @override
  State<_BrandHelp> createState() => _BrandHelpState();
}

class _BrandHelpState extends State<_BrandHelp> {
  late bool expanded = widget.expanded;

  @override
  Widget build(BuildContext context) => Semantics(
    expanded: expanded,
    child: AppListRow(
      title: Text(widget.brand),
      subtitle: expanded ? Text(widget.note) : null,
      subtitleMaxLines: null,
      trailing: RotatedBox(
        quarterTurns: expanded ? 3 : 1,
        child: const Icon(
          AppIcons.forward,
          size: DesignTokens.componentChevronSize,
        ),
      ),
      onTap: () => setState(() => expanded = !expanded),
    ),
  );
}
