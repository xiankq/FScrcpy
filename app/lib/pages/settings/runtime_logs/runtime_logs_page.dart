import 'dart:convert';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:fscrcpy/widgets/single_line_text.dart';
import 'package:fscrcpy/core/diagnostics/diagnostic_log.dart';
import 'package:fscrcpy/core/diagnostics/models/diagnostic_record.dart';
import 'package:fscrcpy/core/diagnostics/diagnostic_log_provider.dart';
import 'package:fscrcpy/styles/generated/design_tokens.g.dart';
import 'package:fscrcpy/styles/locale.dart';
import 'package:fscrcpy/styles/theme.dart';
import 'package:fscrcpy/widgets/buttons.dart';
import 'package:fscrcpy/widgets/chips.dart';
import 'package:fscrcpy/widgets/dialogs.dart';
import 'package:fscrcpy/widgets/overlays.dart';
import 'package:fscrcpy/widgets/grouped_list.dart';
import 'package:fscrcpy/widgets/list_icon_badge.dart';
import 'package:fscrcpy/widgets/list_row.dart';
import 'package:fscrcpy/widgets/page_frame.dart';
import 'package:fscrcpy/widgets/section_title.dart';
import 'package:fscrcpy/widgets/state_note.dart';

import '../widgets/settings_row.dart';

typedef _Filters = (LogLevel?, DiagnosticArea?);

class RuntimeLogsPage extends HookConsumerWidget {
  const RuntimeLogsPage({super.key, this.log, this.save});
  final DiagnosticLog? log;
  final Future<bool> Function(Uint8List bytes)? save;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final logger = log ?? ref.watch(diagnosticLogProvider);
    useStream(logger?.changes);
    final filters = useState<_Filters>((null, null));
    final (level, area) = filters.value;
    final busy = useState(false);
    final entries = (logger?.recent ?? const <DiagnosticRecord>[]).reversed
        .where((record) => level == null || record.level == level)
        .where((record) => area == null || record.area == area)
        .toList();

    Future<void> chooseFilters() async {
      final draft = _LogFilters(filters.value);
      final result = await showAppModalSheet<_Filters>(
        context: context,
        builder: (_) => draft,
      );
      if (result != null && context.mounted) filters.value = result;
    }

    Future<void> exportLogs() async {
      busy.value = true;
      try {
        final bytes = await logger!.export();
        if (!context.mounted) return;
        final saved = save == null
            ? await FilePicker.saveFile(
                    fileName: 'fscrcpy-runtime.jsonl',
                    mimeType: 'application/x-ndjson',
                    bytes: bytes,
                  ) !=
                  null
            : await save!(bytes);
        if (saved && context.mounted) {
          feedback(context, context.l10n.settingsLogsExported);
        }
      } catch (_) {
        if (context.mounted) {
          feedback(context, context.l10n.settingsLogsExportFailed);
        }
      } finally {
        if (context.mounted) busy.value = false;
      }
    }

    Future<void> clearLogs() async {
      if (!await confirm(
            context,
            (AppLocalizations l10n) => l10n.settingsLogsClearTitle,
            (AppLocalizations l10n) => l10n.settingsLogsClearMessage,
            action: (AppLocalizations l10n) => l10n.settingsLogsClearAction,
            danger: true,
          ) ||
          !context.mounted) {
        return;
      }
      busy.value = true;
      try {
        await logger!.clear();
        if (context.mounted) {
          feedback(context, context.l10n.settingsLogsCleared);
        }
      } catch (_) {
        if (context.mounted) {
          feedback(context, context.l10n.settingsLogsClearFailed);
        }
      } finally {
        if (context.mounted) busy.value = false;
      }
    }

    return PageFrame(
      title: context.l10n.settingsRuntimeLogsTitle,
      child: GroupedListView.builder(
        padding: const EdgeInsets.all(DesignTokens.componentPagePadding),
        itemCount: entries.length + 2,
        itemBuilder: (context, index) {
          final colors = AppColors.of(context);
          final type = AppTypography.of(context);
          final labels = MaterialLocalizations.of(context);
          if (index == 0) {
            final warning = logger == null
                ? context.l10n.settingsLogsServiceDisabled
                : logger.storageError != null
                ? context.l10n.settingsLogsStorageUnavailable
                : logger.historyIncomplete
                ? context.l10n.settingsLogsHistoryIncomplete
                : entries.isEmpty
                ? context.l10n.settingsLogsEmpty
                : null;
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // 级别与来源筛选（Ardot S5 运行日志 2:2166），都打开同一个筛选面板。
                Wrap(
                  spacing: DesignTokens.spacingSm,
                  runSpacing: DesignTokens.spacingSm,
                  children: [
                    AppChip(
                      label: level == null
                          ? context.l10n.settingsLogsAllLevels
                          : _levelName(level),
                      selected: level != null,
                      dropdown: true,
                      onPressed: chooseFilters,
                    ),
                    AppChip(
                      label: area == null
                          ? context.l10n.settingsLogsAllAreas
                          : _areaName(area),
                      selected: area != null,
                      dropdown: true,
                      onPressed: chooseFilters,
                    ),
                  ],
                ),
                if (warning != null) StateNote(warning),
              ],
            );
          }
          if (index == entries.length + 1) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SectionTitle(context.l10n.settingsLogsFileSection),
                SettingsGroup(
                  children: [
                    SettingsRow(
                      icon: AppIcons.send,
                      color: FunctionTone.transfer,
                      title: context.l10n.settingsLogsExportAction,
                      onTap: logger == null || busy.value ? null : exportLogs,
                    ),
                  ],
                ),
                const SizedBox(height: DesignTokens.componentListSectionGap),
                // 危险动作：页面上的通栏胶囊（design.md「列表」危险动作）。
                AppButton(
                  role: AppButtonRole.destructiveOnPage,
                  expand: true,
                  icon: AppIcons.delete,
                  onPressed: logger == null || busy.value ? null : clearLogs,
                  label: context.l10n.settingsLogsClearAction,
                ),
              ],
            );
          }
          final position = index - 1;
          final record = entries[position];
          final time = record.time.toLocal();
          final date = DateUtils.isSameDay(time, DateTime.now())
              ? context.l10n.settingsToday
              : labels.formatShortDate(time);
          final firstOfDay =
              position == 0 ||
              !DateUtils.isSameDay(time, entries[position - 1].time.toLocal());
          final lastOfDay =
              position == entries.length - 1 ||
              !DateUtils.isSameDay(time, entries[position + 1].time.toLocal());
          final clock = [
            time.hour,
            time.minute,
            time.second,
          ].map((unit) => '$unit'.padLeft(2, '0')).join(':');
          const radius = Radius.circular(
            DesignTokens.componentListGroupRounded,
          );
          // 日志是动态结果列表，逐行绘制同组卡片的圆角与分隔线，而不用 SettingsGroup 包裹。
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (firstOfDay) SectionTitle(date),
              Material(
                color: colors.card,
                shape: RoundedSuperellipseBorder(
                  borderRadius: BorderRadius.vertical(
                    top: firstOfDay ? radius : Radius.zero,
                    bottom: lastOfDay ? radius : Radius.zero,
                  ),
                ),
                clipBehavior: Clip.antiAlias,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    AppListRow(
                      title: Text(_title(record)),
                      subtitle: Text(
                        '${_areaName(record.area)} · ${_levelName(record.level)}',
                      ),
                      value: clock,
                      onTap: record.fields.isEmpty
                          ? null
                          : () => showAppDialog<void>(
                              context: context,
                              title: Text(_title(record)),
                              content: SelectableText(
                                const JsonEncoder.withIndent('  ')
                                    .convert(record.fields),
                                style: type.footnote.copyWith(
                                  color: colors.textSecondary,
                                ),
                              ),
                              actions: [
                                TextButton(
                                  onPressed: () => Navigator.of(
                                    context,
                                    rootNavigator: true,
                                  ).pop(),
                                  child: SingleLineText(
                                    context.l10n.settingsCloseAction,
                                  ),
                                ),
                              ],
                            ),
                    ),
                    if (!lastOfDay)
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: DesignTokens.componentListRowPadding,
                        ),
                        child: SizedBox(
                          height: DesignTokens.componentSeparatorHeight,
                          child: ColoredBox(color: colors.separator),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _LogFilters extends HookWidget {
  const _LogFilters(this.initial);
  final _Filters initial;

  @override
  Widget build(BuildContext context) {
    final level = useState(initial.$1);
    final area = useState(initial.$2);
    final colors = AppColors.of(context);
    final type = AppTypography.of(context);
    final groupLabel = type.footnote.copyWith(color: colors.textSecondary);
    return SafeArea(
      top: false,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: _filtersMaxWidth),
        child: ListView(
          padding: const EdgeInsets.only(bottom: DesignTokens.spacingLg),
          shrinkWrap: true,
          children: [
            SheetHeader(
              title: context.l10n.settingsLogsFilterTitle,
              confirmLabel: context.l10n.settingsLogsApplyFilter,
              onConfirm: () =>
                  Navigator.pop<_Filters>(context, (level.value, area.value)),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: DesignTokens.componentSheetPadding,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const SizedBox(height: DesignTokens.spacingSm),
                  Text(context.l10n.settingsLogsLevel, style: groupLabel),
                  const SizedBox(height: DesignTokens.spacingSm),
                  Wrap(
                    spacing: DesignTokens.spacingSm,
                    runSpacing: DesignTokens.spacingSm,
                    children: [
                      for (final option in <LogLevel?>[
                        null,
                        ...LogLevel.values,
                      ])
                        AppChip(
                          label: option == null
                              ? context.l10n.settingsLogsAll
                              : _levelName(option),
                          selected: level.value == option,
                          onPressed: () => level.value = option,
                        ),
                    ],
                  ),
                  const SizedBox(height: DesignTokens.spacingXxl),
                  Text(context.l10n.settingsLogsArea, style: groupLabel),
                  const SizedBox(height: DesignTokens.spacingSm),
                  Wrap(
                    spacing: DesignTokens.spacingSm,
                    runSpacing: DesignTokens.spacingSm,
                    children: [
                      for (final option in <DiagnosticArea?>[
                        null,
                        ...DiagnosticArea.values,
                      ])
                        AppChip(
                          label: option == null
                              ? context.l10n.settingsLogsAll
                              : _areaName(option),
                          selected: area.value == option,
                          onPressed: () => area.value = option,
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

/// 居中弹层的最大宽度（design.md「菜单、确认框与抽屉」表单弹层）。
const _filtersMaxWidth = DesignTokens.componentFormSheetWidth;

String _levelName(LogLevel level) => switch (level) {
  LogLevel.info => l10n.settingsLogLevelInfo,
  LogLevel.warning => l10n.settingsLogLevelWarning,
  LogLevel.error => l10n.settingsLogLevelError,
};

String _areaName(DiagnosticArea area) => switch (area) {
  DiagnosticArea.app => l10n.settingsLogAreaApp,
  DiagnosticArea.connection => l10n.settingsLogAreaConnection,
  DiagnosticArea.video => l10n.settingsLogAreaVideo,
  DiagnosticArea.audio => l10n.settingsLogAreaAudio,
  DiagnosticArea.runtime => l10n.settingsLogAreaRuntime,
};

String _title(DiagnosticRecord record) => switch (record.event) {
  'decoder.selected' => l10n.settingsLogDecoderSelected(
    '${record.fields['decoder']}',
    switch (record.fields['acceleration']) {
      'hardware' => l10n.settingsLogHardwareDecoding,
      'software' => l10n.settingsLogSoftwareDecoding,
      _ => l10n.settingsLogAccelerationUnknown,
    },
  ),
  'decoder.failed' => l10n.settingsLogDecoderFailed(
    '${record.fields['decoder']}',
  ),
  'request.completed' => l10n.settingsLogRequestCompleted(
    '${record.fields['command']}',
  ),
  'request.failed' => l10n.settingsLogRequestFailed(
    '${record.fields['command']}',
  ),
  'playback.failed' => l10n.settingsLogPlaybackFailed,
  'output.released' => l10n.settingsLogOutputReleased,
  'app.started' => l10n.settingsLogAppStarted,
  'bootstrap.started' => l10n.settingsLogBootstrapStarted,
  'bootstrap.ready' => l10n.settingsLogBootstrapReady,
  'bootstrap.failed' => l10n.settingsLogBootstrapFailed,
  'flutter.error' => l10n.settingsLogFlutterError,
  'async.error' => l10n.settingsLogAsyncError,
  'app.lifecycle' => l10n.settingsLogAppLifecycle,
  'device.changed' => l10n.settingsLogDeviceChanged,
  'devices.changed' => l10n.settingsLogDevicesChanged,
  'session.disconnected' => l10n.settingsLogSessionDisconnected,
  'session.failed' => l10n.settingsLogSessionFailed,
  'session.stopped' => l10n.settingsLogSessionStopped,
  'session.output.failed' => l10n.settingsLogSessionOutputFailed,
  'audio.updated' => l10n.settingsLogAudioUpdated,
  'log.dropped' => l10n.settingsLogDropped,
  'video.prepare' => l10n.settingsLogVideoPrepare,
  'video.texture' => l10n.settingsLogVideoTexture,
  'video.presentation' => l10n.settingsLogVideoPresentation,
  _ => record.event,
};
