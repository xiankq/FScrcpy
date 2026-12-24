import 'dart:async';
import 'dart:io';

import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:fscrcpy/widgets/single_line_text.dart';
import 'package:fscrcpy/core/errors/failure_message.dart';
import 'package:fscrcpy/core/platform/app_info.dart';
import 'package:fscrcpy/core/platform/app_release.dart';
import 'package:fscrcpy/core/platform/app_update_provider.dart';
import 'package:fscrcpy/core/platform/platform_capabilities_provider.dart';
import 'package:fscrcpy/core/settings/models/preferences.dart';
import 'package:fscrcpy/core/settings/preferences_notifier.dart';
import 'package:fscrcpy/styles/generated/design_tokens.g.dart';
import 'package:fscrcpy/styles/locale.dart';
import 'package:fscrcpy/styles/theme.dart';
import 'package:fscrcpy/widgets/action_row.dart';
import 'package:fscrcpy/widgets/buttons.dart';
import 'package:fscrcpy/widgets/content.dart';
import 'package:fscrcpy/widgets/dialogs.dart';
import 'package:fscrcpy/widgets/form_controls.dart';
import 'package:fscrcpy/widgets/glass/glass_material.dart';
import 'package:fscrcpy/widgets/glass/glass_preferences.dart';
import 'package:fscrcpy/widgets/grouped_list.dart';
import 'package:fscrcpy/widgets/list_icon_badge.dart';
import 'package:fscrcpy/widgets/list_row.dart';
import 'package:fscrcpy/widgets/overlays.dart';
import 'package:fscrcpy/widgets/page_frame.dart';
import 'package:fscrcpy/widgets/section_title.dart';
import 'package:fscrcpy/widgets/status_tag.dart';
import 'package:url_launcher/url_launcher.dart';

import 'widgets/settings_row.dart';

class AppUpdatesPage extends HookConsumerWidget {
  const AppUpdatesPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final read = ref.watch(appInfoReaderProvider);
    final channel = ref.watch(appUpdateReaderProvider);
    // 读取失败后点「检查」时重新读一次已安装的版本。
    final infoAttempt = useState(0);
    final info = useFuture(useMemoized(read, [read, infoAttempt.value]));
    final releases = useState<List<AppRelease>>([]);
    final checking = useState(false);
    final preferences = ref.watch(preferencesProvider);
    final savingPreviews = useState(false);
    // 检查结果按当前界面语言显示，切换语言后跟着换。
    final status = useState<String Function(AppLocalizations)?>(null);
    final installed = info.data;
    final newer = installed == null
        ? null
        : releases.value
              .where((release) => release.isNewerThan(installed))
              .fold<AppRelease?>(
                null,
                (latest, release) =>
                    latest == null || release.compareTo(latest) > 0
                    ? release
                    : latest,
              );

    void showHistory() {
      Navigator.of(context).push<void>(
        MaterialPageRoute(
          builder: (context) => PageFrame(
            title: context.l10n.settingsUpdateHistoryTitle,
            onBack: () => Navigator.pop(context),
            child: GroupedListView(
              padding: const EdgeInsets.all(DesignTokens.componentPagePadding),
              children: [
                if (releases.value.isEmpty)
                  SettingsGroup(
                    children: [
                      AppListRow(
                        title: Text(
                          installed == null
                              ? context.l10n.settingsNoReleaseRecords
                              : context.l10n.settingsInstalledVersion(
                                  installed.version,
                                ),
                        ),
                        subtitle: Text(
                          channel == null
                              ? context.l10n.settingsUpdateCheckUnavailable
                              : context.l10n.settingsCheckForReleaseNotes,
                        ),
                      ),
                    ],
                  ),
                for (final release in releases.value)
                  Padding(
                    padding: const EdgeInsets.only(
                      bottom: DesignTokens.spacingLg,
                    ),
                    child: _ReleaseCard(
                      release: release,
                      installed:
                          installed != null && release.matches(installed),
                    ),
                  ),
              ],
            ),
          ),
        ),
      );
    }

    Future<void> openChannel(AppRelease release) =>
        performAction(context, () async {
          if (!await launchUrl(
            release.url,
            mode: LaunchMode.externalApplication,
          )) {
            throw StateError('无法打开更新页面。');
          }
        }, failure: context.l10n.settingsOpenUpdatePageFailed);

    Future<void> present(AppRelease latest, AppInfo current) async {
      final result = await showAppDialog<String>(
        context: context,
        builder: (context) => _UpdatePrompt(latest: latest, current: current),
      );
      if (!context.mounted) return;
      if (result == 'history') showHistory();
      if (result == 'open') await openChannel(latest);
    }

    Future<void> check() async {
      if (checking.value) return;
      if (channel == null) {
        status.value = (l10n) => l10n.settingsUpdateCheckUnavailable;
        return;
      }
      checking.value = true;
      status.value = (l10n) => l10n.settingsChecking;
      final AppInfo? current;
      final List<AppRelease> accepted;
      try {
        current = await _installedVersion(read, info);
        accepted = await channel();
      } catch (error, stack) {
        if (!context.mounted) return;
        final reason = switch (error) {
          FormatException() => (
            AppLocalizations l10n,
          ) => l10n.settingsUpdateRecordsUnreadable,
          SocketException() || TimeoutException() => (
            AppLocalizations l10n,
          ) => l10n.settingsUpdateServiceTimeout,
          HttpException() => (
            AppLocalizations l10n,
          ) => l10n.settingsUpdateServiceUnavailable,
          TlsException() => (
            AppLocalizations l10n,
          ) => l10n.settingsUpdateServiceUnverified,
          _ => null,
        };
        status.value = reason ?? (l10n) => l10n.settingsUpdateCheckFailed;
        // 意料之外的错误照常交给全局错误处理，保留堆栈。
        if (reason == null) {
          FlutterError.reportError(
            FlutterErrorDetails(
              exception: error,
              stack: stack,
              library: 'app updates',
            ),
          );
        }
        return;
      } finally {
        if (context.mounted) checking.value = false;
      }
      if (!context.mounted) return;
      if (current == null) infoAttempt.value++;
      AppRelease? latest;
      for (final release in accepted) {
        if ((current == null || release.isNewerThan(current)) &&
            (latest == null || release.compareTo(latest) > 0)) {
          latest = release;
        }
      }
      releases.value = accepted;
      final found = latest;
      status.value = found == null
          ? (current == null
                ? (l10n) => l10n.settingsUpdateCheckFailed
                : (l10n) => l10n.settingsUpToDate)
          : current == null
          ? (l10n) => l10n.settingsUpdateVersionUnknown(found.label)
          : (l10n) => l10n.settingsFoundVersion(found.label);
      if (found != null && current != null) await present(found, current);
    }

    Future<void> setPreviewUpdates(bool enabled) async {
      savingPreviews.value = true;
      try {
        await ref
            .read(preferencesProvider.notifier)
            .update(PreferenceChanges(previewUpdates: enabled));
        // 上次的结果按原来的范围查到，重新检查前不再显示。
        if (context.mounted) {
          releases.value = [];
          status.value = null;
        }
      } catch (error) {
        if (context.mounted) {
          feedback(
            context,
            failureMessage(error, fallback: context.l10n.settingsSaveFailed),
          );
        }
      } finally {
        if (context.mounted) savingPreviews.value = false;
      }
    }

    // 读不到已安装的版本时，最新版本只能交给用户自己判断。
    final latestUnverified = installed != null || releases.value.isEmpty
        ? null
        : releases.value.reduce((a, b) => a.compareTo(b) >= 0 ? a : b);

    return PageFrame(
      title: context.l10n.settingsAboutTitle,
      child: GroupedListView(
        padding: const EdgeInsets.all(DesignTokens.componentPagePadding),
        children: [
          SettingsGroup(
            children: [
              AppListRow(
                leading: const ListIconBadge(
                  icon: LucideIcons.info,
                  backgroundColor: FunctionTone.utility,
                ),
                title: Text(context.l10n.settingsCurrentVersionTitle),
                value: installed == null
                    ? (info.hasError
                          ? context.l10n.settingsReadFailed
                          : context.l10n.settingsReading)
                    : context.l10n.settingsVersionWithBuild(
                        installed.version,
                        installed.buildNumber,
                      ),
              ),
              AppListRow(
                leading: const ListIconBadge(
                  icon: AppIcons.refresh,
                  backgroundColor: FunctionTone.utility,
                ),
                title: Text(context.l10n.settingsCheckForUpdatesTitle),
                subtitle: status.value == null
                    ? null
                    : Text(status.value!(context.l10n)),
                trailing: AppButton(
                  size: AppButtonSize.section,
                  onPressed: checking.value ? null : check,
                  busy: checking.value,
                  label: context.l10n.settingsCheckAction,
                ),
                onTap: checking.value ? null : check,
              ),
              SettingsRow(
                icon: LucideIcons.flaskConical,
                title: context.l10n.settingsPreviewUpdatesTitle,
                subtitle: context.l10n.settingsPreviewUpdatesDescription,
                trailing: ConnectSwitch(
                  value: preferences.values.previewUpdates,
                  onChanged:
                      checking.value ||
                          savingPreviews.value ||
                          preferences.error != null
                      ? null
                      : setPreviewUpdates,
                ),
              ),
              if (newer != null && installed != null)
                ActionRow(
                  icon: AppIcons.download,
                  color: FunctionTone.transfer,
                  title: context.l10n.settingsNewVersionAvailable(newer.label),
                  onTap: () => present(newer, installed),
                ),
              if (latestUnverified case final release?)
                ActionRow(
                  icon: LucideIcons.externalLink,
                  color: FunctionTone.transfer,
                  title: context.l10n.settingsOpenReleaseChannelAction,
                  onTap: () => openChannel(release),
                ),
              AppListRow(
                leading: const ListIconBadge(
                  icon: LucideIcons.history,
                  backgroundColor: FunctionTone.archive,
                ),
                title: Text(context.l10n.settingsUpdateHistoryTitle),
                chevron: true,
                onTap: showHistory,
              ),
            ],
          ),
          SectionTitle(context.l10n.settingsAboutSection),
          SettingsGroup(
            children: [
              ActionRow(
                icon: LucideIcons.fileText,
                title: context.l10n.settingsLicensesTitle,
                onTap: () => showLicensePage(
                  context: context,
                  applicationName: context.l10n.settingsLicenseAppName,
                  applicationVersion: installed?.version,
                  applicationLegalese: context.l10n.settingsLicenseLegalese,
                ),
              ),
              ActionRow(
                icon: LucideIcons.monitorSmartphone,
                title: context.l10n.settingsCrossDeviceTitle,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// 版本说明卡（Ardot 41:565）：版本号 `headline` + 状态标签，日期在右上，下方逐条说明。
class _ReleaseCard extends StatelessWidget {
  const _ReleaseCard({required this.release, required this.installed});
  final AppRelease release;
  final bool installed;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final type = AppTypography.of(context);
    return ContentPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            spacing: DesignTokens.spacingSm,
            children: [
              Flexible(child: Text(release.label, style: type.title3)),
              if (installed)
                StatusTag(
                  context.l10n.settingsInstalledTag,
                  tone: StatusTagTone.success,
                ),
              const Spacer(),
              Text(
                MaterialLocalizations.of(context)
                    .formatMediumDate(release.publishedAt.toLocal()),
                style: type.footnote.copyWith(color: colors.textSecondary),
              ),
            ],
          ),
          if (release.notes.isNotEmpty)
            const SizedBox(height: DesignTokens.spacingSm),
          _ReleaseNotes(release.notes),
        ],
      ),
    );
  }
}

/// 逐条更新说明：`subheadline` + `text-secondary`，每条前加间隔点。
class _ReleaseNotes extends StatelessWidget {
  const _ReleaseNotes(this.notes);
  final List<String> notes;

  @override
  Widget build(BuildContext context) {
    final style = AppTypography.of(context).subheadline
        .copyWith(color: AppColors.of(context).textSecondary);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final note in notes)
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ExcludeSemantics(child: Text('· ', style: style)),
              Expanded(child: Text(note, style: style)),
            ],
          ),
      ],
    );
  }
}

/// 更新弹窗中宽版的宽度与左栏宽（Ardot W11 9:1785：弹窗 640、左栏 220）。
const _wideDialogWidth = 640.0;
const _wideSummaryWidth = 220.0;

/// 宽版弹窗只在矮于 480 的窗口里使用，纵排放不下时才改横排（Ardot W11 9:1785 为 430 高）。
const _wideDialogMaxHeight = 480.0;

/// 宽版左栏的下载图形块（Ardot W11 9:1785）：56 方块、图形 28。
const _wideIconSize = 56.0;
const _wideGlyphSize = 28.0;

class _UpdatePrompt extends StatelessWidget {
  const _UpdatePrompt({required this.latest, required this.current});
  final AppRelease latest;
  final AppInfo current;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final type = AppTypography.of(context);
    final title = Text(
      context.l10n.settingsNewVersionAvailable(latest.label),
      style: type.headline,
    );
    final detail = Text(
      [
        context.l10n.settingsCurrentVersionShort(current.version),
        if (latest.bytes case final bytes?)
          context.l10n.settingsPackageSize(
            (bytes / 1048576).toStringAsFixed(1),
          ),
      ].join(' · '),
      style: type.subheadline.copyWith(color: colors.textSecondary),
    );
    // 本次更新：确认框内的内嵌块，玻璃上用 glass-fill，实体面上用 block（Ardot 41:520）。
    final notes = DecoratedBox(
      decoration: ShapeDecoration(
        color: opaqueGlass(context) ? colors.block : colors.glassFill,
        shape: const RoundedSuperellipseBorder(
          borderRadius: BorderRadius.all(
            Radius.circular(DesignTokens.roundedLg),
          ),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          DesignTokens.spacingLg,
          DesignTokens.spacingSm,
          DesignTokens.spacingSm,
          DesignTokens.spacingMd,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    context.l10n.settingsWhatsNew,
                    style: type.captionEmphasis.copyWith(color: colors.text),
                  ),
                ),
                AppButton(
                  role: AppButtonRole.text,
                  size: AppButtonSize.section,
                  onPressed: () => Navigator.pop(context, 'history'),
                  label: context.l10n.settingsViewHistoryAction,
                ),
              ],
            ),
            _ReleaseNotes(latest.notes),
          ],
        ),
      ),
    );
    void later() => Navigator.pop(context);
    void open() => Navigator.pop(context, 'open');
    final media = MediaQuery.of(context);
    final wide =
        media.size.height - media.viewInsets.vertical < _wideDialogMaxHeight &&
        media.size.width - media.padding.horizontal >=
            _wideDialogWidth + 2 * DesignTokens.spacingLg;
    if (!wide) {
      return AppAlertDialog(
        glass: true,
        title: Text(context.l10n.settingsNewVersionAvailable(latest.label)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: DesignTokens.spacingLg,
          children: [detail, notes],
        ),
        actions: [
          TextButton(
            onPressed: later,
            child: SingleLineText(context.l10n.settingsLaterAction),
          ),
          FilledButton(
            onPressed: open,
            child: SingleLineText(
              context.l10n.settingsOpenReleaseChannelAction,
            ),
          ),
        ],
      );
    }
    // 宽版（Ardot W11 9:1785）：左栏图形与版本，右栏更新说明与动作，材质同确认框。
    return Dialog(
      backgroundColor: colors.card.withAlpha(0),
      elevation: 0,
      insetPadding: const EdgeInsets.symmetric(
        horizontal: DesignTokens.spacingLg,
        vertical: DesignTokens.spacingSm,
      ),
      constraints: const BoxConstraints.tightFor(width: _wideDialogWidth),
      clipBehavior: Clip.none,
      child: Glass(
        radius: DesignTokens.componentAlertRounded,
        padding: const EdgeInsets.all(DesignTokens.spacingXxl),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: DesignTokens.spacingXxl,
          children: [
            SizedBox(
              width: _wideSummaryWidth,
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ExcludeSemantics(
                      child: SizedBox.square(
                        dimension: _wideIconSize,
                        child: DecoratedBox(
                          decoration: ShapeDecoration(
                            color: colors.primaryContainer,
                            shape: const RoundedSuperellipseBorder(
                              borderRadius: BorderRadius.all(
                                Radius.circular(DesignTokens.roundedMd),
                              ),
                            ),
                          ),
                          child: Icon(
                            AppIcons.download,
                            size: _wideGlyphSize,
                            color: colors.primary,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: DesignTokens.spacingLg),
                    title,
                    const SizedBox(height: DesignTokens.spacingXs),
                    detail,
                  ],
                ),
              ),
            ),
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Flexible(child: SingleChildScrollView(child: notes)),
                  const SizedBox(height: DesignTokens.spacingMd),
                  Row(
                    spacing: DesignTokens.componentAlertActionsGap,
                    children: [
                      Expanded(
                        child: AppButton(
                          role: AppButtonRole.secondaryOnGlass,
                          expand: true,
                          onPressed: later,
                          label: context.l10n.settingsLaterAction,
                        ),
                      ),
                      Expanded(
                        child: AppButton(
                          role: AppButtonRole.primary,
                          expand: true,
                          onPressed: open,
                          icon: LucideIcons.externalLink,
                          label: context.l10n.settingsOpenReleaseChannelAction,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// 已读到版本时直接用；还在读或读取失败时再读一次，仍读不到返回 null，检查照常进行。
Future<AppInfo?> _installedVersion(
  Future<AppInfo> Function() read,
  AsyncSnapshot<AppInfo> info,
) async {
  if (info.data case final current?) return current;
  try {
    return await read();
  } catch (_) {
    return null;
  }
}
