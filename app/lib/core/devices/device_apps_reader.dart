import 'dart:convert';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:adb/adb.dart';
import 'package:scrcpy_connect/core/companion/companion_exception.dart';
import 'package:scrcpy_connect/core/companion/companion_service.dart';
import 'package:scrcpy_connect/core/devices/device_apps.dart';
import 'package:scrcpy_connect/core/devices/device_connection.dart';
import 'package:scrcpy_connect/core/devices/models/device_record.dart';
import 'package:scrcpy_connect/core/devices/scrcpy_server_queries.dart';
import 'package:scrcpy_connect/utils/request_slots.dart';
import 'package:scrcpy_connect/core/errors/request_failure.dart'
    show RequestFailure;
import 'package:scrcpy_connect/core/settings/app_locale.dart';

/// 安装清单读取 scrcpy；后台任务和图标读取伴生协议，不互相回退。
final class DeviceAppsReader implements DeviceApps {
  DeviceAppsReader({
    required this._requireConnection,
    required this._currentConnection,
    required this._connectionId,
    required this._serverQueries,
    required this._companion,
    required this._isDisposed,
    this.onFailure,
  });
  final DeviceConnection Function(String) _requireConnection;
  final DeviceConnection? Function(String) _currentConnection;
  final String? Function(String) _connectionId;
  final ScrcpyServerQueries Function() _serverQueries;
  final CompanionService Function() _companion;
  final bool Function() _isDisposed;
  final void Function(
    String label,
    String deviceId,
    Object error,
    int elapsedMs,
  )?
  onFailure;

  static final _package = RegExp(r'^[A-Za-z0-9_]+(?:\.[A-Za-z0-9_]+)*$');
  static bool _validPackage(String package) =>
      package.isNotEmpty && package.length <= 255 && _package.hasMatch(package);

  Future<T> _read<T>(
    String label,
    String deviceId,
    AdbCancellation? cancellation,
    Future<T> Function(
      DeviceConnection connection,
      AdbCancellation cancellation,
    )
    read, {
    void Function()? validate,
  }) async {
    final clock = Stopwatch()..start();
    try {
      if (_isDisposed()) {
        throw RequestFailure('disposed', l10n.sysDeviceConnectionUiClosed);
      }
      if (deviceId.isEmpty || deviceId.contains('\u0000')) {
        throw RequestFailure('invalid_device_id', l10n.sysDeviceIdInvalid);
      }
      final token = cancellation ?? AdbCancellation();
      token.check();
      validate?.call();
      final connection = _requireConnection(deviceId);
      final value = await read(connection, token);
      token.check();
      if (_isDisposed() ||
          !identical(_currentConnection(deviceId), connection)) {
        throw RequestFailure('cancelled', l10n.sysDeviceAppsReadStale);
      }
      return value;
    } catch (error, stack) {
      final failure = switch (error) {
        CompanionException(:final code, :final message) => RequestFailure(
          code,
          message,
        ),
        AdbException(:final code, :final message) => RequestFailure(
          code,
          message,
        ),
        _ => error,
      };
      onFailure?.call(label, deviceId, failure, clock.elapsedMilliseconds);
      Error.throwWithStackTrace(failure, stack);
    }
  }

  @override
  Future<List<DeviceApp>> readInstalledApps(
    String deviceId, {
    AdbCancellation? cancellation,
  }) => _read(
    'apps.installed',
    deviceId,
    cancellation,
    (connection, token) async => List.unmodifiable(
      await _serverQueries().installedApps(connection, token),
    ),
    validate: () {
      if (!validDeviceId(deviceId)) {
        throw RequestFailure('invalid_device_id', l10n.sysDeviceIdInvalid);
      }
    },
  );

  @override
  Future<RunningDeviceApps> readRunningApps(
    String deviceId, {
    bool allowStart = true,
    AdbCancellation? cancellation,
  }) =>
      _read('apps.running', deviceId, cancellation, (connection, token) async {
        final connectionId = _connectionId(deviceId);
        final response = await _companion().request(
          deviceId,
          'apps.list',
          {'filter': 'running'},
          allowStart: allowStart,
          expectedConnection: connection,
          cancellation: token,
        );
        if (response
            case {
              'deviceId': final String owner,
              'source': 'runningTasks',
              'live': true,
              'userId': final int user,
              'apps': final List<Object?> apps,
            }
            when owner == deviceId && user >= 0) {
          final entries = [for (final raw in apps) _runningApp(raw, user)];
          return RunningDeviceApps(
            deviceId: deviceId,
            connectionId: connectionId,
            userId: user,
            apps: entries,
          );
        }
        throw RequestFailure(
          'apps_running_unavailable',
          l10n.sysDeviceRunningAppsUnavailable,
        );
      });

  @override
  Future<DeviceAppIcon> readAppIcon(
    String deviceId,
    String packageName, {
    int? userId,
    bool allowStart = true,
    AdbCancellation? cancellation,
  }) async {
    final slots = _iconSlots.putIfAbsent(
      deviceId,
      () => RequestSlots(_iconConcurrency),
    );
    try {
      return await slots.run(
        () => _readAppIcon(
          deviceId,
          packageName,
          userId: userId,
          allowStart: allowStart,
          cancellation: cancellation,
        ),
        cancellation: cancellation,
      );
    } finally {
      if (slots.idle) _iconSlots.remove(deviceId);
    }
  }

  /// 宫格一次挂出几十个图标；排队后每台设备最多 [_iconConcurrency] 个在途，
  /// 不占满伴生协议共用的在途请求上限（超出时其余读取都会被拒为 busy）。
  final _iconSlots = <String, RequestSlots>{};

  Future<DeviceAppIcon> _readAppIcon(
    String deviceId,
    String packageName, {
    int? userId,
    required bool allowStart,
    AdbCancellation? cancellation,
  }) => _read(
    'apps.icon',
    deviceId,
    cancellation,
    (connection, token) async {
      final response = await _companion().request(
        deviceId,
        'apps.icon',
        {'packageName': packageName},
        allowStart: allowStart,
        expectedConnection: connection,
        cancellation: token,
      );
      if (response
          case {
            'deviceId': final String owner,
            'packageName': final String package,
            'mimeType': 'image/png',
            'userId': final int user,
            'dataBase64': final String data,
            'width': final int width,
            'height': final int height,
          }
          when owner == deviceId &&
              package == packageName &&
              user >= 0 &&
              (userId == null || user == userId) &&
              data.isNotEmpty &&
              data.length <= 2 * 1024 * 1024 &&
              width > 0 &&
              width <= 512 &&
              height > 0 &&
              height <= 512) {
        final Uint8List bytes;
        try {
          // 512 点图标的 Base64 可达数百 KB，大的放到后台 isolate 解码。
          bytes = data.length < 64 * 1024
              ? base64Decode(data)
              : await _base64DecodeInBackground(data);
        } on FormatException {
          throw RequestFailure('invalid_response', l10n.sysDeviceIconInvalid);
        }
        return DeviceAppIcon(
          deviceId: deviceId,
          packageName: packageName,
          userId: user,
          bytes: bytes,
          width: width,
          height: height,
        );
      }
      throw RequestFailure('invalid_response', l10n.sysDeviceIconMismatch);
    },
    validate: () {
      if (!_validPackage(packageName) || (userId != null && userId < 0)) {
        throw RequestFailure(
          'invalid_argument',
          l10n.sysDeviceAppTargetRequired,
        );
      }
    },
  );

  static DeviceApp _runningApp(Object? raw, int userId) => switch (raw) {
    {
      'packageName': final String package,
      'name': final String name,
      'system': final bool system,
      'userId': final int user,
      'taskId': final int task,
    }
        when _validPackage(package) && user == userId && task >= 0 =>
      DeviceApp(
        packageName: package,
        name: name,
        system: system,
        userId: user,
        taskId: task,
      ),
    _ => throw RequestFailure(
      'apps_running_unavailable',
      l10n.sysDeviceAppTaskUserMissing,
    ),
  };
}

const _iconConcurrency = 4;

// 顶层函数：闭包只捕获 data，不会把读取器状态带进 isolate 消息。
Future<Uint8List> _base64DecodeInBackground(String data) =>
    Isolate.run(() => base64Decode(data));
