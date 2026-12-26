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
    return PageFrame(
      title: byAddress ? l10n.setupIpHelp : l10n.setupHelpTitle,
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
                      l10n.setupHelpStepWireless,
                      if (mode != AddDeviceMode.usb) l10n.setupHelpStepPair,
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
                AppListRow(
                  title: Text(brand),
                  subtitle: Text(note),
                  subtitleMaxLines: null,
                ),
            ],
          ),
        ],
      ),
    );
  }
}
