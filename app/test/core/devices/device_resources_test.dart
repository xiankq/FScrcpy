import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:fscrcpy/core/settings/models/settings_changed.dart';
import 'package:adb/adb.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fscrcpy/core/control/display_recovery.dart';
import 'package:fscrcpy/core/devices/device_connection.dart';
import 'package:fscrcpy/core/devices/device_connection_service.dart';
import 'package:fscrcpy/core/devices/device_discovery.dart';
import 'package:fscrcpy/core/devices/device_resources.dart';
import 'package:fscrcpy/core/devices/device_service.dart';
import 'package:fscrcpy/core/devices/device_setup.dart';
import 'package:fscrcpy/core/devices/models/automatic_attempt_failure.dart';
import 'package:fscrcpy/core/devices/models/device_endpoint.dart';
import 'package:fscrcpy/core/devices/usb_authorization.dart';
import 'package:fscrcpy/core/devices/models/connection_change.dart';
import 'package:fscrcpy/core/devices/models/device_list_changed.dart';
import 'package:fscrcpy/core/devices/models/connection_policy.dart';
import 'package:fscrcpy/core/diagnostics/diagnostic_reporter.dart';
import 'package:fscrcpy/core/errors/request_failure.dart';
import 'package:fscrcpy/core/events/runtime_events.dart';
import 'package:fscrcpy/core/media/audio_platform.dart';
import 'package:fscrcpy/core/files/file_document_platform.dart';
import 'package:fscrcpy/core/files/file_resources.dart';
import 'package:fscrcpy/core/lifecycle/app_lifecycle.dart';
import 'package:fscrcpy/core/lifecycle/app_lifetime.dart';
import 'package:fscrcpy/core/media/media_playback.dart';
import 'package:fscrcpy/core/platform/background_control.dart';
import 'package:fscrcpy/core/platform/background_policy.dart';
import 'package:fscrcpy/core/identity/models/identity_selection.dart';
import 'package:fscrcpy/core/devices/models/device_metadata.dart';
import 'package:fscrcpy/core/devices/models/device_snapshot.dart';
import 'package:fscrcpy/core/recovery/state_recovery.dart';
import 'package:fscrcpy/core/recovery/models/recovery_event.dart';
import 'package:fscrcpy/core/recovery/models/runtime_snapshot.dart';
import 'package:fscrcpy/core/settings/app_settings.dart';
import 'package:fscrcpy/core/settings/models/preferences.dart';

void main() {
  test('没有组播接口时仍可找到已保存且 TCP 可达的 IPv4 端点', () async {
    final resources = await _resources();
    final server = await ServerSocket.bind(InternetAddress.loopbackIPv4, 0);
    addTearDown(server.close);
    final accepted = server.listen((connection) => connection.destroy());
    addTearDown(accepted.cancel);
    final record = await resources.records.add(
      address: server.address.address,
      port: server.port,
      serial: 'known-phone',
    );
    final discovery = DeviceDiscovery(listInterfaces: () async => []);
    addTearDown(discovery.close);
    final setup = DeviceConnectionService(
      devices: resources.devices,
      discovery: discovery,
      clientForIdentity: (_) => _UnusedClient(),
      releaseIdentityClient: (_) async {},
      policy: const ConnectionPolicy(),
      isStateUnverified: () => false,
    );
    addTearDown(setup.dispose);

    final found = await setup.discoverDevices();

    expect(found.single.endpoint, (
      address: server.address.address,
      port: server.port,
    ));
    expect(found.single.deviceId, record.id);
  });

  test('未核验的设备可用改正的端点首次核验并绑定序列号', () async {
    final resources = await _resources();
    final client = _WirelessClient(_WirelessFacts());
    final devices = DeviceService(
      records: resources.records,
      identities: resources.identities,
      clientForIdentity: (_) => client,
      prepareConnection: (_, _, _, _) async {},
      stopActivities: (_, _) async {},
    );
    addTearDown(client.services.close);
    addTearDown(devices.close);
    final record = await devices.addDevice(
      const DeviceEndpoint(address: '192.0.2.1', port: 5555),
    );
    final connected = await devices.configureDevice(
      record.id,
      const DeviceEndpoint(address: '192.0.2.2', port: 5555),
    );

    expect(connected.device.id, record.id);
    expect(connected.device.serial, 'phone');
    expect(connected.device.address, '192.0.2.2');
    expect(connected.device.status, DeviceConnectionStatus.connected);
  });

  test('无线切换拒绝已被替换的确认来源，不查询或重启后继连接', () async {
    final resources = await _resources();
    final api = _WirelessFacts();
    final client = _WirelessClient(api);
    final devices = DeviceService(
      records: resources.records,
      identities: resources.identities,
      clientForIdentity: (_) => client,
      prepareConnection: (_, _, _, _) async {},
      stopActivities: (_, _) async {},
    );
    addTearDown(client.services.close);
    addTearDown(devices.close);
    const endpoint = DeviceEndpoint(address: '192.0.2.1', port: 5555);
    final record = await devices.addDevice(endpoint);
    final original = await devices.connectDevice(record.id);
    final successor = await devices.configureDevice(record.id, endpoint);
    expect(original.device.connectionId, 'connection-0');
    expect(successor.device.connectionId, 'connection-1');
    final discovery = DeviceDiscovery();
    await discovery.close();
    final setup = DeviceConnectionService(
      devices: devices,
      discovery: discovery,
      clientForIdentity: (_) => throw StateError('不应取得候选客户端'),
      releaseIdentityClient: (_) async => throw StateError('没有候选需要释放'),
      policy: const ConnectionPolicy(),
      isStateUnverified: () => false,
    );
    addTearDown(setup.dispose);
    await expectLater(
      setup.enableWireless(
        record.id,
        endpoint.address,
        connectionId: original.device.connectionId!,
        attemptId: 'original-confirmation',
      ),
      throwsA(
        isA<RequestFailure>().having((e) => e.code, 'code', 'stale_connection'),
      ),
    );
    expect(
      devices.readDevice(record.id).connectionId,
      successor.device.connectionId,
    );
    expect(client.disconnected, ['connection-0']);
    expect(client.identityQueries, 2);
    expect(client.connects, 2);
  });

  // 防回归：手机已显示授权弹窗时页面仍只转圈，用户直到 60 秒超时才知道要在手机上点「允许」。
  test('IP 连接在手机显示授权弹窗时投影为等待允许，失败后不残留该状态', () async {
    final resources = await _resources();
    final client = _PromptingClient();
    final devices = _promptingDevices(resources, client);
    final record = await devices.addDevice(
      const DeviceEndpoint(address: '192.0.2.1', port: 5555),
    );
    final connecting = devices.connectDevice(record.id);
    await _settle(() => client.dials.isNotEmpty);
    expect(
      devices.readDevice(record.id).status,
      DeviceConnectionStatus.connecting,
    );
    client.dials.single.prompt!();
    expect(
      devices.readDevice(record.id).status,
      DeviceConnectionStatus.authorizing,
    );
    client.dials.single.result.completeError(
      const AdbException('auth_failed', 'device authorization is required'),
    );
    await expectLater(
      connecting,
      throwsA(
        isA<RequestFailure>().having((e) => e.code, 'code', 'auth_failed'),
      ),
    );
    expect(
      devices.readDevice(record.id).status,
      DeviceConnectionStatus.unauthorized,
    );
  });

  // 防回归：后台自动重连会在撤销了密钥的手机上弹出授权框。
  test('自动重连不请求授权，密钥被撤销时停止自动尝试，手动重试才请求授权', () async {
    final resources = await _resources();
    final client = _PromptingClient();
    final devices = _promptingDevices(resources, client);
    final record = await devices.addDevice(
      const DeviceEndpoint(address: '192.0.2.1', port: 5555),
    );
    await resources.records.setAutoReconnect(record.id, true);
    devices.setReconnectOwner('owner', true);
    final automatic = devices.connectAutomatically(
      record.id,
      'auto-1',
      'owner',
    );
    await _settle(() => client.dials.isNotEmpty);
    client.dials.single.result.completeError(
      const AdbException('auth_failed', 'device authorization is required'),
    );
    await expectLater(automatic, throwsA(isA<RequestFailure>()));
    final stopped = devices.readDevice(record.id);
    expect(stopped.status, DeviceConnectionStatus.unauthorized);
    expect(stopped.autoReconnect, isFalse);

    final manual = devices.connectDevice(record.id);
    await _settle(() => client.dials.length == 2);
    client.dials.last.result.completeError(
      const AdbException('auth_failed', 'device authorization is required'),
    );
    await expectLater(manual, throwsA(isA<RequestFailure>()));
    expect(client.dials.map((dial) => dial.authorize), [false, true]);
  });

  // 防回归：看画面时 Wi-Fi 断开，健康监测退休了旧连接，但手机不可达时旧连接上的活动收不了尾。
  // 自动重连先要排空旧连接，这次失败被当成「未知错误」清掉了连接意图，手机回来后也不再重连。
  test('旧连接尚未收尾时自动重连失败仍保留连接意图，收尾成功后自动连上', () async {
    final resources = await _resources();
    final client = _WirelessClient(_WirelessFacts());
    var phoneReachable = true;
    final devices = DeviceService(
      records: resources.records,
      identities: resources.identities,
      clientForIdentity: (_) => client,
      prepareConnection: (_, _, _, _) async {},
      stopActivities: (_, _) async {
        if (!phoneReachable) throw StateError('手机上的任务未确认退出');
      },
    );
    addTearDown(devices.close);
    final record = await devices.addDevice(
      const DeviceEndpoint(address: '192.0.2.1', port: 5555),
    );
    await devices.connectDevice(record.id);
    final dropped = devices.current(record.id)!;

    phoneReachable = false;
    await expectLater(
      devices.retireUnhealthy(
        record.id,
        dropped,
        reason: 'health_response_timeout',
      ),
      throwsA(isA<StateError>()),
    );
    devices.setReconnectOwner('owner', true);
    await expectLater(
      devices.connectAutomatically(record.id, 'auto-1', 'owner'),
      throwsA(anything),
    );
    final waiting = devices.readDevice(record.id);
    expect(waiting.status, DeviceConnectionStatus.offline);
    expect(waiting.autoReconnect, isTrue);
    expect(client.connects, 1);

    phoneReachable = true;
    await devices.connectAutomatically(record.id, 'auto-2', 'owner');
    expect(
      devices.readDevice(record.id).status,
      DeviceConnectionStatus.connected,
    );
    expect(client.disconnected, [dropped.device.id]);
  });

  // 防回归：模拟器高负载时 adbd 在身份探测途中关闭链路，探测以未分类的原生错误结束；
  // 自动重连把它当成需要用户处理的失败清掉了连接意图，也没有留下任何诊断，手机恢复后不再自动连接。
  test('自动重连在核验阶段遇到未知错误时保留连接意图并写入诊断，下次自动连上', () async {
    final resources = await _resources();
    final client = _DroppingProbeClient(_WirelessFacts())
      ..probeFailures.add(
        const AdbException('native_adb', 'open_probe_worker_unconfirmed'),
      );
    final failures = <AutomaticAttemptFailure>[];
    final devices = DeviceService(
      records: resources.records,
      identities: resources.identities,
      clientForIdentity: (_) => client,
      prepareConnection: (_, _, _, _) async {},
      stopActivities: (_, _) async {},
      onAutomaticAttemptFailed: failures.add,
    );
    addTearDown(devices.close);
    final record = await devices.addDevice(
      const DeviceEndpoint(address: '192.0.2.1', port: 5555),
    );
    await resources.records.setAutoReconnect(record.id, true);
    devices.setReconnectOwner('owner', true);

    await expectLater(
      devices.connectAutomatically(record.id, 'auto-1', 'owner'),
      throwsA(isA<RequestFailure>()),
    );

    final waiting = devices.readDevice(record.id);
    expect(waiting.status, DeviceConnectionStatus.offline);
    expect(waiting.autoReconnect, isTrue);
    expect(failures.map((f) => (f.deviceId, f.stage, f.retrying)), [
      (record.id, 'verify', true),
    ]);
    expect(failures.single.error, isA<AdbException>());
    await devices.connectAutomatically(record.id, 'auto-2', 'owner');
    expect(
      devices.readDevice(record.id).status,
      DeviceConnectionStatus.connected,
    );
  });

  test('自动重连遇到授权失效时停止自动尝试，诊断说明已暂停', () async {
    final resources = await _resources();
    final client = _DroppingProbeClient(_WirelessFacts())
      ..probeFailures.add(
        const AdbException('auth_failed', 'device authorization is required'),
      );
    final failures = <AutomaticAttemptFailure>[];
    final devices = DeviceService(
      records: resources.records,
      identities: resources.identities,
      clientForIdentity: (_) => client,
      prepareConnection: (_, _, _, _) async {},
      stopActivities: (_, _) async {},
      onAutomaticAttemptFailed: failures.add,
    );
    addTearDown(devices.close);
    final record = await devices.addDevice(
      const DeviceEndpoint(address: '192.0.2.1', port: 5555),
    );
    await resources.records.setAutoReconnect(record.id, true);
    devices.setReconnectOwner('owner', true);

    await expectLater(
      devices.connectAutomatically(record.id, 'auto-1', 'owner'),
      throwsA(isA<RequestFailure>()),
    );

    expect(devices.readDevice(record.id).autoReconnect, isFalse);
    expect(failures.single.retrying, isFalse);
  });

  // 首次或手动连接失败仍由用户决定是否重试，未知错误不替用户保存连接意图。
  test('手动连接在核验阶段遇到未知错误时不保留连接意图，也不写自动重连诊断', () async {
    final resources = await _resources();
    final client = _DroppingProbeClient(_WirelessFacts())
      ..probeFailures.add(
        const AdbException('native_adb', 'open_probe_worker_unconfirmed'),
      );
    final failures = <AutomaticAttemptFailure>[];
    final devices = DeviceService(
      records: resources.records,
      identities: resources.identities,
      clientForIdentity: (_) => client,
      prepareConnection: (_, _, _, _) async {},
      stopActivities: (_, _) async {},
      onAutomaticAttemptFailed: failures.add,
    );
    addTearDown(devices.close);
    final record = await devices.addDevice(
      const DeviceEndpoint(address: '192.0.2.1', port: 5555),
    );
    await resources.records.setAutoReconnect(record.id, true);

    await expectLater(
      devices.connectDevice(record.id),
      throwsA(isA<RequestFailure>()),
    );

    expect(devices.readDevice(record.id).autoReconnect, isFalse);
    expect(failures, isEmpty);
  });

  // 防回归：已用无线连过的手机再插 USB，记录被改成 USB 并丢掉无线地址；拔线后不再自动重连。
  test('无线记录改用 USB 连接时保留无线地址，拔线后仍是等待重连的无线设备', () async {
    final resources = await _resources();
    final client = _WirelessClient(_WirelessFacts());
    final devices = DeviceService(
      records: resources.records,
      identities: resources.identities,
      clientForIdentity: (_) => client,
      prepareConnection: (_, _, _, _) async {},
      stopActivities: (_, _) async {},
    );
    addTearDown(devices.close);
    final record = await devices.addDevice(
      const DeviceEndpoint(address: '192.0.2.1', port: 5555),
    );
    await devices.connectDevice(record.id);

    final usb = await devices.admitSetupCandidate(
      deviceId: record.id,
      identity: await resources.identities.prepareSetup(deviceId: record.id),
      transport: DeviceTransport.usb,
      open: (client, _) => client.connect('usb'),
    );
    expect(usb.device.transport, DeviceTransport.usb);
    expect(devices.readDevices(), hasLength(1));

    await devices.retireUnhealthy(
      record.id,
      devices.current(record.id)!,
      reason: 'transport_closed',
    );
    final unplugged = devices.readDevice(record.id);
    expect(unplugged.status, DeviceConnectionStatus.offline);
    expect(unplugged.transport, DeviceTransport.tcp);
    expect(unplugged.address, '192.0.2.1');
    expect(unplugged.port, 5555);
    expect(unplugged.autoReconnect, isTrue);
  });

  // 防回归：同一台手机经 USB 和无线各加了一次，列表里出现两台设备，偏好分散在两条记录上。
  test('新加的连接核验出是已有手机时合并为一台，沿用原名称和位置并迁移偏好', () async {
    final resources = await _resources();
    final client = _WirelessClient(_WirelessFacts());
    final merges = <({String from, String into})>[];
    final devices = DeviceService(
      records: resources.records,
      identities: resources.identities,
      clientForIdentity: (_) => client,
      prepareConnection: (_, _, _, _) async {},
      stopActivities: (_, _) async {},
      onMerged: (from, into) async => merges.add((from: from, into: into)),
    );
    addTearDown(devices.close);
    final usb = await devices.admitSetupCandidate(
      identity: await resources.identities.prepareSetup(),
      transport: DeviceTransport.usb,
      open: (client, _) => client.connect('usb'),
    );
    await devices.renameDevice(usb.deviceId, '我的手机');
    await devices.disconnectDevice(usb.deviceId);
    final other = await devices.addDevice(
      const DeviceEndpoint(address: '192.0.2.9', port: 5555),
    );

    final wifi = await devices.addDevice(
      const DeviceEndpoint(address: '192.0.2.1', port: 5555),
    );
    final connected = await devices.connectDevice(wifi.id);

    expect(devices.readDevices().map((device) => device.id), [
      wifi.id,
      other.id,
    ]);
    expect(connected.device.name, '我的手机');
    expect(connected.device.status, DeviceConnectionStatus.connected);
    expect(merges, [(from: usb.deviceId, into: wifi.id)]);
  });

  // 防回归：同一台手机留有两条记录时，「添加设备 → USB」每次都报「多条记录匹配 USB 序列号」且无从选择。
  test('USB 检查遇到同一手机的多条记录时连上较早的那条，并把其余记录合并进来', () async {
    final resources = await _resources();
    final client = _AttachedUsbClient(_WirelessFacts());
    final devices = DeviceService(
      records: resources.records,
      identities: resources.identities,
      clientForIdentity: (_) => client,
      prepareConnection: (_, _, _, _) async {},
      stopActivities: (_, _) async {},
    );
    addTearDown(devices.close);
    final discovery = DeviceDiscovery();
    await discovery.close();
    final setup = DeviceConnectionService(
      devices: devices,
      discovery: discovery,
      clientForIdentity: (_) => client,
      releaseIdentityClient: (_) async {},
      policy: const ConnectionPolicy(),
      isStateUnverified: () => false,
    );
    addTearDown(setup.dispose);
    final first = await resources.records.add(
      address: '',
      port: 0,
      transport: DeviceTransport.usb,
      serial: 'phone',
    );
    await resources.records.add(
      address: '192.0.2.1',
      port: 5555,
      serial: 'phone',
    );

    final result = await setup.connectUsb(attemptId: 'usb-check');

    expect(result.deviceId, first.id);
    final listed = devices.readDevices();
    expect(listed.map((device) => device.id), [first.id]);
    expect(listed.single.transport, DeviceTransport.usb);
    expect(resources.records.current.find(first.id)!.address, '192.0.2.1');
  });

  // 防回归：手机重启后自动重连时，恢复上次残留的伴生或显示设置暂时失败，连接意图被清掉，
  // 设备从「等待重连」变成「离线」，之后再也不自动连接。
  test('自动重连时恢复上次残留暂时失败，保留连接意图并在下次尝试连上', () async {
    final resources = await _resources();
    final client = _WirelessClient(_WirelessFacts());
    var recoveryFails = true;
    final devices = DeviceService(
      records: resources.records,
      identities: resources.identities,
      clientForIdentity: (_) => client,
      prepareConnection: (_, _, _, _) async {
        if (recoveryFails) throw StateError('上次残留的伴生暂时无法清理');
      },
      stopActivities: (_, _) async {},
    );
    addTearDown(devices.close);
    final record = await devices.addDevice(
      const DeviceEndpoint(address: '192.0.2.1', port: 5555),
    );
    await resources.records.setAutoReconnect(record.id, true);
    devices.setReconnectOwner('owner', true);

    await expectLater(
      devices.connectAutomatically(record.id, 'auto-1', 'owner'),
      throwsA(isA<StateError>()),
    );
    final waiting = devices.readDevice(record.id);
    expect(waiting.status, DeviceConnectionStatus.offline);
    expect(waiting.autoReconnect, isTrue);

    recoveryFails = false;
    await devices.connectAutomatically(record.id, 'auto-2', 'owner');
    expect(
      devices.readDevice(record.id).status,
      DeviceConnectionStatus.connected,
    );
  });

  // 防回归：首次 USB 连接失败或被拒后，每次重新检查都会多留下一条「Android 设备」。
  test('首次 USB 连接失败不留下新建记录，重试成功后只有一条设备', () async {
    final resources = await _resources();
    final api = _WirelessFacts();
    final client = _WirelessClient(api);
    addTearDown(client.services.close);
    final devices = DeviceService(
      records: resources.records,
      identities: resources.identities,
      clientForIdentity: (_) => client,
      prepareConnection: (_, _, _, _) async {},
      stopActivities: (_, _) async {},
    );
    addTearDown(devices.close);
    Future<DeviceConnectionReceipt> attempt(
      Future<AdbDevice> Function() open,
    ) async => devices.admitSetupCandidate(
      identity: await resources.identities.prepareSetup(),
      transport: DeviceTransport.usb,
      open: (_, _) => open(),
    );

    for (final code in ['auth_failed', 'cancelled']) {
      await expectLater(
        attempt(() async => throw AdbException(code)),
        throwsA(isA<RequestFailure>().having((e) => e.code, 'code', code)),
      );
      expect(devices.readDevices(), isEmpty);
    }
    final connected = await attempt(() => client.connect('usb'));

    expect(devices.readDevices().map((device) => device.id), [
      connected.deviceId,
    ]);
  });

  test('空操作、元数据导入和离线查询只创建所用能力，不创建伴生、观察、清单部署或配对', () async {
    final changes = <DeviceListChanged>[];
    var stopped = 0;
    final resources = await _resources(
      onDevicesChanged: changes.add,
      stopWork: (id, connection, accepted) async {
        expect(id, 'retired-record');
        expect(accepted, isFalse);
        stopped++;
      },
    );
    expect(resources.records.current.devices, isEmpty);
    expect(
      (await resources.identities.selectForDevice()).fingerprint,
      'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa',
    );
    resources.handleEvent(SettingsChanged(Preferences()).toApplicationEvent());
    resources.handleRecovery(const RecoveryStarted());
    resources.handleRecovery(const RecoveryFailed('unverified'));
    resources.handleRecovery(
      RecoveryCompleted(RuntimeSnapshot(sequence: 0, settings: Preferences())),
    );
    resources.handleEvent(RuntimeEvent(DeviceListChanged([])));
    await resources.prepareChange(
      const ConnectionChange(.cancel, attemptId: 'unused'),
    );
    await resources.forgetObservation('unused');
    await resources.stopConnections();

    final devices = resources.devices;
    expect(devices.readDevices(), isEmpty);
    await devices.cancelConnectionAttempt('unused-attempt');
    await resources.stopConnectionActivities(
      'retired-record',
      DeviceConnection(
        client: _UnusedClient(),
        device: const AdbDevice(
          id: 'old-connection',
          serial: 'serial',
          state: 'device',
        ),
      ),
    );
    expect(stopped, 1);

    final receipt = await resources.metadata.import(
      DeviceMetadata.parse({
        'format': 'scrcpy-connect-metadata',
        'version': 1,
        'devices': [
          {
            'name': 'Imported phone',
            'address': '192.0.2.1',
            'port': 5555,
            'transport': 'tcp',
          },
        ],
      }),
      importGlobalPreferences: false,
      apply: (commit) => commit(),
    );
    expect(changes.single.devices.single.id, receipt.receipt.deviceIds.single);

    const missing = '00000000-0000-0000-0000-000000000001';
    await expectLater(
      resources.apps.readInstalledApps(missing),
      throwsA(
        isA<RequestFailure>().having((e) => e.code, 'code', 'disconnected'),
      ),
    );
    await expectLater(
      resources.operations.readCapabilities(missing),
      throwsA(
        isA<RequestFailure>().having((e) => e.code, 'code', 'device_not_found'),
      ),
    );
    await expectLater(
      resources.operations.wakeDevice(missing),
      throwsA(
        isA<RequestFailure>().having((e) => e.code, 'code', 'disconnected'),
      ),
    );

    await resources.stopAdmission();
    await resources.close();
    await resources.close();
    resources.handleEvent(RuntimeEvent(DeviceListChanged([])));
    expect(
      devices.readDevices,
      throwsA(isA<RequestFailure>().having((e) => e.code, 'code', 'disposed')),
    );
    _expectUnused(
      resources,
      devicesUsed: true,
      operationsUsed: true,
      appsUsed: true,
    );
  });

  test('重连刷新与恢复事件只读取设备投影，不装配其他能力', () async {
    var sequenceReads = 0, settingsReads = 0;
    final resources = await _resources(
      readEventSequence: () {
        sequenceReads++;
        return 0;
      },
      readBackgroundKeepAlive: () {
        settingsReads++;
        return false;
      },
    );
    expect(resources.currentObservations(), isEmpty);
    await resources.reconnections.start();
    resources.handleEvent(RuntimeEvent(DeviceListChanged([]), sequence: 1));
    resources.handleRecovery(const RecoveryStarted());
    resources.handleRecovery(
      RecoveryCompleted(
        RuntimeSnapshot(
          sequence: 2,
          devices: [],
          settings: Preferences(backgroundKeepAlive: false),
        ),
      ),
    );
    await resources.close();
    expect(sequenceReads, 1);
    expect(settingsReads, 1);
    _expectUnused(resources, devicesUsed: true, reconnectUsed: true);
  });

  // 防回归：Android 宿主记住了上次被划掉（系统停止）的后台状态，每次启动都在内存里停止自动重连，
  // 记录仍保留连接意图，列表一直显示「等待重连」却从不发起连接。
  test('后台保持曾被系统停止时，重开应用后仍按连接意图自动重连', () async {
    var dialed = false;
    final resources = await _resources(
      readEventSequence: () => 0,
      readBackgroundKeepAlive: () => true,
      onDevicesChanged: (_) {},
      clientForIdentity: (_) {
        dialed = true;
        throw const RequestFailure('connection_refused', '手机暂时不可达');
      },
    );
    final saved = await resources.devices.addDevice(
      const DeviceEndpoint(address: '192.0.2.1', port: 5555),
    );
    await resources.records.setAutoReconnect(saved.id, true);
    final lifecycle = await _lifecycle(
      resources,
      () async {},
      background: const _StoppedBackground(),
      recovery: StateRecovery(
        read: (_) async => RuntimeSnapshot(
          sequence: 0,
          devices: resources.devices.readDevices(),
          settings: Preferences(backgroundKeepAlive: true),
        ),
        emit: resources.handleRecovery,
        isDisposed: () => false,
      ),
    );
    addTearDown(lifecycle.dispose);

    await lifecycle.activate();
    await lifecycle.setVisible(true);

    for (var turn = 0; turn < 50 && !dialed; turn++) {
      await Future<void>.delayed(Duration.zero);
    }
    expect(dialed, isTrue);
  });

  test('延迟创建的配对流程直接遵守当前恢复屏障，不依赖创建前收到事件', () async {
    final resources = await _resources();
    final discovery = DeviceDiscovery();
    await discovery.close();
    var unverified = true;
    final waiting = Completer<void>();
    final resume = Completer<void>();
    final setup = DeviceConnectionService(
      devices: resources.devices,
      discovery: discovery,
      clientForIdentity: (_) => _UnusedClient(),
      releaseIdentityClient: (_) async {},
      policy: const ConnectionPolicy(),
      isStateUnverified: () => unverified,
      delay: (_) {
        if (!waiting.isCompleted) waiting.complete();
        return resume.future;
      },
    );
    addTearDown(setup.dispose);
    final handle = await setup.beginQrPairing(attemptId: 'late-setup');
    await waiting.future;
    var settled = false;
    final blocked = expectLater(
      handle.result,
      throwsA(isA<RequestFailure>().having((e) => e.code, 'code', 'disposed')),
    ).then((_) => settled = true);
    expect(settled, isFalse);
    unverified = false;
    resume.complete();
    await blocked;
  });

  // 防回归：应用列表查询的临时 JAR 删除命令经已关闭的链路发不出去，旧连接退休一直失败，
  // 每次重连都在拨号前失败。
  test('原连接关闭时清单查询的临时文件记为残留，退休照常完成，经后继连接删除', () async {
    final resources = await _resources(
      scrcpyServerBytes: Uint8List.fromList([1]),
      stopWork: (_, _, _) async {},
    );
    final api = _QueryUpload();
    final client = _QueryClient(api);
    addTearDown(() async {
      await resources.close();
      api.allowClose = true;
      await client.services.close();
    });
    final queries = resources.serverQueries;
    final connection = DeviceConnection(
      client: client,
      device: const AdbDevice(
        id: 'query-connection',
        serial: 'phone',
        state: 'device',
      ),
    );
    await expectLater(
      queries.installedApps(connection, AdbCancellation()),
      throwsA(isA<RequestFailure>()),
    );
    api.linkClosed = true;

    await resources.stopConnectionActivities('phone', connection);
    expect(client.removed, isEmpty);

    final nextApi = _QueryUpload();
    final next = _QueryClient(nextApi, connectionId: 'next-connection');
    addTearDown(next.services.close);
    final replacement = DeviceConnection(
      client: next,
      device: const AdbDevice(
        id: 'next-connection',
        serial: 'phone',
        state: 'device',
      ),
    );
    expect(await queries.cleanResidue('phone', replacement), 1);
    expect(next.removed.single, contains('/data/local/tmp/interop-apps-'));
    expect(await queries.cleanResidue('phone', replacement), 0);
    // 残留不再属于原连接：退出时不经死链路重试。
    await resources.close();
    expect(client.removed, isEmpty);
  });

  test('原连接仍开着时清单临时文件删不掉，退休报告失败并保留原部署', () async {
    final resources = await _resources(
      scrcpyServerBytes: Uint8List.fromList([1]),
      stopWork: (_, _, _) async {},
    );
    final api = _QueryUpload();
    final client = _QueryClient(api);
    addTearDown(() async {
      api.allowClose = true;
      await resources.close();
      await client.services.close();
    });
    final connection = DeviceConnection(
      client: client,
      device: const AdbDevice(
        id: 'query-connection',
        serial: 'phone',
        state: 'device',
      ),
    );
    await expectLater(
      resources.serverQueries.installedApps(connection, AdbCancellation()),
      throwsA(isA<RequestFailure>()),
    );
    await expectLater(
      resources.stopConnectionActivities('phone', connection),
      throwsA(
        isA<RequestFailure>().having(
          (e) => e.code,
          'code',
          'apps_cleanup_unconfirmed',
        ),
      ),
    );
    api.allowClose = true;
    await resources.stopConnectionActivities('phone', connection);
    expect(client.removed, hasLength(1));
  });

  test('设备模块持有失败的清单部署，关闭重试原上传与清理责任', () async {
    final resources = await _resources(
      scrcpyServerBytes: Uint8List.fromList([1]),
    );
    final api = _QueryUpload();
    final client = _QueryClient(api);
    addTearDown(() async {
      api.allowClose = true;
      await resources.close();
      await client.services.close();
    });
    final queries = resources.serverQueries;
    final connection = DeviceConnection(
      client: client,
      device: const AdbDevice(
        id: 'query-connection',
        serial: 'phone',
        state: 'device',
      ),
    );
    final failed = throwsA(
      isA<RequestFailure>().having(
        (e) => e.code,
        'code',
        'apps_cleanup_unconfirmed',
      ),
    );
    await expectLater(
      queries.installedApps(connection, AdbCancellation()),
      failed,
    );
    await expectLater(resources.close(), failed);
    expect(resources.serverQueries, same(queries));
    expect(client.removed, isEmpty);
    expect(api.uploads, 1);
    api.allowClose = true;
    await resources.close();
    expect(client.removed, hasLength(1));
    expect(api.closed.every((id) => id == 'original-upload'), isTrue);
    expect(api.uploads, 1);
    final closed = api.closed.length;
    await resources.close();
    expect(api.closed, hasLength(closed));
    expect(() => resources.companion, throwsA(isA<RequestFailure>()));
  });

  test('停止连接等待原 USB 租约释放，停止后仍允许新的手动流程', () async {
    final ids = ['first', 'second'];
    final authorizing = {for (final id in ids) id: Completer<void>()};
    final authorized = {
      for (final id in ids) id: Completer<Map<String, dynamic>>(),
    };
    final releasing = {for (final id in ids) id: Completer<void>()};
    final released = {for (final id in ids) id: Completer<void>()};
    final cancellations = <String>[];
    final leases = <String>[];
    final usb = UsbAuthorization(
      ownerLeaseId: 'owner',
      isDisposed: () => false,
      request: (command, params) async {
        expect(params['ownerLeaseId'], 'owner');
        if (command == 'usb.authorize') {
          final id = params['attemptId'] as String;
          authorizing[id]!.complete();
          return {'ownerLeaseId': 'owner', ...await authorized[id]!.future};
        }
        if (command == 'usb.cancel') {
          cancellations.add(params['attemptId'] as String);
        } else if (command == 'usb.release') {
          final id = params['usbLeaseId'] as String;
          leases.add(id);
          releasing[id]!.complete();
          await released[id]!.future;
        } else {
          throw StateError('不应执行 $command');
        }
        return {'ownerLeaseId': 'owner', 'cancelled': true, 'released': true};
      },
    );
    final resources = await _resources(
      authorizeUsb: usb.authorize,
      cancelUsb: usb.cancel,
      onDevicesChanged: (_) {},
    );
    addTearDown(() {
      for (final id in ids) {
        if (!authorized[id]!.isCompleted) authorized[id]!.complete({});
        if (!released[id]!.isCompleted) released[id]!.complete();
      }
    });
    final setup = resources.setup;
    for (final id in ids) {
      final request = expectLater(
        setup.connectUsb(attemptId: id),
        throwsA(
          isA<RequestFailure>().having((e) => e.code, 'code', 'cancelled'),
        ),
      );
      await authorizing[id]!.future;
      var finished = false;
      final stopping = resources.stopConnections().then((_) => finished = true);
      expect(cancellations, contains(id));
      authorized[id]!.complete({'usbLeaseId': id, 'fd': 7});
      await releasing[id]!.future;
      expect(finished, isFalse);
      released[id]!.complete();
      await request;
      await stopping;
      expect(resources.setup, same(setup));
    }
    expect(leases, ids);
    await resources.close();
    expect(() => resources.companion, throwsA(isA<RequestFailure>()));
    expect(() => resources.observations, throwsA(isA<RequestFailure>()));
    expect(() => resources.serverQueries, throwsA(isA<RequestFailure>()));
  });

  test('无效 USB 描述符的回收失败仍由原设置流程持有并重试', () async {
    var authorizations = 0;
    var releaseAllowed = false;
    final releases = <String>[];
    final usb = UsbAuthorization(
      ownerLeaseId: 'owner',
      isDisposed: () => false,
      request: (command, params) async {
        expect(params['ownerLeaseId'], 'owner');
        if (command == 'usb.authorize') {
          authorizations++;
          return {
            'ownerLeaseId': 'owner',
            'usbLeaseId': 'original-lease',
            'fd': 'invalid',
          };
        }
        if (command == 'usb.cancel') {
          expect(params['attemptId'], 'original');
          return {'ownerLeaseId': 'owner', 'cancelled': true};
        }
        expect(command, 'usb.release');
        releases.add(params['usbLeaseId'] as String);
        return {'ownerLeaseId': 'owner', 'released': releaseAllowed};
      },
    );
    final resources = await _resources(
      authorizeUsb: usb.authorize,
      cancelUsb: usb.cancel,
    );
    addTearDown(() => releaseAllowed = true);
    final setup = resources.setup;
    await expectLater(
      setup.connectUsb(attemptId: 'original'),
      throwsA(
        isA<DeviceSetupFailure>().having(
          (error) => error.code,
          'code',
          'setup_cleanup_unconfirmed',
        ),
      ),
    );
    await expectLater(resources.close(), throwsA(isA<RequestFailure>()));
    expect(resources.setup, same(setup));
    expect(authorizations, 1);
    expect(releases, isNotEmpty);
    releaseAllowed = true;
    await resources.close();
    final closed = releases.length;
    await resources.close();
    expect(releases, hasLength(closed));
    expect(releases.every((lease) => lease == 'original-lease'), isTrue);
    expect(authorizations, 1);
  });

  test('应用退出等待迟到 USB 租约，重试原资源后最后释放宿主', () async {
    final authorizing = Completer<void>();
    final authorized = Completer<Map<String, dynamic>>();
    final releasing = Completer<void>();
    final released = Completer<void>();
    final cancellations = <String>[];
    final leases = <String>[];
    var releaseAllowed = false;
    final usb = UsbAuthorization(
      ownerLeaseId: 'owner',
      isDisposed: () => false,
      request: (command, params) async {
        expect(params['ownerLeaseId'], 'owner');
        if (command == 'usb.authorize') {
          expect(params['attemptId'], 'usb-original');
          authorizing.complete();
          return {'ownerLeaseId': 'owner', ...await authorized.future};
        }
        if (command == 'usb.cancel') {
          cancellations.add(params['attemptId'] as String);
        } else if (command == 'usb.release') {
          leases.add(params['usbLeaseId'] as String);
          if (!releaseAllowed) throw StateError('USB release unconfirmed');
          releasing.complete();
          await released.future;
        } else {
          throw StateError('不应执行 $command');
        }
        return {'ownerLeaseId': 'owner', 'cancelled': true, 'released': true};
      },
    );
    final resources = await _resources(
      authorizeUsb: usb.authorize,
      cancelUsb: usb.cancel,
    );
    final observations = resources.observations;
    final companion = resources.companion;
    var companionClosed = false;
    final subscription = companion.updates.listen(
      (_) {},
      onDone: () => companionClosed = true,
    );
    addTearDown(subscription.cancel);
    addTearDown(() {
      releaseAllowed = true;
      if (!released.isCompleted) released.complete();
    });
    var hostCloses = 0;
    final lifecycle = await _lifecycle(resources, () async {
      expect(companionClosed, isTrue);
      hostCloses++;
      if (hostCloses == 1) throw StateError('host release unconfirmed');
    });
    final setup = resources.setup;
    final request = setup.connectUsb(attemptId: 'usb-original');
    final requestChecked = expectLater(request, throwsA(isA<RequestFailure>()));
    await authorizing.future;
    var closeFinished = false;
    final closing = lifecycle.dispose();
    final closeChecked = expectLater(
      closing,
      throwsA(isA<StateError>()),
    ).then((_) => closeFinished = true);
    await Future<void>.delayed(Duration.zero);
    expect(closeFinished, isFalse);
    expect(cancellations, ['usb-original']);
    authorized.complete({'usbLeaseId': 'original-lease', 'fd': 7});
    await requestChecked;
    await closeChecked;
    expect(lifecycle.isDisposed, isTrue);
    expect(hostCloses, 0);
    expect(leases, isNotEmpty);
    expect(leases.every((lease) => lease == 'original-lease'), isTrue);
    expect(companionClosed, isFalse);
    expect(resources.setup, same(setup));
    expect(resources.observations, same(observations));
    expect(resources.companion, same(companion));
    expect(() => resources.apps, throwsA(isA<RequestFailure>()));

    releaseAllowed = true;
    var retryFinished = false;
    final retry = expectLater(
      lifecycle.dispose(),
      throwsA(isA<StateError>()),
    ).then((_) => retryFinished = true);
    await releasing.future;
    expect(retryFinished, isFalse);
    expect(companionClosed, isFalse);
    released.complete();
    await retry;
    await Future<void>.delayed(Duration.zero);
    expect(companionClosed, isTrue);
    expect(hostCloses, 1);
    expect(cancellations.every((id) => id == 'usb-original'), isTrue);
    expect(leases.every((lease) => lease == 'original-lease'), isTrue);
    final releases = leases.length;
    await lifecycle.dispose();
    expect(hostCloses, 2);
    await lifecycle.dispose();
    expect(hostCloses, 2);
    expect(leases, hasLength(releases));
  });
}

Future<AppLifecycle> _lifecycle(
  DeviceResources resources,
  Future<void> Function() closeHost, {
  BackgroundControl? background,
  StateRecovery? recovery,
}) async {
  final directory = resources.identities.directory;
  final settings = AppSettings(
    preferences: await AppSettings.prepare(directory),
    metadata: resources.metadata,
    onChanged: (_) {},
  );
  final events = RuntimeEvents(
    acceptState: ({required sequence, required telemetry}) => true,
    onState: (_) {},
    beforePublish: (_) {},
    afterState: (_) {},
    handlePlatform: (_) async {},
    isDisposed: () => false,
  );
  final files = await FileResources.open(
    fileScopeId: 'test-file-scope',
    fileScopeKey: 'test-file-owner',
    documentPlatform: FileDocumentPlatform(
      files: () async => LocalFiles(_RecoveryFiles()),
      request: (_, _) async => throw StateError('没有平台文档请求'),
      isDisposed: () => false,
    ),
    localFiles: _UnusedLocalFiles(),
    dataDirectory: directory.path,
    records: resources.records,
    requireConnection: (_) => throw StateError('没有文件连接'),
    request: () => throw StateError('没有缩略图任务'),
    isDisposed: () => false,
    isStateUnverified: () => false,
    diagnostics: DiagnosticReporter(null),
    onChanged: (_) {},
    attachCatalogEvents: events.attachFileEvents,
    onSharingOpened: (_) {},
  );
  addTearDown(files.close);
  final media = MediaPlayback(
    captures: () => throw StateError('退出不应创建捕获能力'),
    readCapturedAudio: () async =>
        recovery == null ? throw StateError('退出不应读取捕获音源') : const [],
    readSnapshot: () async => throw StateError('退出不应恢复业务状态'),
    readSettings: settings.read,
    platform: _UnusedAudioPlatform(),
    emit: (_) {},
    isDisposed: () => false,
    requireVerifiedState: () {},
    dataDirectory: directory.path,
    capture: () => throw StateError('退出不应创建捕获适配器'),
  );
  return AppLifecycle(
    lifetime: AppLifetime(),
    closeHost: closeHost,
    connections: resources,
    readCaptures: () => null,
    files: files,
    events: events,
    stateRecovery:
        recovery ??
        StateRecovery(
          read: (_) async => throw StateError('退出不应发起恢复'),
          emit: (_) {},
          isDisposed: () => false,
        ),
    preferences: settings,
    platformEvents: null,
    readVisible: null,
    background: BackgroundPolicy(
      platform: background,
      audioPolicy: (_) async {},
      onEvent: (_) {},
      isDisposed: () => false,
    ),
    media: media,
    diagnostics: DiagnosticReporter(null),
  );
}

class _RecoveryFiles implements NativeLocalFilesApi {
  @override
  Future<String> openScope(
    String key,
    List<Uint8List> roots,
    int timeoutMs,
  ) async => 'recovered-documents';
  @override
  Future<void> closeScope(String id, int timeoutMs) async {}
  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw StateError('空恢复不应复制文件：${invocation.memberName}');
}

void _expectUnused(
  DeviceResources resources, {
  bool devicesUsed = false,
  bool reconnectUsed = false,
  bool operationsUsed = false,
  bool appsUsed = false,
}) {
  final disposed = throwsA(
    isA<RequestFailure>().having((error) => error.code, 'code', 'disposed'),
  );
  if (!devicesUsed) expect(() => resources.devices, disposed);
  expect(() => resources.setup, disposed);
  if (!reconnectUsed) expect(() => resources.reconnections, disposed);
  expect(() => resources.companion, disposed);
  expect(() => resources.serverQueries, disposed);
  expect(() => resources.observations, disposed);
  if (!appsUsed) expect(() => resources.apps, disposed);
  if (!operationsUsed) expect(() => resources.operations, disposed);
  expect(() => resources.identity, disposed);
}

Future<DeviceResources> _resources({
  Future<UsbAccess> Function(UsbAuthorizationRequest)? authorizeUsb,
  Future<void> Function(String)? cancelUsb,
  Future<void> Function(String, DeviceConnection, bool)? stopWork,
  int Function()? readEventSequence,
  bool Function()? readBackgroundKeepAlive,
  Uint8List? scrcpyServerBytes,
  void Function(DeviceListChanged)? onDevicesChanged,
  FutureOr<AdbClient> Function(IdentitySelection)? clientForIdentity,
}) async {
  final temporary = await Directory.systemTemp.createTemp('device-resources-');
  final directory = Directory(await temporary.resolveSymbolicLinks());
  addTearDown(() => directory.delete(recursive: true));
  final resources = await DeviceResources.open(
    directory: directory,
    identities: _Identities(),
    recoverConnections: () async {},
    drainConnections: () async {},
    clientForIdentity:
        clientForIdentity ?? (_) => throw StateError('此流程不应创建 SDK 客户端'),
    releaseIdentityClient: (_) async => throw StateError('没有候选客户端需要释放'),
    displays: DisplayRecovery(timeout: const Duration(seconds: 1)),
    companionBytes: Uint8List(0),
    scrcpyServerBytes: scrcpyServerBytes ?? Uint8List(0),
    burstMode: () => false,
    policy: const ConnectionPolicy(),
    diagnostics: null,
    isDisposed: () => false,
    isStateUnverified: () => false,
    readEventSequence:
        readEventSequence ?? () => throw StateError('不应通过空操作读取事件水位'),
    readBackgroundKeepAlive:
        readBackgroundKeepAlive ?? () => throw StateError('不应通过空操作读取重连偏好'),
    readSessions: () => throw StateError('重连不应读取捕获会话'),
    readAudio: () => throw StateError('重连不应读取设备音源'),
    authorizeUsb: authorizeUsb,
    cancelUsb: cancelUsb,
    onCleanupFailure: (_) => throw StateError('此流程不应发布回收失败'),
    onCompanionChanged: (_) => throw StateError('此流程不应发布伴生事件'),
    onDevicesChanged:
        onDevicesChanged ?? (_) => throw StateError('此流程不应修改设备投影'),
    onObservationChanged: (_) => throw StateError('此流程不应发布观察事件'),
    stopWork: stopWork ?? (_, _, _) async => throw StateError('没有设备活动需要停止'),
  );
  addTearDown(resources.close);
  return resources;
}

class _Identities implements AdbIdentities {
  @override
  Future<void> prepareIdentity(String path) async {}
  @override
  Future<AdbIdentityInfo?> inspectIdentity(String path) async =>
      const AdbIdentityInfo(
        fingerprint:
            'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa',
        fingerprintAlgorithm: 'sha256',
        fingerprintInput: 'adb-public-key',
        bits: 2048,
        exponent: 65537,
      );
  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw StateError('没有身份修改：${invocation.memberName}');
}

class _UnusedClient implements AdbClient {
  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw StateError('未使用的连接不应查询或执行原生命令：${invocation.memberName}');
}

final class _WirelessFacts implements NativeAdbApi {
  @override
  Future<AdbConnectionFacts> connectionFacts(String id) async =>
      AdbConnectionFacts(
        officialServer: false,
        closed: false,
        features: const [],
        connectionId: id,
      );

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw StateError('旧确认不应调用原生命令：${invocation.memberName}');
}

final class _WirelessClient implements AdbClient {
  _WirelessClient(_WirelessFacts api) {
    services = AdbServices(() => api, (device) async => device, () {});
  }
  @override
  late final AdbServices services;
  @override
  final capabilities = const AdbCapabilities(
    officialServer: false,
    suppressAuthorizationPrompt: true,
    forceTlsWithoutMdns: true,
    androidUsbFd: false,
  );
  var connects = 0, identityQueries = 0;
  final disconnected = <String>[];
  @override
  Future<AdbDevice> connect(
    String address, {
    bool requireTls = false,
    bool authorize = true,
    Duration timeout = const Duration(seconds: 15),
    AdbConnectOptions? directOptions,
    AdbCancellation? cancellation,
    void Function()? onAuthorizationRequested,
  }) async => AdbDevice(
    id: 'connection-${connects++}',
    serial: 'phone',
    state: 'device',
  );

  @override
  Future<void> disconnect(AdbDevice device) async =>
      disconnected.add(device.id);

  @override
  Stream<AdbShellEvent> shell(
    AdbDevice device,
    String command, {
    Duration timeout = const Duration(minutes: 5),
    AdbCancellation? cancellation,
  }) async* {
    expect(command, contains('ro.serialno'));
    identityQueries++;
    yield AdbShellEvent(
      .stdout,
      Uint8List.fromList(
        utf8.encode(
          'phone\x00phone\x00Phone\x0014\x0034\x00\x00remote-boot\x00',
        ),
      ),
    );
    yield AdbShellEvent(.exit, Uint8List(0), exitCode: 0);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw StateError('不应调用其他连接能力：${invocation.memberName}');
}

/// 身份探测按队列依次失败，用完后正常应答；模拟链路在探测途中被手机关闭。
final class _DroppingProbeClient extends _WirelessClient {
  _DroppingProbeClient(super.api);
  final probeFailures = <Object>[];
  @override
  Stream<AdbShellEvent> shell(
    AdbDevice device,
    String command, {
    Duration timeout = const Duration(minutes: 5),
    AdbCancellation? cancellation,
  }) {
    if (probeFailures.isEmpty) {
      return super.shell(
        device,
        command,
        timeout: timeout,
        cancellation: cancellation,
      );
    }
    return Stream.error(probeFailures.removeAt(0));
  }
}

/// 桌面官方服务器的 USB 枚举：只接着一台序列号为 phone 的手机。
final class _AttachedUsbClient extends _WirelessClient
    implements AdbTransportDiscovery {
  _AttachedUsbClient(super.api);
  @override
  Future<AdbDevice> attachUsb(
    AdbTransport transport, {
    bool authorize = true,
    Duration timeout = const Duration(seconds: 15),
    AdbCancellation? cancellation,
    void Function()? onAuthorizationRequested,
  }) {
    expect(transport.usbPath, 'usb:1-1');
    return super.connect(transport.serial, cancellation: cancellation);
  }

  @override
  Future<List<AdbTransport>> transports({
    Duration timeout = const Duration(seconds: 3),
    AdbCancellation? cancellation,
  }) async => const [
    AdbTransport(serial: 'phone', state: 'device', usbPath: 'usb:1-1'),
  ];
}

final class _QueryUpload implements NativeAdbApi {
  bool allowClose = false;
  bool linkClosed = false;
  @override
  Future<AdbConnectionFacts> connectionFacts(String id) async =>
      AdbConnectionFacts(
        officialServer: false,
        closed: linkClosed,
        features: const [],
      );

  var uploads = 0;
  final closed = <String>[];
  @override
  Future<String> sync(String id, AdbSyncRequest request, int timeoutMs) async {
    expect(id, 'query-connection');
    uploads++;
    return 'original-upload';
  }

  @override
  Future<NativeAdbEvent?> next(String operationId) async => NativeAdbEvent(
    kind: 'done',
    bytes: Uint8List(0),
    done: true,
    transferred: 1,
  );
  @override
  Future<void> write(String id, AdbServiceInput input) async {}
  @override
  Future<void> cancel(String operationId) async {
    closed.add(operationId);
    if (!allowClose) throw StateError('upload close unconfirmed');
  }

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw StateError('清单查询不应调用其他 SDK 能力：${invocation.memberName}');
}

final class _UnusedLocalFiles implements NativeAdbLocalFileApi {
  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw StateError('关闭和空恢复不应读取本机文件：${invocation.memberName}');
}

final class _QueryClient implements AdbClient {
  _QueryClient(_QueryUpload api, {this.connectionId = 'query-connection'}) {
    services = AdbServices(() => api, (device) async => device, () {});
  }
  @override
  late final AdbServices services;
  final String connectionId;
  final removed = <String>[];
  @override
  Stream<AdbShellEvent> shell(
    AdbDevice device,
    String command, {
    Duration timeout = const Duration(minutes: 5),
    AdbCancellation? cancellation,
  }) async* {
    expect(device.id, connectionId);
    expect(command, startsWith('rm -f -- '));
    removed.add(command);
    final marker = RegExp(r'__INTEROP_QUERY_REMOVE_[0-9a-f-]+__:')
        .firstMatch(command)![0]!;
    yield AdbShellEvent(
      .stdout,
      Uint8List.fromList(utf8.encode('\n${marker}0\n')),
    );
    yield AdbShellEvent(.exit, Uint8List(0), exitCode: 0);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw StateError('清单查询不应创建其他客户端能力：${invocation.memberName}');
}

class _UnusedAudioPlatform implements AudioPlatform {
  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw StateError('退出不应创建平台播放器');
}

final class _StoppedBackground implements BackgroundControl {
  const _StoppedBackground();

  @override
  Future<void> setNotificationLanguage(String languageTag) async {}

  static const _status = BackgroundStatus(
    supported: true,
    stopped: true,
    stopReason: BackgroundStopReason.system,
  );
  @override
  Future<BackgroundStatus> readBackgroundStatus() async => _status;
  @override
  Future<BackgroundStatus> requestBackground({
    required bool enabled,
    bool automatic = false,
    bool askNotificationPermission = false,
  }) async => _status;
}

// 连接路径里有真实的文件读写，慢的运行器需要的事件循环轮次不固定，按时间上限等待。
Future<void> _settle(bool Function() done) async {
  final watch = Stopwatch()..start();
  while (!done() && watch.elapsed < const Duration(seconds: 5)) {
    await Future<void>.delayed(const Duration(milliseconds: 1));
  }
  expect(done(), isTrue);
}

DeviceService _promptingDevices(
  DeviceResources resources,
  _PromptingClient client,
) {
  final devices = DeviceService(
    records: resources.records,
    identities: resources.identities,
    clientForIdentity: (_) => client,
    prepareConnection: (_, _, _, _) async {},
    stopActivities: (_, _) async {},
  );
  addTearDown(devices.close);
  return devices;
}

/// 只在 ADB 边界替换：记录是否请求授权，并由测试决定何时提示与结束握手。
final class _PromptingClient implements AdbClient {
  final dials =
      <
        ({bool authorize, void Function()? prompt, Completer<AdbDevice> result})
      >[];
  @override
  final capabilities = const AdbCapabilities(
    officialServer: false,
    suppressAuthorizationPrompt: true,
    forceTlsWithoutMdns: true,
    androidUsbFd: false,
  );
  @override
  Future<AdbDevice> connect(
    String address, {
    bool requireTls = false,
    bool authorize = true,
    Duration timeout = const Duration(seconds: 15),
    AdbConnectOptions? directOptions,
    AdbCancellation? cancellation,
    void Function()? onAuthorizationRequested,
  }) {
    final result = Completer<AdbDevice>();
    dials.add((
      authorize: authorize,
      prompt: onAuthorizationRequested,
      result: result,
    ));
    return result.future;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw StateError('不应调用其他连接能力：${invocation.memberName}');
}
