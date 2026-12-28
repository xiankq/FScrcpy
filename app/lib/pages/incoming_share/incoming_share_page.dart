import 'package:material_ui/material_ui.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:fscrcpy/core/devices/device_list_notifier.dart';
import 'package:fscrcpy/core/devices/models/device_snapshot.dart';
import 'package:fscrcpy/core/files/incoming_shares.dart';
import 'package:fscrcpy/core/files/file_capabilities_provider.dart';
import 'package:fscrcpy/core/files/share_inbox_notifier.dart';

import 'share_submission_notifier.dart';

import 'package:fscrcpy/pages/incoming_share/widgets/share_device_card.dart';
import 'package:fscrcpy/router/app_router.dart';
import 'package:fscrcpy/router/navigation.dart';
import 'package:fscrcpy/widgets/grouped_list_segment.dart';
import 'package:fscrcpy/styles/locale.dart';
import 'package:fscrcpy/styles/generated/design_tokens.g.dart';
import 'package:fscrcpy/widgets/buttons.dart';
import 'package:fscrcpy/widgets/input_field.dart';
import 'package:fscrcpy/widgets/list_icon_badge.dart';
import 'package:fscrcpy/widgets/file_browser.dart';
import 'package:fscrcpy/widgets/action_row.dart';
import 'package:fscrcpy/widgets/content.dart';
import 'package:fscrcpy/widgets/device_labels.dart';
import 'package:fscrcpy/widgets/grouped_list.dart';
import 'package:fscrcpy/widgets/page_frame.dart';
import 'package:fscrcpy/widgets/section_title.dart';
import 'package:fscrcpy/widgets/state_note.dart';

class IncomingSharePage extends HookConsumerWidget {
  const IncomingSharePage({super.key, required this.share});
  final IncomingShare share;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final latest = ref.watch(
      shareInboxProvider.select(
        (state) => state.shares
            .where((item) => item.shareId == this.share.shareId)
            .firstOrNull,
      ),
    );
    final share = latest ?? this.share;
    final directorySource = ref.watch(fileDirectoriesProvider);
    final scope = useMemoized(Object.new, [share.shareId]);
    final provider = shareSubmissionProvider(share.shareId, scope: scope);
    final submission = ref.watch(provider);
    final actions = ref.read(provider.notifier);
    useEffect(() {
      if (!submission.completed) return null;
      var cancelled = false;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (cancelled || !context.mounted || !ref.read(provider).completed) {
          return;
        }
        closePage<void>(context);
        if (submission.showTransfers && context.mounted) {
          const TransferCenterRoute().push<void>(context);
        }
      });
      return () => cancelled = true;
    }, [provider, submission]);
    final appDevices = ref.watch(
      deviceListProvider.select((state) => state.devices),
    );
    final files = share.files;
    final text = share.text;
    final importing = [
      IncomingShareStatus.starting,
      IncomingShareStatus.importing,
    ].contains(share.status);
    final deviceId = useState<String?>(null);
    final path = useTextEditingController(text: '/sdcard/Download');
    useListenable(path);
    final includeFiles = useState(true);
    final includeText = useState(text.isNotEmpty);
    final locked = submission.pushed || submission.copied;
    final devices = appDevices
        .where((d) => d.status == DeviceConnectionStatus.connected)
        .toList();
    final selected = devices.where((d) => d.id == deviceId.value).firstOrNull;
    final needsPush =
        includeFiles.value && files.isNotEmpty && !submission.pushed;
    final needsCopy = includeText.value && !submission.copied;
    final canSubmit =
        latest != null &&
        !submission.busy &&
        !importing &&
        (selected != null || (!needsPush && !needsCopy)) &&
        ((includeFiles.value && files.isNotEmpty) || includeText.value) &&
        (!needsPush ||
            (path.text.startsWith('/') && !path.text.contains('\u0000')));

    Future<void> submit() => actions.submit(
      deviceId: deviceId.value,
      directory: path.text,
      includeFiles: includeFiles.value,
      includeText: includeText.value,
    );

    final hasReadError = share.errors.isNotEmpty;
    final leading = <Widget>[
      if (latest == null && !submission.busy && !submission.completed)
        StateNote(context.l10n.pagesShareHandledOrChanged),
      if (importing) ...[
        const ContentLoadingIndicator(),
        StateNote(context.l10n.pagesShareReading),
      ],
    ];
    final fileHeader = <Widget>[
      if (files.isNotEmpty)
        GroupedListSegment(
          first: true,
          last: false,
          child: ConnectSwitchRow(
            title: Text(context.l10n.pagesShareIncomingFiles(files.length)),
            value: includeFiles.value,
            onChanged: submission.busy || locked
                ? null
                : (v) => includeFiles.value = v,
          ),
        ),
    ];
    final middle = <Widget>[
      if (text.isNotEmpty) ...[
        if (files.isNotEmpty) const SizedBox(height: DesignTokens.spacingXxl),
        SettingsGroup(
          children: [
            ConnectSwitchRow(
              title: Text(context.l10n.pagesShareWriteClipboard),
              value: includeText.value,
              onChanged: submission.busy || locked
                  ? null
                  : (v) => includeText.value = v,
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                DesignTokens.componentListRowPadding,
                DesignTokens.spacingMd,
                DesignTokens.componentListRowPadding,
                DesignTokens.componentListRowPadding,
              ),
              child: SelectableText(text),
            ),
          ],
        ),
      ],
      SectionTitle(context.l10n.pagesShareReceiverSection),
      if (devices.isEmpty) StateNote(context.l10n.pagesShareNoDevices),
    ];
    final trailing = <Widget>[
      if (includeFiles.value && files.isNotEmpty) ...[
        SectionTitle(context.l10n.pagesShareDirectorySection),
        AppTextField(
          controller: path,
          enabled: !submission.busy && !locked,
          label: context.l10n.pagesShareDirectoryLabel,
          helperText: context.l10n.pagesShareDirectoryHelper,
        ),
        const SizedBox(height: DesignTokens.spacingMd),
        AppButton(
          role: AppButtonRole.secondaryOnPage,
          expand: true,
          onPressed: selected == null || submission.busy || locked
              ? null
              : () async {
                  final directory = await ShareDirectoryRoute(
                    deviceId: selected.id,
                    path: path.text,
                  ).push<String>(context);
                  if (directory != null &&
                      context.mounted &&
                      identical(
                        ref.read(fileDirectoriesProvider),
                        directorySource,
                      ) &&
                      deviceId.value == selected.id &&
                      !ref.read(provider).busy) {
                    path.text = directory;
                  }
                },
          icon: LucideIcons.folderOpen,
          label: context.l10n.pagesShareBrowseDirectory,
        ),
      ],
      if (selected != null)
        StateNote(
          context.l10n.pagesShareTarget(
            deviceName(selected),
            includeFiles.value ? path.text : context.l10n.pagesShareClipboard,
          ),
        ),
      if (submission.pushed) StateNote(context.l10n.pagesShareFilesSubmitted),
      if (submission.copied) StateNote(context.l10n.pagesShareTextCopied),
      if (submission.error != null)
        StateNote(
          context.text(submission.error!),
          icon: LucideIcons.circleAlert,
        ),
      const SizedBox(height: DesignTokens.spacingMd),
      if (submission.busy)
        const Padding(
          padding: EdgeInsets.all(DesignTokens.spacingMd),
          child: ContentLoadingIndicator(),
        ),
    ];
    final errorsStart = leading.length;
    final fileHeaderStart = errorsStart + (hasReadError ? 1 : 0);
    final filesStart = fileHeaderStart + fileHeader.length;
    final middleStart = filesStart + files.length;
    final devicesStart = middleStart + middle.length;
    final trailingStart = devicesStart + devices.length;
    final indices = <Key, int>{
      if (hasReadError) const ValueKey('incoming-error'): errorsStart,
      for (var index = 0; index < files.length; index++)
        ValueKey(('incoming-file', share.shareId, index)): filesStart + index,
      for (var index = 0; index < devices.length; index++)
        ValueKey(('incoming-device', devices[index].id)): devicesStart + index,
    };

    return PopScope(
      canPop: submission.completed,
      onPopInvokedWithResult: (popped, _) {
        if (!popped) actions.cancel();
      },
      child: PageFrame(
        title: files.isEmpty && text.isNotEmpty
            ? context.l10n.pagesShareSendText
            : files.isNotEmpty && text.isEmpty
            ? context.l10n.pagesShareSendFiles
            : context.l10n.pagesShareSendToDevice,
        bottom: AppButton(
          role: AppButtonRole.primary,
          expand: true,
          onPressed: canSubmit ? submit : null,
          label: submission.busy
              ? context.l10n.pagesSubmitting
              : locked
              ? context.l10n.pagesShareContinue
              : includeFiles.value && files.isNotEmpty
              ? includeText.value && !submission.copied
                    ? context.l10n.pagesShareConfirmSend
                    : context.l10n.filesSendCount(files.length)
              : context.l10n.pagesShareWriteClipboard,
        ),
        trailingAction: AppButton(
          role: AppButtonRole.text,
          size: AppButtonSize.section,
          onPressed: submission.busy ? null : actions.cancel,
          label: locked ? context.l10n.pagesClose : context.l10n.pagesCancel,
        ),
        child: GroupedListView.builder(
          padding: const EdgeInsets.symmetric(
            horizontal: DesignTokens.spacingLg,
          ),
          itemCount: trailingStart + trailing.length,
          findChildIndexCallback: (key) => indices[key],
          itemBuilder: (context, index) {
            if (index < errorsStart) return leading[index];
            if (index < fileHeaderStart) {
              return StateNote(
                context.l10n.pagesShareReadErrors,
                key: const ValueKey('incoming-error'),
                icon: LucideIcons.circleAlert,
              );
            }
            if (index < filesStart) return fileHeader[index - fileHeaderStart];
            if (index < middleStart) {
              final row = index - filesStart;
              return GroupedListSegment(
                key: ValueKey(('incoming-file', share.shareId, row)),
                first: false,
                last: row == files.length - 1,
                child: ActionRow(
                  icon: LucideIcons.file,
                  color: FunctionTone.file,
                  title: files[row].name,
                  value: fileSizeLabel(files[row].size),
                ),
              );
            }
            if (index < devicesStart) return middle[index - middleStart];
            if (index >= trailingStart) return trailing[index - trailingStart];
            final device = devices[index - devicesStart];
            return Padding(
              key: ValueKey(('incoming-device', device.id)),
              padding: const EdgeInsets.only(bottom: DesignTokens.spacingMd),
              child: ShareDeviceCard(
                device: device,
                selected: deviceId.value == device.id,
                onTap: submission.busy || locked
                    ? null
                    : () => deviceId.value = device.id,
              ),
            );
          },
        ),
      ),
    );
  }
}
