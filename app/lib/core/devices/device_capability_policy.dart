import 'package:adb/adb.dart' show AdbCancellation;
import 'package:fscrcpy/core/devices/device_assessment.dart';
import 'package:fscrcpy/core/devices/device_capability_facts_reader.dart';
import 'package:fscrcpy/core/devices/models/device_capability_observation.dart';
import 'package:fscrcpy/core/devices/models/device_snapshot.dart';
import 'package:fscrcpy/core/settings/app_locale.dart';
import 'package:fscrcpy/core/settings/app_text.dart';

/// 根据明确的执行事实组装产品功能说明，不分派底层 JSON 探测命令。
class DeviceCapabilityPolicy implements DeviceAssessment {
  DeviceCapabilityPolicy({required this.facts, required this.burstRequested});

  final DeviceCapabilityFactsReader facts;
  final bool Function() burstRequested;

  @override
  Future<DeviceDiagnosis> diagnoseDevice(
    String deviceId, {
    AdbCancellation? cancellation,
  }) async {
    final observed = await facts.read(
      deviceId,
      diagnose: true,
      cancellation: cancellation,
    );
    final tcp = observed.observation('tcp');
    final identity = observed.identity;
    await observed.assertCurrent();
    return DeviceDiagnosis(
      device: DeviceSnapshot.fromRecord(
        observed.record,
        status: observed.connected
            ? .connected
            : observed.record.status == 'unauthorized'
            ? .unauthorized
            : .offline,
        connectionId: observed.connectionId,
      ),
      connected: observed.connected,
      connectionId: observed.connectionId,
      features: observed.features,
      observations: observed.observations,
      identity: identity,
      usbBackendAvailable: observed.usbBackendAvailable,
      tcpReachable: tcp.succeeded
          ? true
          : tcp.status == DeviceObservationStatus.error &&
                tcp.code != 'permission_denied'
          ? false
          : null,
      networkError: tcp.code,
      identityPresent: identity.succeeded
          ? true
          : identity.code == 'identity_unavailable'
          ? false
          : null,
      identityError: identity.code,
      adbBurstRequested: burstRequested(),
      wirelessProperties: observed.observation('wirelessProperties').text,
      notes: [
        if (tcp.code == 'permission_denied')
          l10n.sysDeviceNetworkPermissionDenied,
        if (observed.record.transport.name == 'tls')
          l10n.sysDevicePairingPortDiffers,
        l10n.sysDeviceMdnsUnavailableHint,
        l10n.sysDeviceNetworkStatesIndependent,
      ],
    );
  }

  @override
  Future<DeviceCapabilities> readCapabilities(
    String deviceId, {
    AdbCancellation? cancellation,
  }) async {
    final observed = await facts.read(
      deviceId,
      diagnose: false,
      cancellation: cancellation,
    );
    final api = observed.record.apiLevel;
    final connected = observed.connected;
    final entries = <DeviceCapability>[];
    void add(
      DeviceFeature feature,
      DeviceFeatureStatus status,
      AppText reason,
    ) => entries.add(
      DeviceCapability(feature: feature, status: status, reason: reason),
    );
    final shell = observed.observation('shell');
    add(
      .shell,
      !connected
          ? .unknown
          : shell.succeeded && shell.text == 'interop-capability-check'
          ? .available
          : .limited,
      !connected
          ? AppText(
              'sysDeviceConnectFirst',
              (l10n) => l10n.sysDeviceConnectFirst,
            )
          : shell.succeeded && shell.text == 'interop-capability-check'
          ? AppText(
              'sysDeviceShellVerified',
              (l10n) => l10n.sysDeviceShellVerified,
            )
          : AppText(
              'sysDeviceShellUnavailable',
              (l10n) => l10n.sysDeviceShellUnavailable,
            ),
    );
    add(
      .files,
      !connected
          ? .unknown
          : observed.observation('sync').succeeded
          ? .available
          : .limited,
      !connected
          ? AppText(
              'sysDeviceConnectFirst',
              (l10n) => l10n.sysDeviceConnectFirst,
            )
          : observed.observation('sync').succeeded
          ? AppText(
              'sysDeviceFileServiceVerified',
              (l10n) => l10n.sysDeviceFileServiceVerified,
            )
          : AppText(
              'sysDeviceFilesUnreadable',
              (l10n) => l10n.sysDeviceFilesUnreadable,
            ),
    );
    add(
      .wirelessPairing,
      api != null && api < 30
          ? .unavailable
          : observed.record.guid != null
          ? .available
          : api == null
          ? .unknown
          : .needsSetup,
      api != null && api < 30
          ? AppText('sysDeviceUsbTcpHint', (l10n) => l10n.sysDeviceUsbTcpHint)
          : observed.record.guid != null
          ? AppText('sysDevicePairedHint', (l10n) => l10n.sysDevicePairedHint)
          : api == null
          ? AppText(
              'sysDeviceWirelessPairingUnknown',
              (l10n) => l10n.sysDeviceWirelessPairingUnknown,
            )
          : AppText(
              'sysDeviceEnableWirelessDebugging',
              (l10n) => l10n.sysDeviceEnableWirelessDebugging,
            ),
    );
    final streaming = observed.streaming;
    add(
      .screen,
      api != null && api < 21
          ? .unavailable
          : !connected || api == null
          ? .unknown
          : streaming
          ? .available
          : .limited,
      api != null && api < 21
          ? AppText(
              'sysDeviceMirrorRequiresLollipop',
              (l10n) => l10n.sysDeviceMirrorRequiresLollipop,
            )
          : !connected || api == null
          ? AppText(
              'sysDeviceNotConnectedOrVersionUnknown',
              (l10n) => l10n.sysDeviceNotConnectedOrVersionUnknown,
            )
          : streaming
          ? AppText(
              'sysDeviceVideoSessionActive',
              (l10n) => l10n.sysDeviceVideoSessionActive,
            )
          : AppText(
              'sysDeviceOpenScreenToCheck',
              (l10n) => l10n.sysDeviceOpenScreenToCheck,
            ),
    );
    add(
      .clipboard,
      api != null && api < 21
          ? .unavailable
          : !connected
          ? .unknown
          : streaming
          ? .limited
          : .unknown,
      api != null && api < 21
          ? AppText(
              'sysDeviceTextChannelRequiresLollipop',
              (l10n) => l10n.sysDeviceTextChannelRequiresLollipop,
            )
          : AppText(
              'sysDeviceTextChannelHint',
              (l10n) => l10n.sysDeviceTextChannelHint,
            ),
    );
    final packages = observed.observation('packages');
    final packageReadable =
        packages.succeeded && (packages.text?.startsWith('package:') ?? false);
    add(
      .apps,
      !connected
          ? .unknown
          : packageReadable && api != null && api >= 29
          ? .available
          : .limited,
      !connected
          ? AppText(
              'sysDeviceAppsProbeNotConnected',
              (l10n) => l10n.sysDeviceAppsProbeNotConnected,
            )
          : packageReadable
          ? AppText(
              'sysDeviceAppsReadHint',
              (l10n) => l10n.sysDeviceAppsReadHint,
            )
          : AppText(
              'sysDeviceAppsUnreadable',
              (l10n) => l10n.sysDeviceAppsUnreadable,
            ),
    );
    final playing = observed.audioPlaying;
    add(
      .audio,
      playing
          ? .available
          : api != null && api < 30
          ? .unavailable
          : .unknown,
      playing
          ? AppText(
              'sysDeviceAudioPlaying',
              (l10n) => l10n.sysDeviceAudioPlaying,
            )
          : api != null && api < 30
          ? AppText(
              'sysDeviceAudioRequiresAndroid11',
              (l10n) => l10n.sysDeviceAudioRequiresAndroid11,
            )
          : AppText(
              'sysDeviceAudioCheckHint',
              (l10n) => l10n.sysDeviceAudioCheckHint,
            ),
    );
    for (final key in [DeviceFeature.notifications, DeviceFeature.calls]) {
      final feature = observed.observationCapabilities
          .where((entry) => entry.feature == key)
          .firstOrNull;
      add(
        key,
        feature?.status ?? .unknown,
        feature?.reason ??
            AppText(
              'sysDeviceStatusUnreadable',
              (l10n) => l10n.sysDeviceStatusUnreadable,
            ),
      );
    }
    add(
      .background,
      .unknown,
      AppText(
        'sysDeviceBackgroundHint',
        (l10n) => l10n.sysDeviceBackgroundHint,
      ),
    );
    // 丢弃读取期间已经被替换的设备事实。
    await observed.assertCurrent();
    return DeviceCapabilities(
      deviceId: deviceId,
      connectionId: observed.connectionId,
      capabilities: entries,
      features: observed.features,
    );
  }
}
