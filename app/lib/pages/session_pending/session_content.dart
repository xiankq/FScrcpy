import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:fscrcpy/styles/locale.dart';
import 'package:fscrcpy/styles/generated/design_tokens.g.dart';
import 'package:fscrcpy/widgets/buttons.dart';
import 'package:fscrcpy/widgets/content.dart';
import 'package:fscrcpy/widgets/page_chrome.dart';
import 'package:fscrcpy/widgets/page_frame.dart';
import 'package:fscrcpy/widgets/state_note.dart';

import 'package:fscrcpy/widgets/app_session_scope.dart';

class AppSessionContent extends StatelessWidget {
  const AppSessionContent({
    super.key,
    this.title,
    this.root = false,
    required this.child,
  });

  /// 为空时显示应用名称。
  final String? title;
  final bool root;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final session = AppSessionScope.maybeOf(context);
    if (session == null || session.ready) return child;
    return PageFrame(
      title: title ?? context.l10n.appName,
      root: root,
      child: Builder(
        builder: (context) {
          final chrome = PageChromePadding.of(context);
          if (session.failure case final failure?) {
            return ListView(
              padding:
                  chrome +
                  const EdgeInsets.symmetric(
                    horizontal: DesignTokens.componentPagePadding,
                  ),
              children: [
                StateNote(context.text(failure), icon: LucideIcons.circleAlert),
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: AppButton(
                    role: AppButtonRole.secondaryOnPage,
                    size: AppButtonSize.section,
                    onPressed: session.onRetry,
                    label: session.updateRequired
                        ? context.l10n.pagesRetryAfterUpdate
                        : context.l10n.pagesRetry,
                  ),
                ),
              ],
            );
          }
          return Padding(
            padding: chrome,
            child: const Center(child: ContentLoadingIndicator()),
          );
        },
      ),
    );
  }
}
