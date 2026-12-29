import 'package:fscrcpy/styles/locale.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:fscrcpy/core/errors/failure_message.dart';
import 'package:fscrcpy/core/devices/device_list_notifier.dart';
import 'package:fscrcpy/core/devices/device_readiness_provider.dart';
import 'package:fscrcpy/core/media/media_capabilities_provider.dart';
import 'package:fscrcpy/core/media/audio_sources_provider.dart';
import 'package:fscrcpy/widgets/remote_views.dart';

import 'package:fscrcpy/core/settings/models/preferences.dart';
import 'package:fscrcpy/core/settings/preferences_notifier.dart';

import 'exit_handle.dart';
import 'remote_window_toolbar.dart';

/// 所有画面读取同一设备音源；静音只改变本机输出，不停止远端采集。
class RemoteAudioControl extends HookConsumerWidget {
  const RemoteAudioControl({
    super.key,
    required this.deviceId,
    this.compact = false,
  });
  final String deviceId;

  /// 桌面工具条里的图标按钮，不带标签。
  final bool compact;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sourceOwner = ref.watch(remoteAudioProvider);
    final state = ref.watch(deviceListProvider);
    final device = state.devices
        .where((item) => item.id == deviceId)
        .firstOrNull;
    final online = ref.watch(deviceReadinessProvider(deviceId)).ready;
    final queryProvider = audioSourcesProvider(deviceId: deviceId);
    final query = ref.watch(queryProvider);
    final busy = useValueNotifier(false, [sourceOwner, deviceId]);
    final failure = useValueNotifier<AppText?>(null, [sourceOwner, deviceId]);
    useValueListenable(busy);
    useValueListenable(failure);
    bool ownsScope() =>
        context.mounted &&
        identical(ref.read(remoteAudioProvider), sourceOwner);
    final sources = query.value ?? const <DeviceAudioSnapshot>[];
    final source = sources
        .where(
          (item) => <DeviceAudioStatus>[
            .starting,
            .playing,
            .paused,
          ].contains(item.status),
        )
        .firstOrNull;
    final cleanup = source == null
        ? sources.where((item) => item.cleanupError != null).firstOrNull
        : null;
    final target = source ?? cleanup;
    final sourceId = target?.sourceId ?? '';
    final muted = source?.muted == true;
    final paused =
        source?.status == DeviceAudioStatus.paused ||
        source?.requiresUserResume == true;
    final uncertain =
        failure.value != null ||
        target != null && sourceId.isEmpty ||
        query.error != null;
    final level = int.tryParse('${device?.apiLevel}');
    final unsupported = level != null && level < 30;
    final retry =
        target == null &&
        query.error == null &&
        (failure.value != null ||
            RemoteViewsScope.of(context).audioRetryPending(deviceId));
    final label = retry
        ? context.l10n.controlAudioRetry
        : uncertain
        ? context.l10n.controlAudioRecheck
        : cleanup != null
        ? context.l10n.controlAudioRetryCleanup
        : paused
        ? context.l10n.controlAudioResume
        : muted || source == null
        ? context.l10n.controlAudioPlay
        : context.l10n.controlAudioMute;
    final status = !online
        ? context.l10n.controlAudioConnectionUnverified
        : unsupported
        ? context.l10n.controlAudioRequiresAndroid11
        : uncertain
        ? failure.value?.of(context.l10n) ??
              failureMessage(
                query.error,
                fallback: context.l10n.controlAudioReadFailed,
              )
        : cleanup != null
        ? context.l10n.controlAudioPreviousNotEnded
        : query.isLoading || source?.status == DeviceAudioStatus.starting
        ? context.l10n.controlAudioChecking
        : muted
        ? context.l10n.controlAudioMutedLocally
        : paused
        ? context.l10n.controlAudioPendingResume
        : source?.status == DeviceAudioStatus.playing
        ? context.l10n.controlAudioPlaying
        : context.l10n.controlAudioNotPlaying;
    // 记住这台设备要不要声音，下次打开画面时照做。
    Future<void> remember(bool play) => ref
        .read(preferencesProvider.notifier)
        .updateDevice(deviceId, DevicePreferences(audioOnOpen: play));
    final icon = muted || source == null
        ? LucideIcons.volumeX
        : LucideIcons.volume2;
    final description = context.l10n.controlAudioDescription(label, status);
    final onPressed = !online || unsupported || busy.value || query.isLoading
        ? null
        : () async {
            busy.value = true;
            try {
              if (retry || !uncertain) {
                final views = RemoteViewsScope.of(context);
                final audioTarget = DeviceAudioTarget(
                  deviceId: deviceId,
                  sourceId: target?.sourceId,
                );
                if (cleanup != null) {
                  await sourceOwner.stopAudio(audioTarget);
                } else if (source == null) {
                  await views.startAudio(deviceId);
                  await remember(true);
                } else if (paused) {
                  await views.resumeAudio(audioTarget);
                } else {
                  await sourceOwner.changeAudioVolume(
                    audioTarget,
                    muted: !muted,
                  );
                  await remember(muted);
                }
              }
              if (!ownsScope()) return;
              await ref.refresh(queryProvider.future).then<void>((_) {});
              if (ownsScope()) failure.value = null;
            } catch (error) {
              if (ownsScope()) {
                failure.value = failureText(
                  error,
                  fallback: AppText(
                    'controlAudioChangeFailed',
                    (l10n) => l10n.controlAudioChangeFailed,
                  ),
                );
              }
            } finally {
              if (ownsScope()) busy.value = false;
            }
          };
    return compact
        ? RemoteToolbarButton(
            icon: icon,
            label: label,
            description: description,
            active: source != null && !muted && !paused,
            onPressed: onPressed,
          )
        : RemoteToolAction(
            icon: icon,
            label: retry ? label : context.l10n.controlAudioLabel,
            description: description,
            onPressed: onPressed,
          );
  }
}
