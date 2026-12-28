import 'dart:async';

import 'package:adb/adb.dart' show AdbCancellation;
import 'package:fscrcpy/core/activities/activities_provider.dart';
import 'package:fscrcpy/core/settings/app_locale.dart';
import 'package:fscrcpy/core/settings/app_text.dart';
import 'package:fscrcpy/core/activities/activity_management_provider.dart';
import 'package:fscrcpy/core/devices/device_apps.dart';
import 'package:fscrcpy/core/devices/device_assessment.dart';
import 'package:fscrcpy/core/devices/device_calls.dart';
import 'package:fscrcpy/core/devices/device_capabilities_provider.dart';
import 'package:fscrcpy/core/devices/device_connection_control.dart';
import 'package:fscrcpy/core/devices/device_inspection.dart';
import 'package:fscrcpy/core/devices/device_list_notifier.dart';
import 'package:fscrcpy/core/devices/device_management.dart';
import 'package:fscrcpy/core/devices/device_notifications.dart';
import 'package:fscrcpy/core/devices/device_reader.dart';
import 'package:fscrcpy/core/devices/device_setup.dart';
import 'package:fscrcpy/core/devices/models/device_battery.dart';
import 'package:fscrcpy/core/devices/models/device_snapshot.dart';
import 'package:fscrcpy/core/content/content_cache.dart';
import 'package:fscrcpy/core/control/control_capabilities_provider.dart';
import 'package:fscrcpy/core/control/video_quality.dart';
import 'package:fscrcpy/core/devices/device_observation.dart';
import 'package:fscrcpy/core/content/content_capabilities_provider.dart';
import 'package:fscrcpy/core/content/content_preview.dart';
import 'package:fscrcpy/core/diagnostics/diagnostic_log_provider.dart';
import 'package:fscrcpy/core/events/runtime_events_provider.dart';
import 'package:fscrcpy/core/identity/identity_management_provider.dart';
import 'package:fscrcpy/core/identity/identity_manager.dart';
import 'package:fscrcpy/core/lifecycle/app_session_provider.dart';
import 'package:fscrcpy/core/settings/metadata_management.dart';
import 'package:fscrcpy/core/files/file_cancellation.dart';
import 'package:fscrcpy/core/files/file_capabilities_provider.dart';
import 'package:fscrcpy/core/files/file_changes_provider.dart';
import 'package:fscrcpy/core/files/file_directories.dart';
import 'package:fscrcpy/core/files/file_mutations.dart';
import 'package:fscrcpy/core/files/file_search.dart';
import 'package:fscrcpy/core/files/file_transfers.dart';
import 'package:fscrcpy/core/files/models/file_catalog_entry.dart';
import 'package:fscrcpy/core/gallery/gallery_library.dart';
import 'package:fscrcpy/core/gallery/gallery_library_provider.dart';
import 'package:fscrcpy/core/lifecycle/app_snapshot_notifier.dart';
import 'package:fscrcpy/core/lifecycle/models/app_state.dart';
import 'package:fscrcpy/core/media/audio_error_notifier.dart';
import 'package:fscrcpy/core/media/media_capabilities_provider.dart';
import 'package:fscrcpy/core/media/remote_audio.dart';
import 'package:fscrcpy/core/media/video_sessions.dart';
import 'package:fscrcpy/core/notifications/system_notification_sink.dart';
import 'package:fscrcpy/core/notifications/system_notification_sink_provider.dart';
import 'package:fscrcpy/core/platform/app_info.dart';
import 'package:fscrcpy/core/platform/background_control.dart';
import 'package:fscrcpy/core/platform/platform_capabilities_provider.dart';
import 'package:fscrcpy/core/platform/system_settings.dart';
import 'package:fscrcpy/core/recovery/recovery_state_notifier.dart';
import 'package:fscrcpy/core/settings/preferences_notifier.dart';
import 'package:fscrcpy/core/settings/settings_capabilities_provider.dart';
import 'package:fscrcpy/core/settings/settings_management.dart';
import 'package:fscrcpy/router/route_resource_resolver_provider.dart';
import 'package:hooks_riverpod/misc.dart' show Override;

import '../../test/support/fixed_state.dart';

/// Device fixtures in every state the device list can show. Names are long on
/// purpose: they are user data and the layout must survive them.
abstract final class AuditDevices {
  static const phone = DeviceSnapshot(
    id: 'pixel',
    name: 'Pixel 8 Pro',
    model: 'GC3VE',
    androidVersion: '15',
    apiLevel: 35,
    transport: DeviceTransport.tls,
    status: DeviceConnectionStatus.connected,
    connectionId: 'pixel-live',
    battery: 78,
  );
  static const tablet = DeviceSnapshot(
    id: 'tablet',
    name: 'Galaxy Tab S9 Ultra',
    model: 'SM-X910',
    androidVersion: '14',
    status: DeviceConnectionStatus.connected,
    connectionId: 'tablet-live',
    transport: DeviceTransport.usb,
    battery: 41,
  );
  static const ip = DeviceSnapshot(
    id: 'xiaomi',
    name: '2201123C',
    status: DeviceConnectionStatus.connected,
    connectionId: 'xiaomi-live',
    transport: DeviceTransport.tcp,
    address: '192.168.10.171',
    port: 5555,
  );
  static const offline = DeviceSnapshot(
    id: 'redmi',
    name: 'Redmi Note 13 Pro+ 5G',
    status: DeviceConnectionStatus.offline,
    transport: DeviceTransport.tls,
  );
  static const failed = DeviceSnapshot(
    id: 'failed',
    name: 'Pixel 7a',
    status: DeviceConnectionStatus.failed,
    transport: DeviceTransport.tls,
    reason: 'connection refused',
  );
  static const unauthorized = DeviceSnapshot(
    id: 'unauthorized',
    name: 'OnePlus 12',
    status: DeviceConnectionStatus.unauthorized,
    transport: DeviceTransport.usb,
  );
  static const connecting = DeviceSnapshot(
    id: 'connecting',
    name: 'Nothing Phone (2a)',
    status: DeviceConnectionStatus.connecting,
    transport: DeviceTransport.tls,
  );

  static const all = [
    phone,
    tablet,
    ip,
    offline,
    failed,
    unauthorized,
    connecting,
  ];

  static DeviceSnapshot byId(String id) =>
      all.firstWhere((d) => d.id == id, orElse: () => phone);
}

/// Base provider overrides shared by every scenario.
List<Override> auditOverrides({
  List<DeviceSnapshot> devices = AuditDevices.all,
  Preferences? preferences,
  BackgroundStatus? background,
  Map<String, List<FileCatalogEntry>>? directories,
  List<FileCatalogEntry>? media,
  List<FileTransferSnapshot>? transfers,
  List<Override> extra = const [],
}) {
  final transferList = transfers ?? auditTransfers();
  return [
    deviceListProvider.overrideWith(() => FixedDeviceList(devices: devices)),
    deviceReaderProvider.overrideWithValue(_Reader(devices)),
    deviceConnectionsProvider.overrideWithValue(_Connections()),
    deviceManagementProvider.overrideWithValue(_Management()),
    deviceSetupProvider.overrideWithValue(_Setup()),
    deviceInspectionProvider.overrideWithValue(_Inspection()),
    deviceAppsProvider.overrideWithValue(_Apps()),
    deviceAssessmentProvider.overrideWithValue(_Assessment(devices)),
    deviceCallsProvider.overrideWithValue(_Calls()),
    deviceNotificationsProvider.overrideWithValue(_Notifications()),
    runtimeEventsProvider.overrideWithValue(const Stream.empty()),
    recoveryStateProvider.overrideWith(FixedRecovery.new),
    preferencesProvider.overrideWith(() => FixedPreferences(preferences)),
    audioErrorProvider.overrideWith(_Audio.new),
    appSnapshotProvider.overrideWithValue(
      AppState(loading: false, devices: devices),
    ),
    settingsManagementProvider.overrideWithValue(_Settings()),
    metadataManagementProvider.overrideWithValue(_Metadata()),
    appSessionProvider.overrideWithValue(
      AppSession(
        initialize: false,
        initialState: AppState(loading: false, devices: devices),
      ),
    ),
    identityManagementProvider.overrideWithValue(_Identity()),
    contentCacheControlProvider.overrideWithValue(_Cache()),
    diagnosticLogProvider.overrideWithValue(null),
    videoQualityControlProvider.overrideWithValue(_Quality()),
    deviceObservationProvider.overrideWithValue(_Observation()),
    transferCacheLeaseProvider.overrideWithValue((path) async => path),
    contentReaderProvider.overrideWithValue(_Content()),
    backgroundControlProvider.overrideWithValue(
      _Background(
        background ??
            BackgroundStatus(
              supported: true,
              canRequest: true,
              running: true,
              batteryRestricted: false,
              notificationPermission: true,
            ),
      ),
    ),
    appInfoReaderProvider.overrideWithValue(
      () async => const AppInfo(
        appName: 'fscrcpy',
        packageName: 'com.fscrcpy.app',
        version: '0.1.0',
        buildNumber: '7',
      ),
    ),
    // 系统提醒可用但尚未允许：工作台显示首次询问，设置里的提醒开关可点。
    systemNotificationSinkProvider.overrideWithValue(const _AlertsNotAllowed()),
    systemSettingsProvider.overrideWithValue(
      SystemSettings(
        request: (_, _) async => {'opened': true},
        launch: (_) async => false,
        operatingSystem: 'android',
      ),
    ),
    fileDirectoriesProvider.overrideWithValue(
      _Directories(directories ?? auditDirectories()),
    ),
    fileMutationsProvider.overrideWithValue(_Mutations()),
    fileSearchSourceProvider.overrideWithValue(_Search()),
    fileTransfersProvider.overrideWithValue(_Transfers(transferList)),
    fileChangesProvider.overrideWithValue(const Stream.empty()),
    galleryLibraryProvider.overrideWithValue(_Gallery(media ?? auditMedia())),
    videoSessionsProvider.overrideWithValue(_Videos()),
    remoteAudioProvider.overrideWithValue(_RemoteAudio()),
    activityManagementProvider.overrideWithValue(_Activities()),
    routeResourceResolverProvider.overrideWithValue(
      RouteResourceResolver(
        readDevice: (id) async => devices.firstWhere(
          (d) => d.id == id,
          orElse: () => AuditDevices.byId(id),
        ),
        readTransfer: (id) async => transferList.firstWhere(
          (t) => t.id == id,
          orElse: () => transferList.first,
        ),
        readSessions: (_) async => const [],
        readDirectory: (target) =>
            _Directories(directories ?? auditDirectories())
                .readDirectory(target),
        readShare: (_) async => null,
      ),
    ),
    ...extra,
  ];
}

final _now = DateTime(2026, 11, 20, 14, 30).millisecondsSinceEpoch ~/ 1000;

Map<String, List<FileCatalogEntry>> auditDirectories() {
  FileCatalogEntry folder(String parent, String name) => FileCatalogEntry(
    name: name,
    path: '$parent/$name',
    kind: 'directory',
    isDirectory: true,
    modified: _now,
  );
  FileCatalogEntry file(String parent, String name, String mime, int size) =>
      FileCatalogEntry(
        name: name,
        path: '$parent/$name',
        mime: mime,
        size: size,
        modified: _now - 3600,
        canOpen: false,
      );
  const root = '/sdcard';
  return {
    root: [
      folder(root, 'DCIM'),
      folder(root, 'Download'),
      folder(root, 'Movies'),
      folder(root, 'Android'),
      folder(root, 'Pictures'),
      file(
        root,
        'Quarterly report 2026 (final version).pdf',
        'application/pdf',
        2400000,
      ),
      file(root, 'IMG_20261120_143012.jpg', 'image/jpeg', 4100000),
      file(root, 'screen-recording-2026-11-20.mp4', 'video/mp4', 98000000),
      file(root, 'notes.txt', 'text/plain', 1200),
      file(root, 'archive.zip', 'application/zip', 52000000),
    ],
    '$root/Download': [
      file(
        '$root/Download',
        'setup.apk',
        'application/vnd.android.package-archive',
        31000000,
      ),
    ],
  };
}

List<FileCatalogEntry> auditMedia() => [
  for (var i = 0; i < 18; i++)
    FileCatalogEntry(
      name: 'IMG_2026112${i % 3}_$i.jpg',
      path: '/sdcard/DCIM/Camera/IMG_$i.jpg',
      canOpen: false,
      mime: i % 5 == 0 ? 'video/mp4' : 'image/jpeg',
      size: 3000000,
      modified: _now - i * 86400 ~/ 2,
    ),
];

List<FileTransferSnapshot> auditTransfers() => [
  FileTransferSnapshot(
    id: 't-running',
    deviceId: AuditDevices.phone.id,
    deviceName: AuditDevices.phone.name,
    name: 'screen-recording-2026-11-20.mp4',
    source: '/sdcard/Movies/screen-recording-2026-11-20.mp4',
    destination: '/Users/me/Downloads',
    status: FileTransferStatus.running,
    transferred: 41000000,
    total: 98000000,
    canCancel: true,
  ),
  FileTransferSnapshot(
    id: 't-conflict',
    deviceId: AuditDevices.phone.id,
    deviceName: AuditDevices.phone.name,
    name: 'Quarterly report 2026 (final version).pdf',
    direction: FileTransferDirection.push,
    status: FileTransferStatus.conflict,
    canCancel: true,
  ),
  FileTransferSnapshot(
    id: 't-done',
    deviceId: AuditDevices.tablet.id,
    deviceName: AuditDevices.tablet.name,
    name: 'IMG_20261120_143012.jpg',
    status: FileTransferStatus.completed,
    transferred: 4100000,
    total: 4100000,
    endedAt: _now,
    localPath: '/tmp/IMG_20261120_143012.jpg',
    canExport: true,
  ),
  FileTransferSnapshot(
    id: 't-failed',
    deviceId: AuditDevices.phone.id,
    deviceName: AuditDevices.phone.name,
    name: 'archive.zip',
    status: FileTransferStatus.failed,
    error: 'The connection to the phone was lost.',
    endedAt: _now - 600,
    canRestart: true,
  ),
];

// ------------------------------------------------------------------- fakes

class _Reader implements DeviceReader {
  _Reader(this.devices);
  final List<DeviceSnapshot> devices;
  @override
  DeviceSnapshot readDevice(String id) => devices.firstWhere(
    (d) => d.id == id,
    orElse: () => AuditDevices.byId(id),
  );
  @override
  List<DeviceSnapshot> readDevices() => devices;
}

class _Connections implements DeviceConnectionControl {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Management implements DeviceManagement {
  @override
  Future<void> cancelConnectionAttempt(String attemptId) async {}
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Setup implements DeviceSetup {
  @override
  Future<List<DiscoveredDevice>> discoverDevices({
    String? attemptId,
    AdbCancellation? cancellation,
  }) async => const [
    DiscoveredDevice(
      kind: DiscoveredDeviceKind.pairing,
      instance: 'adb-3A281FDJH000AB-pairing',
      endpoint: (address: '192.168.10.23', port: 37199),
    ),
    DiscoveredDevice(
      kind: DiscoveredDeviceKind.tls,
      instance: 'adb-R5CT21ABCDE-connect',
      endpoint: (address: '192.168.10.41', port: 41235),
      deviceId: 'tablet',
    ),
  ];
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Inspection implements DeviceInspection {
  @override
  Future<DeviceReading<DeviceBattery>> readBattery(
    String deviceId, {
    String? connectionId,
    AdbCancellation? cancellation,
  }) async => DeviceReading(
    deviceId: deviceId,
    connectionId: connectionId,
    value: const DeviceBattery(level: 78, status: DeviceBatteryStatus.charging),
  );

  @override
  Future<DeviceReading<DeviceDetails>> readDetails(
    String deviceId, {
    String? connectionId,
    AdbCancellation? cancellation,
  }) async => DeviceReading(
    deviceId: deviceId,
    connectionId: connectionId,
    value: const DeviceDetails(
      system: DeviceSystemInfo(
        model: 'Pixel 8 Pro',
        brand: 'google',
        product: 'husky',
        hardware: 'zuma',
        androidVersion: '15',
        apiLevel: 35,
        securityPatch: '2026-11-05',
        build: 'AP4A.261105.005',
        serial: '3A281FDJH000AB',
        abi: 'arm64-v8a',
      ),
      battery: DeviceBattery(
        level: 78,
        status: DeviceBatteryStatus.charging,
        temperatureC: 31.5,
        voltageMv: 4123,
      ),
      network: DeviceNetworkInfo(
        addresses: [
          DeviceNetworkAddress(interface: 'wlan0', address: '192.168.10.23'),
        ],
      ),
      memory: (totalBytes: 12 * 1024 * 1024 * 1024, availableBytes: 5 << 30),
      storage: (totalBytes: 256 * 1000 * 1000 * 1000, availableBytes: 81 << 30),
      cpuCores: 9,
    ),
  );

  @override
  Future<DeviceReading<DeviceCapacity>> readSharedStorageCapacity(
    String deviceId, {
    String? connectionId,
    AdbCancellation? cancellation,
  }) async => DeviceReading(
    deviceId: deviceId,
    connectionId: connectionId,
    value: (totalBytes: 256 * 1000 * 1000 * 1000, availableBytes: 81 << 30),
  );

  @override
  Future<DeviceReading<DeviceNetworkInfo>> readNetwork(
    String deviceId, {
    String? connectionId,
    AdbCancellation? cancellation,
  }) async => DeviceReading(
    deviceId: deviceId,
    connectionId: connectionId,
    value: const DeviceNetworkInfo(
      addresses: [
        DeviceNetworkAddress(interface: 'wlan0', address: '192.168.10.23'),
      ],
    ),
  );

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

const _apps = [
  DeviceApp(packageName: 'com.android.chrome', name: 'Chrome'),
  DeviceApp(packageName: 'com.google.android.youtube', name: 'YouTube'),
  DeviceApp(packageName: 'com.tencent.mm', name: 'WeChat'),
  DeviceApp(packageName: 'com.whatsapp', name: 'WhatsApp Messenger'),
  DeviceApp(packageName: 'com.google.android.apps.maps', name: 'Maps'),
  DeviceApp(
    packageName: 'com.spotify.music',
    name: 'Spotify: Music and Podcasts',
  ),
  DeviceApp(
    packageName: 'com.android.settings',
    name: 'Settings',
    system: true,
  ),
  DeviceApp(
    packageName: 'com.google.android.GoogleCamera',
    name: 'Pixel Camera',
  ),
];

class _Apps implements DeviceApps {
  @override
  Future<List<DeviceApp>> readInstalledApps(
    String deviceId, {
    AdbCancellation? cancellation,
  }) async => _apps;

  @override
  Future<RunningDeviceApps> readRunningApps(
    String deviceId, {
    bool allowStart = false,
    AdbCancellation? cancellation,
  }) async => RunningDeviceApps(
    deviceId: deviceId,
    apps: [
      for (final (i, app) in _apps.take(3).indexed)
        app.copyWith(taskId: i + 10),
    ],
    userId: 0,
  );

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Assessment implements DeviceAssessment {
  _Assessment(this.devices);
  final List<DeviceSnapshot> devices;

  @override
  Future<DeviceCapabilities> readCapabilities(
    String deviceId, {
    AdbCancellation? cancellation,
  }) async => DeviceCapabilities(
    deviceId: deviceId,
    capabilities: [
      for (final feature in DeviceFeature.values)
        DeviceCapability(
          feature: feature,
          status: feature == DeviceFeature.calls
              ? DeviceFeatureStatus.needsSetup
              : feature == DeviceFeature.audio
              ? DeviceFeatureStatus.limited
              : DeviceFeatureStatus.available,
          reason: const AppText.verbatim(''),
        ),
    ],
  );

  @override
  Future<DeviceDiagnosis> diagnoseDevice(
    String deviceId, {
    AdbCancellation? cancellation,
  }) async => DeviceDiagnosis(
    device: devices.firstWhere(
      (d) => d.id == deviceId,
      orElse: () => AuditDevices.byId(deviceId),
    ),
    connected: true,
    connectionId: 'live',
    usbBackendAvailable: true,
    tcpReachable: true,
    identityPresent: true,
    adbBurstRequested: false,
  );

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Calls implements DeviceCalls {
  @override
  Future<DeviceCallsSnapshot> readCalls(
    String deviceId, {
    AdbCancellation? cancellation,
  }) async => DeviceCallsSnapshot(deviceId: deviceId);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _AlertsNotAllowed extends NoopSystemNotificationSink {
  const _AlertsNotAllowed();
  @override
  Future<SystemNotificationStatus> status() async =>
      const SystemNotificationStatus(
        supported: true,
        permissionGranted: false,
        canRequest: true,
        canOpenSettings: true,
      );
}

class _Notifications implements DeviceNotifications {
  @override
  Future<DeviceNotificationsSnapshot> readNotifications(
    String deviceId, {
    AdbCancellation? cancellation,
  }) async => DeviceNotificationsSnapshot(deviceId: deviceId);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Audio extends AudioErrorNotifier {
  @override
  String? build() => null;
}

class _Settings implements SettingsManagement {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Background implements BackgroundControl {
  _Background(this.status);
  final BackgroundStatus status;
  @override
  Future<BackgroundStatus> readBackgroundStatus() async => status;
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Directories implements FileDirectories {
  _Directories(this.entries);
  final Map<String, List<FileCatalogEntry>> entries;

  @override
  Future<FileDirectorySnapshot> readDirectory(
    FileDirectoryTarget target, {
    FileCatalogFilter filter = .all,
    FileDirectorySort sort = .name,
    bool descending = false,
    int offset = 0,
    int limit = 10000,
    FileCancellation? cancellation,
  }) async => FileDirectorySnapshot(
    deviceId: target.deviceId,
    path: target.path,
    entries: entries[target.path] ?? const [],
  );

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Mutations implements FileMutations {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Search implements FileSearch {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Transfers implements FileTransfers {
  _Transfers(this.transfers);
  final List<FileTransferSnapshot> transfers;

  @override
  Future<FileTransferCollection> readTransfers() async =>
      FileTransferCollection(transfers: transfers);

  @override
  Future<FileTransferSnapshot> readTransfer(String id) async =>
      transfers.firstWhere((t) => t.id == id, orElse: () => transfers.first);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Gallery implements GalleryLibrary {
  _Gallery(this.media);
  final List<FileCatalogEntry> media;
  @override
  Stream<List<FileCatalogEntry>> readMedia(String deviceId) =>
      Stream.value(media);
}

class _Videos implements VideoSessions {
  @override
  Future<List<VideoSessionView>> readVideoSessions({String? deviceId}) async =>
      const [];
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _RemoteAudio implements RemoteAudio {
  @override
  Future<List<DeviceAudioSnapshot>> readAudioSources({
    String? deviceId,
  }) async => const [];
  @override
  Future<Set<String>> readAudioEligibleDevices() async => const {};
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Activities implements ActivityManagement {
  @override
  Future<ActivityCollection> readActivities({String? deviceId}) async {
    ActivitySnapshot activity(
      ActivityTarget target,
      DeviceSnapshot device,
      String name,
      String status,
      String impact,
    ) => ActivitySnapshot(
      target: target,
      deviceId: device.id,
      deviceName: AppText.verbatim(device.name!),
      name: AppText.verbatim(name),
      status: status,
      stopImpact: AppText.verbatim(impact),
    );
    return ActivityCollection(
      activities: [
        for (final device in [AuditDevices.phone, AuditDevices.tablet])
          if (deviceId == null || deviceId == device.id) ...[
            activity(
              ActivityTarget.connection(device.id),
              device,
              l10n.coreActivitiesConnection,
              'connected',
              l10n.coreActivitiesConnectionStopImpact,
            ),
            activity(
              ActivityTarget.observation(device.id),
              device,
              l10n.coreActivitiesObservation,
              'observing',
              l10n.coreActivitiesObservationStopImpact,
            ),
          ],
      ],
      pendingApplications: const [],
    );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Metadata implements MetadataManagement {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Identity implements IdentityManagement {
  @override
  Set<String> get globalDeviceIds => const {'pixel','tablet'};
  @override
  Future<AuthorizationIdentity> readGlobal() async => AuthorizationIdentity(
    scope: IdentityScope.global,
    fingerprint: 'SHA256:9f2c4e0b7a1d3c5e8f6a2b4d6c8e0f1a3b5d7c9e1f3a5b7d9c1e3f5a7b9d1c3e',
    affectedDeviceIds: const ['pixel', 'tablet'],
  );
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Cache implements ContentCacheControl {
  @override
  Future<CacheStatus> status() async => CacheStatus(
    budgetBytes: 2 << 30,
    usedBytes: 640 << 20,
    protectedBytes: 120 << 20,
    reclaimableBytes: 520 << 20,
    reservedBytes: 0,
    availableBytes: 1400 << 20,
    freeBytes: 48 << 30,
    retainedShareCount: 2,
  );
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Quality implements VideoQualityControl {
  @override
  Future<VideoQualityOptions> readVideoQualityOptions(String deviceId) async =>
      VideoQualityOptions(
        current: const VideoQuality(
          preset: VideoQualityPreset.balanced,
          maxSize: 1920,
          maxFps: 60,
          bitRate: 8000000,
          codec: VideoCodec.h265,
        ),
        codecs: [
          for (final codec in [
            VideoCodec.h264,
            VideoCodec.h265,
            VideoCodec.av1,
          ])
            VideoCodecOption(
              codec: codec,
              encoders: [
                VideoEncoder(
                  codec: codec,
                  name: 'c2.qti.${codec.name}.encoder',
                  hardware: true,
                ),
              ],
              decoder: VideoDecoderCapability(
                codec: codec,
                evidence: codec == VideoCodec.av1
                    ? VideoDecoderEvidence.unavailable
                    : VideoDecoderEvidence.verified,
                canAttempt: codec != VideoCodec.av1,
                reason: '',
              ),
            ),
        ],
        activeSessions: const [],
      );
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Observation implements DeviceObservation {
  DeviceObservationSnapshot _snapshot(String id) => DeviceObservationSnapshot(
    deviceId: id,
    wanted: true,
    phase: DeviceObservationPhase.observing,
    generation: 1,
    notificationsLive: true,
    callsLive: true,
  );
  @override
  Future<List<DeviceObservationSnapshot>> readObservations({
    AdbCancellation? cancellation,
  }) async => [for (final d in AuditDevices.all) _snapshot(d.id)];
  @override
  Future<DeviceObservationSnapshot> readObservation(
    String deviceId, {
    AdbCancellation? cancellation,
  }) async => _snapshot(deviceId);
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// Previews and thumbnails stay pending: tiles keep their placeholder.
class _Content implements ContentReader {
  @override
  Future<CachedContent> preview({
    required String deviceId,
    required String path,
  }) => Completer<CachedContent>().future;
  @override
  Future<CachedContent> thumbnail({
    required String deviceId,
    required String path,
    required String operationId,
    int maxSize = 256,
  }) => Completer<CachedContent>().future;
  @override
  Future<void> cancelThumbnail({
    required String deviceId,
    required String operationId,
  }) async {}
  @override
  Future<void> releaseLease(String leaseId) async {}
}
