import 'package:material_ui/material_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:scrcpy_connect/styles/locale.dart';
import 'package:scrcpy_connect/core/devices/connection_validation.dart';
import 'package:scrcpy_connect/core/devices/device_list_notifier.dart';
import 'package:scrcpy_connect/core/devices/models/device_snapshot.dart';
import 'package:scrcpy_connect/pages/device_setup/wireless/models/wireless_setup_state.dart';
import 'package:scrcpy_connect/pages/device_setup/wireless/wireless_setup_notifier.dart';
import 'package:scrcpy_connect/styles/generated/design_tokens.g.dart';
import 'package:scrcpy_connect/styles/theme.dart';
import 'package:scrcpy_connect/widgets/buttons.dart';
import 'package:scrcpy_connect/widgets/choice_picker.dart';
import 'package:scrcpy_connect/widgets/connection_content.dart';
import 'package:scrcpy_connect/widgets/content.dart';
import 'package:scrcpy_connect/widgets/devices/device_access.dart';
import 'package:scrcpy_connect/widgets/grouped_list.dart';
import 'package:scrcpy_connect/widgets/input_field.dart';
import 'package:scrcpy_connect/widgets/page_frame.dart';
import 'package:scrcpy_connect/widgets/state_note.dart';

class WirelessSetupPage extends HookConsumerWidget {
  const WirelessSetupPage({super.key, required this.device});
  final DeviceSnapshot device;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scope = useMemoized(Object.new, [device.id]);
    final currentScope = useRef(scope)..value = scope;
    final provider = wirelessSetupProvider(deviceId: device.id, scope: scope);
    final state = ref.watch(provider);
    final actions = ref.read(provider.notifier);
    final form = useMemoized(GlobalKey<FormState>.new);
    final port = useTextEditingController(text: '5555');
    final selected = useState<String?>(null);
    final selectionNotice = useState<String?>(null);
    bool current() =>
        context.mounted &&
        identical(currentScope.value, scope) &&
        identical(ref.read(provider.notifier), actions);
    final choice = state.addresses.any((item) => item.address == selected.value)
        ? selected.value
        : state.addresses.length == 1
        ? state.addresses.single.address
        : null;
    // useEffect 的首次执行在 initHook 里，不能在里面读取 inherited widget。
    final changedNotice = context.l10n.setupAddressChanged;
    useEffect(() {
      Future.microtask(() {
        if (!current()) return;
        final addresses = ref.read(provider).addresses;
        if (addresses.any((item) => item.address == selected.value)) return;
        if (selected.value != null && !ref.read(provider).loading) {
          selectionNotice.value = changedNotice;
        }
        selected.value = addresses.length == 1
            ? addresses.single.address
            : null;
      });
      return null;
    }, [state.addresses.map((item) => item.address).join(','), scope]);

    Future<void> submit() async {
      if (state.busy || state.loading || !form.currentState!.validate()) return;
      final currentDevice = ref
          .read(deviceListProvider.notifier)
          .current(device);
      if (currentDevice.status != DeviceConnectionStatus.connected) {
        await offerDeviceConnection(context, ref, currentDevice);
        return;
      }
      selectionNotice.value = null;
      final request = await actions.prepare(
        address: choice!,
        port: int.parse(port.text.trim()),
      );
      bool ownsConfirmation() =>
          current() && identical(ref.read(provider).confirmation, request);
      if (request == null || !context.mounted || !ownsConfirmation()) return;
      try {
        final accepted = await confirmConnectionChange(
          context,
          context.l10n.setupSwitchConfirmTitle,
          context.l10n.setupSwitchConfirmMessage(
            '${request.port}',
            request.address,
          ),
          action: context.l10n.setupSwitchAndConnect,
        );
        if (accepted && ownsConfirmation()) await actions.submit(request);
      } finally {
        if (current()) actions.dismiss(request);
      }
    }

    final colors = AppColors.of(context);
    final type = AppTypography.of(context);
    return PageFrame(
      title: context.l10n.setupSwitchToIpTitle,
      bottom: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppButton(
            role: AppButtonRole.primary,
            expand: true,
            onPressed: state.busy || state.loading || state.addresses.isEmpty
                ? null
                : submit,
            icon: LucideIcons.arrowLeftRight,
            label: state.busy
                ? context.l10n.setupSwitching
                : context.l10n.setupSwitchAndConnect,
          ),
          if (state.busy && state.canCancel)
            AppButton(
              role: AppButtonRole.text,
              onPressed: state.phase == WirelessSetupPhase.cancelling
                  ? null
                  : actions.cancel,
              label: switch (state.phase) {
                WirelessSetupPhase.cancelling => context.l10n.setupCancelling,
                WirelessSetupPhase.cleanupRequired =>
                  context.l10n.setupRetryCancel,
                _ => context.l10n.setupCancelSwitch,
              },
            ),
        ],
      ),
      child: ConnectionContent(
        child: GroupedListView(
          padding: const EdgeInsets.fromLTRB(
            DesignTokens.componentPagePadding,
            DesignTokens.spacingMd,
            DesignTokens.componentPagePadding,
            DesignTokens.componentPagePadding,
          ),
          children: [
            Form(
              key: form,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (state.loading) ...[
                    const ContentLoadingIndicator(),
                    const SizedBox(height: DesignTokens.spacingMd),
                  ],
                  FormField<String>(
                    key: ValueKey(choice),
                    initialValue: choice,
                    validator: (next) => next == null
                        ? context.l10n.setupChooseAddressRequired
                        : null,
                    builder: (field) {
                      final options = {
                        for (final candidate in state.addresses)
                          candidate.address: candidate.interface.isEmpty
                              ? candidate.address
                              : '${candidate.address} · ${candidate.interface}',
                      };
                      return ChoiceField(
                        label: context.l10n.setupTargetAddress,
                        value:
                            options[choice] ??
                            (options.isEmpty
                                ? context.l10n.setupNoAddresses
                                : context.l10n.setupChooseAddress),
                        errorText: field.errorText,
                        onPressed:
                            state.busy || state.loading || options.isEmpty
                            ? null
                            : (anchor) async {
                                final next = await showChoicePicker<String>(
                                  context: field.context,
                                  title: context.l10n.setupTargetAddress,
                                  options: options.keys,
                                  label: (option) => options[option]!,
                                  isSelected: (option) => option == choice,
                                );
                                if (next != null && current()) {
                                  selected.value = next;
                                }
                              },
                      );
                    },
                  ),
                  if (!state.loading &&
                      state.error == null &&
                      state.addresses.isEmpty)
                    StateNote(context.l10n.setupNoAddressesNote),
                  Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: AppButton(
                      role: AppButtonRole.text,
                      onPressed: state.busy || state.loading
                          ? null
                          : actions.refresh,
                      label: state.loading
                          ? context.l10n.setupLoadingAddresses
                          : context.l10n.setupRefreshAddresses,
                    ),
                  ),
                  const SizedBox(height: DesignTokens.spacingSm),
                  AppTextField(
                    label: context.l10n.setupConnectionPort,
                    controller: port,
                    enabled: !state.busy,
                    keyboardType: TextInputType.number,
                    validator: validatePort,
                  ),
                  const SizedBox(height: DesignTokens.spacingLg),
                  Text(
                    context.l10n.setupSwitchWarning,
                    style: type.footnote.copyWith(color: colors.textSecondary),
                  ),
                  if (state.error != null) StateNote(state.error!),
                  if (state.notice != null) StateNote(state.notice!),
                  if (selectionNotice.value != null &&
                      selectionNotice.value != state.notice)
                    StateNote(selectionNotice.value!),
                  if (state.phase == WirelessSetupPhase.completed)
                    StateNote(context.l10n.setupSwitchedToIp),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
