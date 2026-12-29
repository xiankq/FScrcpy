import 'dart:async';
import 'dart:io';

import 'package:hooks_riverpod/misc.dart';
import 'package:scrcpy/scrcpy.dart' show createNativeScrcpyLocalFiles;
import 'package:fscrcpy/core/activities/activity_catalog.dart';
import 'package:fscrcpy/core/activities/activity_management_provider.dart';
import 'package:fscrcpy/core/clipboard/clipboard_capabilities_provider.dart';
import 'package:fscrcpy/core/content/content_capabilities_provider.dart';
import 'package:fscrcpy/core/control/app_launch_journal.dart';
import 'package:fscrcpy/core/control/capture_resources.dart';
import 'package:fscrcpy/core/control/control_capabilities_provider.dart';
import 'package:fscrcpy/core/control/control_operations.dart';
import 'package:fscrcpy/core/control/remote_control.dart';
import 'package:fscrcpy/core/control/scrcpy_capture_adapter.dart';
import 'package:fscrcpy/core/devices/device_actions.dart';
import 'package:fscrcpy/core/devices/device_capabilities_provider.dart';
import 'package:fscrcpy/core/devices/device_resources.dart';
import 'package:fscrcpy/core/devices/models/connection_policy.dart';
import 'package:fscrcpy/core/devices/usb_authorization.dart';
import 'package:fscrcpy/core/diagnostics/diagnostic_log.dart';
import 'package:fscrcpy/core/diagnostics/models/diagnostic_record.dart';
import 'package:fscrcpy/core/diagnostics/diagnostic_log_provider.dart';
import 'package:fscrcpy/core/diagnostics/diagnostic_reporter.dart';
import 'package:fscrcpy/core/events/runtime_events.dart';
import 'package:fscrcpy/core/files/file_capabilities_provider.dart';
import 'package:fscrcpy/core/files/file_document_platform.dart';
import 'package:fscrcpy/core/files/file_resources.dart';
import 'package:fscrcpy/core/files/file_share_service.dart';
import 'package:fscrcpy/core/gallery/gallery_library_provider.dart';
import 'package:fscrcpy/core/identity/identity_management_provider.dart';
import 'package:fscrcpy/core/lifecycle/app_lifecycle.dart';
import 'package:fscrcpy/core/lifecycle/app_lifetime.dart';
import 'package:fscrcpy/core/lifecycle/app_session_provider.dart';
import 'package:fscrcpy/core/lifecycle/models/app_state.dart';
import 'package:fscrcpy/core/lifecycle/app_window_visibility_provider.dart';
import 'package:fscrcpy/core/media/audio_focus_service.dart';
import 'package:fscrcpy/core/media/audio_platform.dart';
import 'package:fscrcpy/core/media/media_capabilities_provider.dart';
import 'package:fscrcpy/core/media/media_operations.dart';
import 'package:fscrcpy/core/media/media_playback.dart';
import 'package:fscrcpy/core/media/platform_audio.dart';
import 'package:fscrcpy/core/platform/app_info.dart';
import 'package:fscrcpy/core/platform/background_policy.dart';
import 'package:fscrcpy/core/platform/models/background_event.dart';
import 'package:fscrcpy/core/platform/native_host.dart';
import 'package:fscrcpy/core/platform/platform_background_control.dart';
import 'package:fscrcpy/core/platform/platform_capabilities_provider.dart';
import 'package:fscrcpy/core/platform/platform_channels.dart';
import 'package:fscrcpy/core/platform/platform_event_handler.dart';
import 'package:fscrcpy/core/recovery/recovery_actions_provider.dart';
import 'package:fscrcpy/core/recovery/runtime_snapshot_reader.dart';
import 'package:fscrcpy/core/recovery/state_recovery.dart';
import 'package:fscrcpy/core/settings/app_settings.dart';
import 'package:fscrcpy/core/settings/settings_capabilities_provider.dart';

/// 组合应用级所有者和功能的延迟绑定；内部资源由所属模块创建与关闭。
final class AppComposition {
  AppComposition._({required this._host, required this.diagnostics});

  final NativeHost _host;
  final _lifetime = AppLifetime();
  bool get _isDisposed => _lifetime.ended;
  late final AppLifecycle lifecycle;
  late final AppWindowVisibility _windowVisibility;
  final _workbenchWindow = Object();
  late final DeviceResources _connections;
  late final AppLaunchJournal _launches;
  late final FileResources _files;
  bool _filesOpened = false;

  final DiagnosticLog? diagnostics;
  late final _diagnostics = DiagnosticReporter(diagnostics);
  late final _deviceActions = DeviceActions(
    devices: _connections.devices,
    connections: _connections.devices,
    setup: () => _connections.setup,
    isStateUnverified: () => _stateRecovery.pending,
    prepareChange: _connections.prepareChange,
    beginChange: (change) => _connections.reconnections.beginChange(change),
    cancelContent: _files.cancelContent,
    cancelUsbAttempt: (id) async {
      if (Platform.isAndroid) await _usbAuthorization.cancel(id);
    },
    cancelFiles: _files.cancelFiles,
    forgetObservation: _connections.forgetObservation,
    forgetPreferences: (id) => _preferences.forgetDevicePreferences(id),
    stopMediaIntent: (id) => _media.stopDeviceIntent(id),
    finishMediaStop: (id) => _media.finishDeviceStop(id),
    isDisposed: () => _isDisposed,
    onDisconnectRequested: _events.emitEvent,
    diagnostics: _diagnostics,
  );

  late final _preferences = AppSettings(
    preferences: _host.preferences,
    isDisposed: () => _isDisposed,
    metadata: _connections.metadata,
    applyBackgroundPolicy: (enabled) =>
        _background.apply(enabled, automatic: false),
    onChanged: _events.publishEvent,
  );

  CaptureResources? _captureInstance;
  CaptureResources get _captureResources =>
      _captureInstance ??= CaptureResources(
        scrcpy: _host.scrcpy,
        readServerQueries: () => _connections.serverQueries,
        requireConnection: _connections.devices.requireConnection,
        connectionForDevice: _connections.devices.current,
        records: _connections.records,
        preferences: _preferences,
        launches: _launches,
        diagnostics: _diagnostics,
        isDisposed: () => _isDisposed,
        isStateUnverified: () => _stateRecovery.pending,
        onChanged: _events.publishEvent,
        onCleanupFailure: _events.emitEvent,
      );

  late final _activities = ActivityCatalog(
    diagnostics: _diagnostics,
    readRevision: () => _events.cursor.revision,
    devices: _connections.devices,
    readSessions: ({deviceId}) =>
        _captureResources.readActivitySessions(deviceId: deviceId),
    readAudio: () => _captureInstance?.audioSnapshots() ?? [],
    readObservations: _connections.currentObservations,
    transfers: _files.transfers,
    disconnectDevice: (id) => _deviceActions.disconnectDevice(id),
    stopAudio: (target) => _mediaOperations.stopAudio(target),
    stopObservation: (id) => _connections.operations.stopObservation(id),
    stopVideo: (id) => _mediaOperations.stopVideo(ControlTarget(sessionId: id)),
    isDisposed: () => _isDisposed,
  );

  late final BackgroundPolicy _background = BackgroundPolicy(
    platform: Platform.isAndroid ? _backgroundControl : null,
    audioPolicy: (enabled) async {
      await _media.policy(enabled);
    },
    onEvent: (event) {
      // 后台服务被停止时，隐藏界面后不再自动重连；重新开启后台保持后恢复。
      if (event case BackgroundChanged(:final status)) {
        _connections.reconnections.setBackgroundHeld(!status.stopped);
      }
      _events.emitEvent(event);
    },
    isDisposed: () => _isDisposed,
  );

  static const _channels = PlatformChannels();
  late final _backgroundControl = PlatformBackgroundControl(
    request: _channels.request,
    isDisposed: () => _isDisposed,
  );
  late final _usbAuthorization = UsbAuthorization(
    ownerLeaseId: _host.usbOwnerLeaseId,
    request: _channels.requestOptional,
    isDisposed: () => _isDisposed,
  );
  late final _systemAudioPlatform = PlatformAudio(request: _channels.request);
  late final AudioPlatform _audioPlatform = Platform.isAndroid
      ? _systemAudioPlatform
      : AudioFocusService(backgroundPlaybackSupported: !Platform.isIOS);
  late final _platformEvents = PlatformEventHandler(
    reconnections: _connections.reconnections,
    isDisposed: () => _isDisposed,
    stopConnections: _connections.stopConnections,
    emit: _events.emitEvent,
    handleShare: _files.receiveShare,
    handleAudio: _media.handlePlatformEvent,
    stopMedia: _media.stopForHost,
    handleBackground: (status) => _background.hostChanged(status),
  );
  late final RuntimeEvents _events = RuntimeEvents(
    acceptState: ({required sequence, required telemetry}) =>
        _stateRecovery.accept(sequence: sequence, telemetry: telemetry),
    onState: (event) => _diagnostics.applicationEvent(event),
    onLocalStateChanged: () => _stateRecovery.noteLocalStateChange(),
    beforePublish: (event) => _connections.handleEvent(event),
    afterState: (event) {
      _media.handleApplicationEvent(event);
      _captureInstance?.handleApplicationEvent(event);
      if (_filesOpened) _files.handleApplicationEvent(event);
    },
    handlePlatform: (event) => _platformEvents.handle(event),
    isDisposed: () => _isDisposed,
  );
  late final MediaPlayback _media = MediaPlayback(
    captures: () => _captureResources.capture,
    readCapturedAudio: () async => _captureInstance?.audioSnapshots() ?? [],
    readSnapshot: () => _state.readSnapshot(),
    readSettings: _preferences.read,
    platform: _audioPlatform,
    emit: _events.emitEvent,
    isDisposed: () => _isDisposed,
    requireVerifiedState: () => _stateRecovery.requireVerifiedState(),
    dataDirectory: _host.directory.path,
    capture: () => ScrcpyCaptureAdapter(_host.scrcpy.api),
    diagnostics: diagnostics,
  );
  late final StateRecovery _stateRecovery = StateRecovery(
    read: (current) => _media.snapshot(current),
    emit: (event) {
      _connections.handleRecovery(event);
      _events.emitEvent(event);
    },
    isDisposed: () => _isDisposed,
  );
  late final RuntimeSnapshotReader _state = RuntimeSnapshotReader(
    readCursor: () => _events.cursor,
    readSessions: () => _captureResources.readRecoverySessions(),
    readDevices: () => _connections.devices.readDevices(),
    readAudio: () => _captureInstance?.audioSnapshots() ?? [],
    readShares: () async => await _files.sharing?.readIncomingShares() ?? [],
    readObservations: () => _connections.currentObservations(),
    readSettings: () => _host.preferences.current.values,
  );

  /// 偏好合并失败时设备记录已经合并，只留下旧 ID 下用不到的偏好；记入诊断，不打断启动或连接。
  Future<void> _mergeDevicePreferences(
    String from,
    String into, {
    bool publish = true,
  }) async {
    try {
      await _preferences.mergeDevicePreferences(
        from: from,
        into: into,
        publish: publish,
      );
    } catch (error) {
      diagnostics?.record(
        DiagnosticArea.app,
        'devices.merge.preferences_failed',
        level: LogLevel.warning,
        fields: {'errorType': error.runtimeType.toString()},
      );
    }
  }

  static Future<AppComposition> open(
    NativeHost host,
    ConnectionPolicy policy,
    DiagnosticLog? diagnostics, {
    required void Function(FileShareService?) onSharingOpened,
  }) async {
    final session = AppComposition._(host: host, diagnostics: diagnostics);
    final connections = session._connections = await DeviceResources.open(
      directory: host.directory,
      identities: host.identities,
      recoverConnections: host.recoverConnections,
      drainConnections: host.drainConnections,
      clientForIdentity: (identity) => host.clientForIdentity(
        identityPath: identity.path,
        fingerprint: identity.fingerprint,
      ),
      releaseIdentityClient: (identity) => host.releaseIdentityClient(
        identityPath: identity.path,
        fingerprint: identity.fingerprint,
      ),
      displays: host.physicalDisplays,
      companionBytes: host.companionBytes,
      scrcpyServerBytes: host.scrcpyBytes,
      burstMode: () => host.preferences.current.values.adbBurstMode,
      policy: policy,
      diagnostics: diagnostics,
      isDisposed: () => session._isDisposed,
      isStateUnverified: () => session._stateRecovery.pending,
      readEventSequence: () => session._events.cursor.sequence,
      readBackgroundKeepAlive: () =>
          host.preferences.current.values.backgroundKeepAlive,
      readSessions: () => session._captureInstance?.currentSessions() ?? [],
      readAudio: () =>
          session._captureInstance?.audioSnapshots(activeOnly: true) ?? [],
      authorizeUsb: Platform.isAndroid
          ? session._usbAuthorization.authorize
          : null,
      cancelUsb: Platform.isAndroid ? session._usbAuthorization.cancel : null,
      onCleanupFailure: session._events.emitEvent,
      onCompanionChanged: session._events.publishEvent,
      onDevicesChanged: session._events.publishEvent,
      onObservationChanged: session._events.publishEvent,
      stopWork: (id, connection, accepted) => Future.wait([
        if (session._captureInstance case final captures?)
          captures.stopForConnection(id, connection),
        session._files.stopForConnection(id, connection, accepted: accepted),
      ], eagerError: true),
      onDeviceMerged: (from, into) =>
          session._mergeDevicePreferences(from, into),
      onConnected: (id, connection) =>
          session._captureInstance?.cleanResidue(id, connection),
    );
    // 旧版本为同一台手机留下的多条记录已在打开时合并；偏好随之并入保留的记录。
    for (final (:from, :into) in connections.records.mergedOnOpen) {
      await session._mergeDevicePreferences(from, into, publish: false);
    }
    session._launches = await AppLaunchJournal.open(directory: host.directory);
    session._files = await FileResources.open(
      fileScopeId: host.fileScopeId,
      fileScopeKey: host.fileScopeKey,
      documentPlatform: FileDocumentPlatform(
        files: createNativeScrcpyLocalFiles,
        request: _channels.request,
        isDisposed: () => session._isDisposed,
      ),
      localFiles: host.localFiles,
      dataDirectory: host.directory.path,
      records: connections.records,
      requireConnection: (id) => connections.devices.requireConnection(id),
      request: () => session._connections.companion.request,
      isDisposed: () => session._isDisposed,
      isStateUnverified: () => session._stateRecovery.pending,
      diagnostics: DiagnosticReporter(diagnostics),
      onChanged: session._events.publishEvent,
      attachCatalogEvents: (source) => session._events.attachFileEvents(source),
      onSharingOpened: onSharingOpened,
    );
    session._filesOpened = true;
    session.lifecycle = AppLifecycle(
      lifetime: session._lifetime,
      closeHost: host.close,
      connections: connections,
      readCaptures: () => session._captureInstance,
      files: session._files,
      events: session._events,
      stateRecovery: session._stateRecovery,
      preferences: session._preferences,
      platformEvents: Platform.isAndroid ? _channels.events : null,
      readVisible: Platform.isAndroid
          ? session._systemAudioPlatform.readVisible
          : null,
      background: session._background,
      media: session._media,
      diagnostics: session._diagnostics,
    );
    session._windowVisibility = AppWindowVisibility(
      session.lifecycle.setVisible,
    );
    return session;
  }

  late final _mediaOperations = MediaOperations(
    videos: _media,
    audio: _media,
    screenshots: _media,
    quality: _media,
    startWithPlayer: (plan, factory) =>
        _media.startVideo(plan, playerFactory: factory),
    resizeDisplayCapture: (target, size) =>
        _captureResources.capture.resizeDisplay(target, size),
    onStopRequested: _events.emitEvent,
    isDisposed: () => _isDisposed,
    isStateUnverified: () => _stateRecovery.pending,
    diagnostics: _diagnostics,
  );
  late final _controlOperations = ControlOperations(
    sessions: _captureResources.sessions,
    isDisposed: () => _isDisposed,
    isStateUnverified: () => _stateRecovery.pending,
    diagnostics: _diagnostics,
  );
  List<Override> overrides({required Future<void> Function() close}) => [
    appSessionProvider.overrideWith(
      (ref) => AppSession(
        initialize: false,
        initializeShares: _files.sharing != null,
        initialState: AppState(
          loading: false,
          devices: _connections.devices.readDevices(),
          settings: _host.preferences.current.values,
        ),
        events: _events.stream,
        close: close,
        setVisible: (visible) =>
            _windowVisibility.set(_workbenchWindow, visible),
        diagnostics: diagnostics,
      ),
    ),
    contentReaderProvider.overrideWith((ref) => _files.content),
    remoteClipboardProvider.overrideWith((ref) => _captureResources.sessions),
    remoteControlProvider.overrideWith((ref) => _controlOperations),
    remoteAudioProvider.overrideWith((ref) => _mediaOperations),
    videoQualityControlProvider.overrideWith((ref) => _mediaOperations),
    videoScreenshotsProvider.overrideWith((ref) => _mediaOperations),
    displayReaderProvider.overrideWith(
      (ref) => _captureResources.sessions.readDisplays,
    ),
    videoDisplayProvider.overrideWith((ref) => _mediaOperations),
    activityManagementProvider.overrideWith((ref) => _activities),
    reconcileStateProvider.overrideWith((ref) => lifecycle.reconcileState),
    backgroundControlProvider.overrideWith((ref) => _backgroundControl),
    deviceReaderProvider.overrideWith((ref) => _connections.devices),
    deviceManagementProvider.overrideWith((ref) => _deviceActions),
    deviceConnectionsProvider.overrideWith((ref) => _deviceActions),
    deviceSetupProvider.overrideWith((ref) => _deviceActions),
    deviceInspectionProvider.overrideWith((ref) => _connections.devices),
    deviceAssessmentProvider.overrideWith((ref) => _connections.operations),
    deviceObservationProvider.overrideWith((ref) => _connections.operations),
    deviceCallsProvider.overrideWith((ref) => _connections.operations),
    deviceNotificationsProvider.overrideWith((ref) => _connections.operations),
    fileSearchSourceProvider.overrideWith((ref) => _files.operations),
    fileDirectoriesProvider.overrideWith((ref) => _files.operations),
    fileMutationsProvider.overrideWith((ref) => _files.operations),
    fileTransfersProvider.overrideWith((ref) => _files.operations),
    incomingSharesProvider.overrideWith((ref) => _files.operations),
    systemDocumentsProvider.overrideWith((ref) => _files.documents),
    galleryLibraryProvider.overrideWith((ref) => _files.operations),
    deviceAppsProvider.overrideWith((ref) => _connections.apps),
    deviceWakeProvider.overrideWith((ref) => _connections.operations),
    appInfoReaderProvider.overrideWith(
      (ref) =>
          () => readAppInfo(isClosed: () => _isDisposed),
    ),
    identityManagementProvider.overrideWith((ref) => _connections.identity),
    metadataManagementProvider.overrideWith((ref) => _preferences),
    settingsManagementProvider.overrideWith((ref) => _preferences),
    contentCacheControlProvider.overrideWith((ref) => _files.cache),
    transferCacheLeaseProvider.overrideWith(
      (ref) => _files.acquireTransferCacheLease,
    ),
    documentSelectionResponderProvider.overrideWith(
      (ref) => _files.documents.completeSelection,
    ),
    diagnosticLogProvider.overrideWith((ref) => diagnostics),
    videoSessionsProvider.overrideWith((ref) => _mediaOperations),
    windowVideoStartProvider.overrideWithValue(
      _mediaOperations.startVideoInWindow,
    ),
    appWindowVisibilityProvider.overrideWithValue(_windowVisibility),
  ];

  Future<void> configureOutgoingDirectory(String path) =>
      _files.cache.configure(outgoingDirectory: path);
}
