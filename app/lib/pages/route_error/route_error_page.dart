import 'package:fscrcpy/widgets/page_chrome.dart';
import 'package:fscrcpy/router/app_router.dart';
import 'package:fscrcpy/router/mobile_remote_capabilities.dart';
import 'package:fscrcpy/router/remote_windows.dart';
import 'package:fscrcpy/widgets/page_frame.dart';
import 'package:material_ui/material_ui.dart';
import 'package:fscrcpy/styles/locale.dart';
import 'package:fscrcpy/styles/generated/design_tokens.g.dart';
import 'package:fscrcpy/widgets/buttons.dart';
import 'package:fscrcpy/widgets/content.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

class RouteErrorPage extends StatelessWidget {
  const RouteErrorPage({super.key, required this.message, this.onRetry});
  final String message;
  final VoidCallback? onRetry;
  @override
  Widget build(BuildContext context) {
    final pane = RemoteWindowScope.of(context)?.pane;
    final mobile = MobileRemoteScope.maybeOf(context);
    return PageFrame(
      title: context.l10n.pagesRouteErrorTitle,
      child: PageChromeBody(
        child: EmptyContent(
          icon: LucideIcons.fileQuestionMark,

          scene: EmptyScene.alert,
          title: context.l10n.pagesRouteErrorMessage,
          message: message,
          action: Column(
            mainAxisSize: MainAxisSize.min,
            spacing: DesignTokens.spacingSm,
            children: [
              AppButton(
                role: AppButtonRole.primary,
                onPressed: mobile != null
                    ? () => mobile.close()
                    : pane == null
                    ? () => const DevicesRoute().go(context)
                    : () => RemoteWindows.maybeOf(context)?.remove(pane),
                label: pane == null && mobile == null
                    ? context.l10n.pagesBackToDevices
                    : context.l10n.pagesCloseWindow,
              ),
              if (onRetry != null)
                AppButton(
                  role: AppButtonRole.secondaryOnPage,
                  onPressed: onRetry,
                  label: context.l10n.pagesReload,
                ),
            ],
          ),
        ),
      ),
    );
  }
}
