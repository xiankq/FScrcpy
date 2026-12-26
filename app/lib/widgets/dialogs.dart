import 'package:fscrcpy/widgets/single_line_text.dart';
import 'package:fscrcpy/styles/generated/design_tokens.g.dart';
import 'package:fscrcpy/styles/motion.dart';
import 'package:fscrcpy/styles/theme.dart';
import 'package:fscrcpy/widgets/banner.dart';
import 'package:fscrcpy/widgets/buttons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:fscrcpy/core/errors/failure_message.dart';
import 'package:fscrcpy/widgets/overlays.dart';
import 'package:fscrcpy/styles/locale.dart';

export 'package:fscrcpy/widgets/banner.dart' show BannerTone;

/// 提示里的下一步，例如「查看」。
typedef FeedbackAction = ({String label, VoidCallback onPressed});

void feedback(
  BuildContext context,
  String message, {
  BannerTone tone = BannerTone.info,
  FeedbackAction? action,
  FeedbackAction? secondary,
}) {
  showFeedback(
    ScaffoldMessenger.of(context),
    message,
    tone: tone,
    action: action,
    secondary: secondary,
    animationStyle: reduceMotionOf(context) ? AnimationStyle.noAnimation : null,
  );
}

final _queuedFeedback = Expando<Set<(String, BannerTone)>>();

/// 同一窗口的相同提示只保留一条，直到它退出。
ScaffoldFeatureController<SnackBar, SnackBarClosedReason>? showFeedback(
  ScaffoldMessengerState messenger,
  String message, {
  BannerTone tone = BannerTone.info,
  FeedbackAction? action,
  FeedbackAction? secondary,
  Widget? leading,
  AnimationStyle? animationStyle,
}) {
  final queued = _queuedFeedback[messenger] ??= {};
  final key = (message, tone);
  if (queued.contains(key)) return null;
  FeedbackAction? dismissing(FeedbackAction? action) => action == null
      ? null
      : (
          label: action.label,
          onPressed: () {
            messenger.hideCurrentSnackBar();
            action.onPressed();
          },
        );
  final notice = messenger.showSnackBar(
    appSnackBar(
      message,
      tone: tone,
      action: dismissing(action),
      secondary: dismissing(secondary),
      leading: leading,
    ),
    snackBarAnimationStyle: animationStyle ?? bannerAnimationStyle,
  );
  queued.add(key);
  notice.closed.then<void>((_) {
    queued.remove(key);
  });
  return notice;
}

/// 文字反馈以横幅呈现；停留时长随语气（信息、成功 3 秒，警告 5 秒，错误 6 秒）。
/// 带下一步时至少停留 6 秒，来得及点。
SnackBar appSnackBar(
  String message, {
  BannerTone tone = BannerTone.info,
  FeedbackAction? action,
  FeedbackAction? secondary,
  Widget? leading,
}) {
  Widget button(FeedbackAction action) => AppButton(
    role: AppButtonRole.text,
    size: AppButtonSize.section,
    label: action.label,
    onPressed: action.onPressed,
  );
  return BannerSnackBar(
    duration: action == null ? tone.duration : BannerTone.error.duration,
    content: AppBanner(
      message: message,
      tone: tone,
      leading: leading,
      action: switch ((secondary, action)) {
        (_, null) => null,
        (null, final action?) => button(action),
        (final secondary?, final action?) => Row(
          mainAxisSize: MainAxisSize.min,
          children: [button(secondary), button(action)],
        ),
      },
    ),
  );
}

Future<T?> performAction<T>(
  BuildContext context,
  Future<T> Function() action, {
  String? success,
  String? failure,
}) async {
  try {
    final result = await action();
    if (context.mounted && success != null) {
      feedback(context, success, tone: BannerTone.success);
    }
    return result;
  } catch (error) {
    if (context.mounted) {
      feedback(
        context,
        failureMessage(error, fallback: failure ?? l10n.commonActionFailed),
        tone: BannerTone.error,
      );
    }
    return null;
  }
}

Future<String?> askText(
  BuildContext context, {
  required String title,
  String initial = '',
  String? label,
  String? action,
  int lines = 1,
}) => showAppDialog<String>(
  context: context,
  builder: (_) => _TextDialog(
    title: title,
    initial: initial,
    label: label,
    action: action ?? context.l10n.commonSave,
    lines: lines,
  ),
);

class _TextDialog extends StatefulWidget {
  const _TextDialog({
    required this.title,
    required this.initial,
    required this.label,
    required this.action,
    required this.lines,
  });

  final String title, initial, action;
  final String? label;
  final int lines;

  @override
  State<_TextDialog> createState() => _TextDialogState();
}

class _TextDialogState extends State<_TextDialog> {
  late final controller = TextEditingController(text: widget.initial);

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AppAlertDialog(
    title: Text(widget.title),
    content: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (widget.label != null) ...[
          ExcludeSemantics(child: Text(widget.label!)),
          const SizedBox(height: DesignTokens.spacingSm),
        ],
        Semantics(
          label: widget.label,
          child: TextField(
            controller: controller,
            autofocus: true,
            minLines: widget.lines,
            maxLines: widget.lines + 3,
            onSubmitted: (s) {
              if (s.trim().isNotEmpty) Navigator.pop(context, s.trim());
            },
          ),
        ),
      ],
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: SingleLineText(context.l10n.commonCancel),
      ),
      FilledButton(
        onPressed: () {
          if (controller.text.trim().isNotEmpty) {
            Navigator.pop(context, controller.text.trim());
          }
        },
        child: SingleLineText(widget.action),
      ),
    ],
  );
}

/// 确认框：取消为次要胶囊，确认为主要胶囊；[danger] 时确认为 `destructive` 实色白字。
/// 文字参数传 `(l10n) => l10n.xxx`，在对话框里按当前界面语言生成，打开期间切换语言也跟着换。
Future<bool> confirm(
  BuildContext context,
  Localized title,
  Localized message, {
  Localized? action,
  Localized? dismiss,
  bool danger = false,
}) async =>
    await showAppDialog<bool>(
      context: context,
      builder: (context) => AppAlertDialog(
        glass: true,
        title: Text(title(context.l10n)),
        content: Text(message(context.l10n)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: SingleLineText(
              dismiss == null
                  ? context.l10n.commonCancel
                  : dismiss(context.l10n),
            ),
          ),
          FilledButton(
            style: danger ? destructiveFilledStyle(context) : null,
            onPressed: () => Navigator.pop(context, true),
            child: SingleLineText(
              action == null
                  ? context.l10n.commonConfirm
                  : action(context.l10n),
            ),
          ),
        ],
      ),
    ) ??
    false;

/// 确认框主位置上的危险动作：`destructive` 实色、白色标签。
ButtonStyle destructiveFilledStyle(BuildContext context) =>
    FilledButton.styleFrom(
      backgroundColor: AppColors.of(context).destructive,
      foregroundColor: DesignTokens.colorOnMedia,
    );
