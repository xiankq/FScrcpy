import 'dart:typed_data';

import 'package:fscrcpy/widgets/single_line_text.dart';
import 'package:fscrcpy/widgets/device_labels.dart';
import 'package:fscrcpy/core/errors/failure_message.dart';
import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:fscrcpy/core/errors/request_failure.dart';
import 'package:fscrcpy/core/identity/adb_identity_validation.dart';
import 'package:fscrcpy/core/identity/adb_private_key_file_failure.dart';
import 'package:fscrcpy/core/identity/models/authorization_identity.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:fscrcpy/core/identity/identity_management_provider.dart';
import 'package:fscrcpy/core/devices/device_list_notifier.dart';
import 'package:fscrcpy/styles/locale.dart';
import 'package:fscrcpy/styles/generated/design_tokens.g.dart';
import 'package:fscrcpy/widgets/buttons.dart';
import 'package:fscrcpy/widgets/connection_content.dart';
import 'package:fscrcpy/widgets/grouped_list.dart';
import 'package:fscrcpy/widgets/input_field.dart';
import 'package:fscrcpy/widgets/page_frame.dart';
import 'package:fscrcpy/widgets/section_title.dart';
import 'package:fscrcpy/widgets/state_note.dart';
import 'package:fscrcpy/widgets/overlays.dart';

import '../widgets/settings_row.dart';

class AdbIdentityPage extends HookConsumerWidget {
  const AdbIdentityPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final source = ref.watch(identityManagementProvider);
    bool ownsScope() =>
        context.mounted &&
        identical(ref.read(identityManagementProvider), source);
    final revision = useValueNotifier<int>(0, [source]);
    useValueListenable(revision);
    final busy = useValueNotifier<bool>(false, [source]);
    useValueListenable(busy);
    // 结果说明按当前界面语言显示：失败保存原错误，成功保存「已更新」这件事。
    final failure = useValueNotifier<Object?>(null, [source]);
    useValueListenable(failure);
    final notice = useValueNotifier<bool>(false, [source]);
    useValueListenable(notice);
    final future = useMemoized(source.readGlobal, [source, revision.value]);
    final result = useFuture(future, preserveState: false);
    final data = result.data;
    String warning(AppLocalizations l10n) {
      final devices = ref.read(deviceListProvider);
      final affected = source.globalDeviceIds;
      if (affected.isEmpty) return l10n.settingsIdentityNoDevices;
      final names = affected.map((id) {
        final device = devices.device(id);
        return device == null ? id : deviceName(device);
      });
      return '${l10n.settingsIdentityChangeWarning}\n\n${names.join('\n')}';
    }

    Future<void> change(Future<AuthorizationIdentity> Function() update) async {
      if (!ownsScope() || busy.value) return;
      busy.value = true;
      failure.value = null;
      notice.value = false;
      try {
        final response = await update();
        if (response.fingerprint.isEmpty) {
          throw RequestFailure(
            'identity_result_invalid',
            l10n.settingsIdentityResultUnconfirmed,
          );
        }
        if (!ownsScope()) return;
        await ref.read(deviceListProvider.notifier).refresh();
        if (!context.mounted || !ownsScope()) return;
        notice.value = true;
        revision.value++;
      } catch (error) {
        if (ownsScope()) {
          failure.value = error;
        }
      } finally {
        if (ownsScope()) busy.value = false;
      }
    }

    Future<void> importIdentity() async {
      final pem = await Navigator.of(context).push<String>(
        MaterialPageRoute(builder: (_) => const _PrivateKeyInput()),
      );
      if (pem == null || !context.mounted || !ownsScope()) return;
      if (!await confirmConnectionChange(
            context,
            (AppLocalizations l10n) => l10n.settingsIdentityImportTitle,
            warning,
            action: (AppLocalizations l10n) =>
                l10n.settingsIdentityImportAction,
          ) ||
          !context.mounted ||
          !ownsScope()) {
        return;
      }
      await change(() => source.importGlobal(pem));
    }

    Future<void> resetIdentity() async {
      if (!await confirmConnectionChange(
            context,
            (AppLocalizations l10n) => l10n.settingsIdentityResetTitle,
            warning,
            action: (AppLocalizations l10n) => l10n.settingsIdentityResetAction,
            danger: true,
          ) ||
          !context.mounted ||
          !ownsScope()) {
        return;
      }
      await change(source.resetGlobal);
    }

    final fingerprint = data?.fingerprint;
    return PageFrame(
      title: context.l10n.settingsAdbIdentityTitle,
      child: GroupedListView(
        padding: const EdgeInsets.all(DesignTokens.componentPagePadding),
        children: [
          SettingsGroup(
            children: [
              SettingsRow(
                icon: LucideIcons.shieldCheck,
                title: context.l10n.settingsFingerprintTitle,
                value: fingerprint == null
                    ? (result.connectionState == ConnectionState.done
                          ? context.l10n.settingsNotRead
                          : context.l10n.settingsReadingProgress)
                    : fingerprint.length > 12
                    ? '${fingerprint.substring(0, 5)}:…:${fingerprint.substring(fingerprint.length - 2)}'
                    : fingerprint,
                onTap: fingerprint == null
                    ? null
                    : () => showAppDialog<void>(
                        context: context,
                        title: Text(context.l10n.settingsFingerprintTitle),
                        content: SelectableText(fingerprint),
                        actions: [
                          Builder(
                            builder: (context) => TextButton(
                              onPressed: () => Navigator.pop(context),
                              child: SingleLineText(
                                context.l10n.settingsDoneAction,
                              ),
                            ),
                          ),
                        ],
                      ),
              ),
              SettingsRow(
                icon: LucideIcons.keyRound,
                title: context.l10n.settingsIdentityImportRowTitle,
                subtitle: context.l10n.settingsIdentityImportRowSubtitle,
                onTap: busy.value ? null : importIdentity,
              ),
            ],
          ),
          SectionFooter(context.l10n.settingsFingerprintFooter),
          if (result.hasError)
            StateNote(
              failureMessage(
                result.error,
                fallback: context.l10n.settingsIdentityReadFailed,
              ),
            ),
          if (failure.value case final error?)
            StateNote(
              failureMessage(
                error,
                fallback: context.l10n.settingsIdentityUpdateFailed,
              ),
            ),
          if (notice.value) StateNote(context.l10n.settingsIdentityUpdated),
          const SizedBox(height: DesignTokens.componentListSectionGap),
          // 危险动作：页面上的通栏胶囊（design.md「列表」危险动作）。
          AppButton(
            role: AppButtonRole.destructiveOnPage,
            expand: true,
            icon: LucideIcons.rotateCcw,
            onPressed: busy.value ? null : resetIdentity,
            label: context.l10n.settingsIdentityResetAction,
          ),
          SectionFooter(context.l10n.settingsIdentityResetFooter),
          const SizedBox(height: DesignTokens.spacingLg),
          Center(
            child: AppButton(
              role: AppButtonRole.text,
              size: AppButtonSize.section,
              onPressed: busy.value ? null : () => revision.value++,
              label: busy.value
                  ? context.l10n.settingsUpdating
                  : context.l10n.settingsRefreshFingerprintAction,
            ),
          ),
        ],
      ),
    );
  }
}

class _PrivateKeyInput extends HookWidget {
  const _PrivateKeyInput();
  @override
  Widget build(BuildContext context) {
    final pem = useTextEditingController();
    useListenable(pem);
    final loading = useState(false);
    final fileError = useState<AppText?>(null);
    // 用户点过「查看受影响的设备」或选了文件后才显示格式问题；问题在显示时按界面语言生成。
    final checking = useState(false);
    final problem = checking.value ? validateAdbPrivateKeyPem(pem.text) : null;
    Future<void> pickFile() async {
      if (loading.value) return;
      loading.value = true;
      try {
        final file = await FilePicker.pickFile(
          dialogTitle: context.l10n.settingsPickPemTitle,
        );
        if (!context.mounted || file == null) return;
        if ((file.lengthSync() ?? 0) > maxAdbPrivateKeyBytes) {
          throw const AdbPrivateKeyFileFailure(_keyFileTooLarge);
        }
        final bytes = BytesBuilder(copy: false);
        await for (final chunk in file.readAsByteStream()) {
          if (!context.mounted) return;
          if (bytes.length + chunk.length > maxAdbPrivateKeyBytes) {
            throw const AdbPrivateKeyFileFailure(_keyFileTooLarge);
          }
          bytes.add(chunk);
        }
        final text = decodeAdbPrivateKeyFile(bytes.takeBytes());
        if (!context.mounted) return;
        pem.text = text;
        fileError.value = null;
        checking.value = true;
      } on AdbPrivateKeyFileFailure catch (error) {
        if (context.mounted) fileError.value = error.message;
      } catch (_) {
        if (context.mounted) {
          fileError.value = AppText(
            'settingsSelectedFileUnreadable',
            (l10n) => l10n.settingsSelectedFileUnreadable,
          );
        }
      } finally {
        if (context.mounted) loading.value = false;
      }
    }

    return PageFrame(
      title: context.l10n.settingsIdentityImportRowTitle,
      onBack: () => Navigator.pop(context),
      bottom: AppButton(
        role: AppButtonRole.primary,
        expand: true,
        icon: LucideIcons.searchCheck,
        label: context.l10n.settingsReviewReplaceAction,
        onPressed: loading.value
            ? null
            : () {
                checking.value = true;
                if (validateAdbPrivateKeyPem(pem.text) == null) {
                  Navigator.pop(context, normalizeAdbPrivateKeyPem(pem.text));
                }
              },
      ),
      child: ConnectionContent(
        child: GroupedListView(
          padding: const EdgeInsets.all(DesignTokens.componentPagePadding),
          children: [
            AppTextField(
              label: context.l10n.settingsPrivateKeyLabel,
              hintText: context.l10n.settingsPrivateKeyHint,
              controller: pem,
              enabled: !loading.value,
              onChanged: (_) => fileError.value = null,
              minLines: 5,
              maxLines: 10,
              sensitive: true,
              errorText: switch (problem ?? fileError.value) {
                final text? => context.text(text),
                null => null,
              },
            ),
            const SizedBox(height: DesignTokens.componentListSectionGap),
            SettingsGroup(
              children: [
                SettingsRow(
                  icon: LucideIcons.folderOpen,
                  title: loading.value
                      ? context.l10n.settingsReadingProgress
                      : context.l10n.settingsChooseFileAction,

                  enabled: !loading.value,
                  onTap: loading.value ? null : pickFile,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

const _keyFileTooLarge = AppText(
  'settingsKeyFileTooLarge',
  _keyFileTooLargeText,
);
String _keyFileTooLargeText(AppLocalizations l10n) =>
    l10n.settingsKeyFileTooLarge;
