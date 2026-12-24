import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:fscrcpy/core/devices/models/device_import_receipt.dart';
import 'package:fscrcpy/core/devices/models/device_metadata.dart';
import 'package:fscrcpy/core/devices/models/device_record.dart';
import 'package:fscrcpy/core/devices/models/device_records_import.dart';
import 'package:fscrcpy/core/devices/models/device_records_snapshot.dart';
import 'package:uuid/uuid.dart';
import 'package:fscrcpy/core/settings/app_locale.dart';
import 'package:fscrcpy/utils/stored_json.dart';

export 'package:fscrcpy/core/devices/models/device_record.dart'
    show DeviceRecord, DeviceTransport, DeviceRecordsFailure;

const _maximumBytes = 8 * 1024 * 1024;
const _maximumDevices = 256;
const _maximumImports = 1024;
final _queues = <String, Future<void>>{};
final _random = Random.secure();
typedef DeviceIdFactory = String Function();
typedef DeviceRecordsCommit = Future<void> Function(
  File temporary,
  File destination,
);

/// 本 isolate 的设备记录所有者；其他 isolate 向它发请求，不同时写入同一文件。
/// 同目录实例共用队列与建议锁，每次提交读取最新磁盘值；仅在原子替换成功后发布内存快照。
final class DeviceRecordStorage {
  DeviceRecordStorage._(this.directory, this._idFactory, this._commitFile);
  final Directory directory;
  final DeviceIdFactory _idFactory;
  final DeviceRecordsCommit _commitFile;
  late DeviceRecordsSnapshot _current;
  DeviceRecordsSnapshot get current => _current;

  /// 打开时合并掉的重复记录（较晚的并入较早的）；应用据此迁移按设备 ID 保存的偏好。
  List<({String from, String into})> mergedOnOpen = const [];
  File get file => File.fromUri(directory.uri.resolve('devices.json'));

  static Future<DeviceRecordStorage> open({
    required Directory directory,
    String? identityFingerprint,
    DeviceIdFactory? idFactory,
    DeviceRecordsCommit? commitFile,
  }) async {
    if (identityFingerprint != null) _fingerprint(identityFingerprint);
    await directory.create(recursive: true);
    final owner = DeviceRecordStorage._(
      Directory(await directory.resolveSymbolicLinks()),
      idFactory ?? const Uuid().v4,
      commitFile ??
          (temporary, destination) async {
            await temporary.rename(destination.path);
          },
    );
    await owner._exclusive(() async {
      final saved = await owner._read();
      final original =
          saved?.snapshot ??
          DeviceRecordsSnapshot(
            devices: const [],
            identityFingerprint: identityFingerprint ?? '',
            deviceIdentityFingerprints: const {},
          );
      final fingerprint = identityFingerprint ?? original.identityFingerprint;
      final reconciled = _reconcileIdentities(
        original,
        fingerprint,
        original.deviceIdentityFingerprints,
      );
      // 旧版本可能为同一台手机分别留下 USB 和无线两条记录；没有存活连接的才合并。
      final (next, merged) = _mergeStoredDuplicates(reconciled);
      // 读取损坏或新格式会在此前失败，绝不覆盖原文件。
      if (saved == null ||
          saved.version != 3 ||
          fingerprint != original.identityFingerprint ||
          merged.isNotEmpty) {
        await owner._write(next);
      }
      owner._current = next;
      owner.mergedOnOpen = List.unmodifiable(merged);
    });
    return owner;
  }

  Future<DeviceRecordsSnapshot> reload() => _exclusive(() async {
    final saved = await _requiredRead();
    return _current = saved;
  });

  /// 应用已确认冷启动没有存活连接后调用；普通打开和热重附着不重置执行状态。
  Future<void> markConnectionsOffline() async {
    await _change(
      (saved) => _snapshot(
        saved,
        devices: saved.devices.map(
          (device) => device.status == 'unauthorized'
              ? device
              : device.copyWith(status: 'offline'),
        ),
      ),
    );
  }

  Future<DeviceRecord> add({
    required String address,
    required int port,
    DeviceTransport transport = DeviceTransport.tcp,
    String name = unnamedDeviceName,
    String? guid,
    String? serial,
    String? identityFingerprint,
  }) async {
    if (identityFingerprint != null) _fingerprint(identityFingerprint);
    DeviceRecord? added;
    await _change((saved) {
      final record = DeviceRecord(
        id: _allocateId(saved.devices.map((d) => d.id).toSet()),
        name: name,
        address: address,
        port: port,
        transport: transport,
        guid: guid,
        serial: serial,
      );
      added = record;
      return _snapshot(
        saved,
        devices: [...saved.devices, record],
        fingerprints: {
          ...saved.deviceIdentityFingerprints,
          record.id: ?identityFingerprint,
        },
      );
    });
    return added!;
  }

  /// 更新函数在队列内作用于最新记录，避免两个并发修改覆盖彼此字段。
  Future<DeviceRecord> update(
    String id,
    DeviceRecord Function(DeviceRecord current) change,
  ) async {
    DeviceRecord? updated;
    await _change((saved) {
      final original = _requireDevice(saved, id);
      final next = DeviceRecord.fromJson(change(original).toJson());
      if (next.id != id) {
        throw DeviceRecordsFailure(
          'invalid_device_id',
          l10n.sysDeviceUpdateCantChangeId,
        );
      }
      updated = next;
      return _snapshot(
        saved,
        devices: saved.devices.map((record) => record.id == id ? next : record),
      );
    });
    return updated!;
  }

  Future<DeviceRecord> rename(String id, String name) =>
      update(id, (record) => record.copyWith(name: name));
  Future<DeviceRecord> setAutoReconnect(String id, bool enabled) =>
      update(id, (record) => record.copyWith(autoReconnect: enabled));
  Future<DeviceRecord> setObservationWanted(String id, bool wanted) =>
      update(id, (record) => record.copyWith(observationWanted: wanted));

  Future<void> remove(String id) async {
    await _change((saved) {
      _requireDevice(saved, id);
      final fingerprints = {...saved.deviceIdentityFingerprints}..remove(id);
      return _snapshot(
        saved,
        devices: saved.devices.where((record) => record.id != id),
        fingerprints: fingerprints,
      );
    });
  }

  /// 把已核验为同一台手机的 [from] 并入 [into]，保留 [into] 的 ID 和存活连接。
  /// 合并后的记录放在两者中较早的位置；[from] 的身份绑定和导入回执改指向 [into]。
  Future<DeviceRecord> mergeInto({
    required String from,
    required String into,
  }) async {
    DeviceRecord? result;
    await _change((saved) {
      final keep = _requireDevice(saved, into);
      final other = _requireDevice(saved, from);
      if (!sameVerifiedDevice(keep, other) ||
          saved.deviceIdentityFingerprints[from] !=
              saved.deviceIdentityFingerprints[into]) {
        throw DeviceRecordsFailure(
          'device_identity_mismatch',
          l10n.sysLinkPairingGuidMismatch,
        );
      }
      final merged = result = mergeDeviceRecords(
        keep,
        other,
        keepIsOlder: saved.devices.indexOf(keep) < saved.devices.indexOf(other),
      );
      return _withMerged(saved, from: from, merged: merged);
    });
    return result!;
  }

  /// 只保存 ADB 已给出的公开指纹，不接受或生成密钥材料。
  Future<void> bindIdentity(String id, String? fingerprint) async {
    if (fingerprint != null) _fingerprint(fingerprint);
    await _change((saved) {
      _requireDevice(saved, id);
      final fingerprints = {...saved.deviceIdentityFingerprints};
      if (fingerprint == null) {
        fingerprints.remove(id);
      } else {
        fingerprints[id] = fingerprint;
      }
      return _reconcileIdentities(
        saved,
        saved.identityFingerprint,
        fingerprints,
      );
    });
  }

  Future<void> setIdentityFingerprints({
    required String global,
    Map<String, String>? devices,
  }) async {
    _fingerprint(global);
    final fingerprints = devices == null
        ? null
        : Map<String, String>.of(devices);
    for (final value in fingerprints?.values ?? const <String>[]) {
      _fingerprint(value);
    }
    await _change(
      (saved) => _reconcileIdentities(
        saved,
        global,
        fingerprints ?? saved.deviceIdentityFingerprints,
      ),
    );
  }

  /// 导出不含记录 ID、重连意图、私钥或指纹绑定；settings 由 App 偏好所有者提供。
  DeviceMetadata exportMetadata({Map<String, Object?> settings = const {}}) =>
      DeviceMetadata.parse({
        'format': 'scrcpy-connect-metadata',
        'version': 1,
        'devices': current.devices
            .map(
              (record) => {
                'name': record.name,
                'address': record.address,
                'port': record.port,
                'transport': record.transport.name,
                'guid': record.guid,
                'serial': record.serial,
                'model': record.model,
                'androidVersion': record.androidVersion,
                'apiLevel': record.apiLevel,
              },
            )
            .toList(),
        'settings': settings,
      });

  /// 只读取同一记录账本；预览不分配 ID，也不保存任何导入意图。
  Future<DeviceRecordsImport?> previewMetadata(DeviceMetadata metadata) async {
    return _exclusive(() async {
      final saved = await _requiredRead();
      _current = saved;
      final receipt = saved.imports[metadata.fingerprint];
      if (receipt == null) _checkImportCapacity(saved, metadata.devices.length);
      return receipt == null
          ? null
          : DeviceRecordsImport(
              metadata.fingerprint,
              receipt,
              alreadyImported: true,
            );
    });
  }

  /// 设备与文件回执原子写入同一快照。任何重试先核对账本，不再分配 ID。
  Future<DeviceRecordsImport> importMetadata(
    DeviceMetadata metadata, {
    bool importGlobalPreferences = false,
  }) async {
    return _exclusive(() async {
      final saved = await _requiredRead();
      final previous = saved.imports[metadata.fingerprint];
      if (previous != null) {
        _current = saved;
        return DeviceRecordsImport(
          metadata.fingerprint,
          previous,
          alreadyImported: true,
        );
      }
      _checkImportCapacity(saved, 0);
      final ids = saved.devices.map((d) => d.id).toSet();
      final devices = [...saved.devices];
      final receiptIds = <String>{};
      for (final entry in metadata.devices) {
        // 与本机已有手机（或同一文件里前面的条目）序列号或 GUID 相同时合并，一台手机只留一条记录。
        final probe = DeviceRecord.fromJson({
          ...entry.toJson(),
          'id': '00000000-0000-4000-8000-000000000000',
        });
        final index = devices.indexWhere(
          (record) =>
              sameVerifiedDevice(record, probe) &&
              saved.deviceIdentityFingerprints[record.id] == null,
        );
        if (index >= 0) {
          final existing = devices[index];
          devices[index] = mergeDeviceRecords(
            existing,
            probe,
            keepIsOlder: true,
          );
          receiptIds.add(existing.id);
          continue;
        }
        _checkImportCapacity(saved, devices.length - saved.devices.length + 1);
        final id = _allocateId(ids);
        ids.add(id);
        devices.add(DeviceRecord.fromJson({...entry.toJson(), 'id': id}));
        receiptIds.add(id);
      }
      final receipt = DeviceImportReceipt(
        deviceIds: receiptIds,
        importedAt: DateTime.now().millisecondsSinceEpoch ~/ 1000,
        importGlobalPreferences: importGlobalPreferences,
      );
      final next = _snapshot(
        saved,
        devices: devices,
        imports: {...saved.imports, metadata.fingerprint: receipt},
      );
      await _write(next);
      _current = next;
      return DeviceRecordsImport(metadata.fingerprint, receipt);
    });
  }

  void _checkImportCapacity(DeviceRecordsSnapshot saved, int count) {
    if (saved.devices.length + count > _maximumDevices) {
      throw DeviceRecordsFailure(
        'records_too_large',
        l10n.sysDeviceRecordsCapacityExceeded,
      );
    }
    // 回执不能静默淘汰，否则再次选择旧文件会追加相同记录。
    if (saved.imports.length >= _maximumImports) {
      throw DeviceRecordsFailure(
        'import_history_full',
        l10n.sysDeviceImportHistoryFull,
      );
    }
  }

  String _allocateId(Set<String> existing) {
    final id = _idFactory();
    if (!validDeviceId(id) || existing.contains(id)) {
      throw DeviceRecordsFailure(
        'invalid_device_id',
        l10n.sysDeviceIdFactoryInvalid,
      );
    }
    return id;
  }

  Future<DeviceRecordsSnapshot> _change(
    DeviceRecordsSnapshot Function(DeviceRecordsSnapshot saved) change,
  ) => _exclusive(() async {
    final saved = await _requiredRead();
    final next = change(saved);
    _validateSnapshot(next);
    await _write(next);
    return _current = next;
  });
  Future<DeviceRecordsSnapshot> _requiredRead() async =>
      (await _read())?.snapshot ??
      (throw DeviceRecordsFailure(
        'records_missing',
        l10n.sysDeviceRecordsFileMissing,
      ));
  Future<({DeviceRecordsSnapshot snapshot, int version})?> _read() async {
    try {
      if (await file.length() > _maximumBytes) {
        throw DeviceRecordsFailure(
          'records_too_large',
          l10n.sysDeviceRecordsTooLarge,
        );
      }
      final bytes = await file.readAsBytes();
      if (bytes.length > _maximumBytes) {
        throw DeviceRecordsFailure(
          'records_too_large',
          l10n.sysDeviceRecordsTooLarge,
        );
      }
      final document = recordObject(await decodeStoredJson(bytes));
      final version = document['version'];
      if (version is int && version > 3) {
        throw DeviceRecordsFailure(
          'storage_version',
          l10n.sysDeviceRecordsVersionNewer,
        );
      }
      if (version is! int || version != 1 && version != 2 && version != 3) {
        throw DeviceRecordsFailure(
          'records_corrupt',
          l10n.sysDeviceRecordsVersionInvalid,
        );
      }
      final devices = document['devices'];
      if (devices is! List) {
        throw DeviceRecordsFailure(
          'records_corrupt',
          l10n.sysDeviceListCorrupt,
        );
      }
      final fingerprint = document['identityFingerprint'];
      if (fingerprint is! String) {
        throw DeviceRecordsFailure(
          'records_corrupt',
          l10n.sysDeviceIdentityMetadataCorrupt,
        );
      }
      if (fingerprint.isNotEmpty) _fingerprint(fingerprint);
      final fingerprints = recordObject(
        document['deviceIdentityFingerprints'] ?? <String, Object?>{},
      ).map((key, value) => MapEntry(key, _fingerprint(value)));
      if (version == 3 && document['imports'] is! Map) {
        throw DeviceRecordsFailure(
          'records_corrupt',
          l10n.sysDeviceImportLedgerMissing,
        );
      }
      final settings = document['settings'] == null
          ? <String, Object?>{}
          : recordObject(document['settings']);
      final snapshot = DeviceRecordsSnapshot(
        devices: devices.map(DeviceRecord.fromJson),
        identityFingerprint: fingerprint,
        deviceIdentityFingerprints: fingerprints,
        legacySettings: settings,
        imports: recordObject(document['imports'] ?? <String, Object?>{}).map(
          (key, value) => MapEntry(key, DeviceImportReceipt.fromJson(value)),
        ),
      );
      _validateSnapshot(snapshot);
      return (snapshot: snapshot, version: version);
    } on PathNotFoundException {
      return null;
    } on FormatException {
      throw DeviceRecordsFailure(
        'records_corrupt',
        l10n.sysDeviceRecordsCorrupt,
      );
    }
  }

  Future<void> _write(DeviceRecordsSnapshot snapshot) async {
    _validateSnapshot(snapshot);
    final bytes = utf8.encode(jsonEncode(snapshot.toJson()));
    if (bytes.length > _maximumBytes) {
      throw DeviceRecordsFailure(
        'records_too_large',
        l10n.sysDeviceRecordsTooLarge,
      );
    }
    final temporary = File.fromUri(
      directory.uri.resolve('.devices-$pid-${_random.nextInt(0x7fffffff)}.tmp'),
    );
    try {
      final output = await temporary.open(mode: FileMode.writeOnly);
      try {
        await output.writeFrom(bytes);
        await output.flush();
      } finally {
        await output.close();
      }
      try {
        await _commitFile(temporary, file);
      } on FileSystemException {
        // 替换完成但回执丢失时核对字节；不能把已提交文件误报成未提交并保留旧内存。
        if (!await _matches(file, bytes)) rethrow;
      }
    } finally {
      try {
        if (await temporary.exists()) await temporary.delete();
      } on FileSystemException {
        /* 清理失败不能改写提交结果。 */
      }
    }
  }

  Future<T> _exclusive<T>(Future<T> Function() action) {
    final key = directory.path;
    final previous = _queues[key] ?? Future<void>.value();
    final result = previous.then((_) async {
      final lock = await File.fromUri(directory.uri.resolve('.devices.lock'))
          .open(mode: FileMode.append);
      try {
        await lock.lock(FileLock.blockingExclusive);
        return await action();
      } finally {
        await lock.close();
      }
    });
    final tail = result.then<void>(
      (_) {},
      onError: (Object _, StackTrace _) {},
    );
    _queues[key] = tail;
    unawaited(
      tail.whenComplete(() {
        if (identical(_queues[key], tail)) _queues.remove(key);
      }),
    );
    return result;
  }
}

/// 用合并后的记录替换两者中较早的位置，删去 [from]，身份绑定与导入回执改指向保留的 ID。
DeviceRecordsSnapshot _withMerged(
  DeviceRecordsSnapshot saved, {
  required String from,
  required DeviceRecord merged,
}) {
  final first = saved.devices.indexWhere(
    (record) => record.id == from || record.id == merged.id,
  );
  final devices = <DeviceRecord>[
    for (final (index, record) in saved.devices.indexed)
      if (index == first)
        merged
      else if (record.id != from && record.id != merged.id)
        record,
  ];
  return _snapshot(
    saved,
    devices: devices,
    fingerprints: {...saved.deviceIdentityFingerprints}..remove(from),
    imports: {
      for (final entry in saved.imports.entries)
        entry.key: DeviceImportReceipt(
          deviceIds: {
            for (final id in entry.value.deviceIds) id == from ? merged.id : id,
          },
          importedAt: entry.value.importedAt,
          importGlobalPreferences: entry.value.importGlobalPreferences,
        ),
    },
  );
}

const _liveStatuses = {'connected', 'connecting', 'authorizing'};

(DeviceRecordsSnapshot, List<({String from, String into})>)
_mergeStoredDuplicates(DeviceRecordsSnapshot saved) {
  var snapshot = saved;
  final merged = <({String from, String into})>[];
  for (var i = 0; i < snapshot.devices.length; i++) {
    for (var j = i + 1; j < snapshot.devices.length; j++) {
      final keep = snapshot.devices[i], other = snapshot.devices[j];
      if (!sameVerifiedDevice(keep, other) ||
          _liveStatuses.contains(keep.status) ||
          _liveStatuses.contains(other.status) ||
          snapshot.deviceIdentityFingerprints[keep.id] !=
              snapshot.deviceIdentityFingerprints[other.id]) {
        continue;
      }
      snapshot = _withMerged(
        snapshot,
        from: other.id,
        merged: mergeDeviceRecords(keep, other, keepIsOlder: true),
      );
      merged.add((from: other.id, into: keep.id));
      j--;
    }
  }
  return (snapshot, merged);
}

DeviceRecord _requireDevice(DeviceRecordsSnapshot snapshot, String id) =>
    snapshot.find(id) ??
    (throw DeviceRecordsFailure('not_found', l10n.sysDeviceLocalRecordGone));
DeviceRecordsSnapshot _snapshot(
  DeviceRecordsSnapshot saved, {
  Iterable<DeviceRecord>? devices,
  String? identityFingerprint,
  Map<String, String>? fingerprints,
  Map<String, DeviceImportReceipt>? imports,
}) => DeviceRecordsSnapshot(
  devices: devices ?? saved.devices,
  identityFingerprint: identityFingerprint ?? saved.identityFingerprint,
  deviceIdentityFingerprints: fingerprints ?? saved.deviceIdentityFingerprints,
  legacySettings: saved.legacySettings,
  imports: imports ?? saved.imports,
);
DeviceRecordsSnapshot _reconcileIdentities(
  DeviceRecordsSnapshot saved,
  String global,
  Map<String, String> fingerprints,
) => _snapshot(
  saved,
  identityFingerprint: global,
  fingerprints: fingerprints,
  devices: saved.devices.map((device) {
    final old =
        saved.deviceIdentityFingerprints[device.id] ??
        saved.identityFingerprint;
    final next = fingerprints[device.id] ?? global;
    return old == next
        ? device
        : device.copyWith(
            status: 'unauthorized',
            autoReconnect: false,
            reason: 'identity_changed',
          );
  }),
);
void _validateSnapshot(DeviceRecordsSnapshot snapshot) {
  if (snapshot.imports.length > _maximumImports ||
      snapshot.imports.keys.any(
        (key) => !RegExp(r'^[a-f0-9]{64}$').hasMatch(key),
      )) {
    throw DeviceRecordsFailure(
      'records_corrupt',
      l10n.sysDeviceImportLedgerInvalid,
    );
  }
  for (final receipt in snapshot.imports.values) {
    DeviceImportReceipt.fromJson(receipt.toJson());
  }
  if (snapshot.identityFingerprint.isNotEmpty) {
    _fingerprint(snapshot.identityFingerprint);
  }
  for (final fingerprint in snapshot.deviceIdentityFingerprints.values) {
    _fingerprint(fingerprint);
  }
  if (snapshot.devices.length > _maximumDevices) {
    throw DeviceRecordsFailure(
      'records_too_large',
      l10n.sysDeviceRecordCountExceeded,
    );
  }
  final ids = snapshot.devices.map((d) => d.id).toSet();
  if (ids.length != snapshot.devices.length ||
      snapshot.deviceIdentityFingerprints.keys.any(
        (key) => !ids.contains(key),
      )) {
    throw DeviceRecordsFailure(
      'records_corrupt',
      l10n.sysDeviceRecordIdsInconsistent,
    );
  }
  for (final device in snapshot.devices) {
    DeviceRecord.fromJson(device.toJson());
  }
}

String _fingerprint(Object? value) {
  if (value is! String || !RegExp(r'^[0-9a-fA-F]{64}$').hasMatch(value)) {
    throw DeviceRecordsFailure(
      'invalid_identity_fingerprint',
      l10n.sysDeviceIdentityFingerprintInvalid,
    );
  }
  return value;
}

Future<bool> _matches(File file, List<int> expected) async {
  try {
    final actual = await file.readAsBytes();
    if (actual.length != expected.length) return false;
    for (var i = 0; i < actual.length; i++) {
      if (actual[i] != expected[i]) return false;
    }
    return true;
  } on FileSystemException {
    return false;
  }
}
