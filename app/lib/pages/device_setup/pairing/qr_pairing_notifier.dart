import 'package:fscrcpy/core/settings/app_text.dart';

import 'dart:async';

import 'package:fscrcpy/styles/locale.dart';
import 'package:fscrcpy/core/errors/failure_message.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:fscrcpy/core/devices/device_capabilities_provider.dart';
import 'package:fscrcpy/core/devices/device_list_notifier.dart';
import 'package:fscrcpy/core/devices/device_management.dart';
import 'package:fscrcpy/core/devices/device_setup.dart';
import 'package:fscrcpy/core/errors/request_failure.dart';

import 'models/qr_pairing_state.dart';

part 'qr_pairing_notifier.g.dart';

@riverpod
class QrPairingNotifier extends _$QrPairingNotifier {
  late _QrPairingOwner _owner;

  @override
  QrPairingState build({String? deviceId, required Object scope}) {
    final owner = _owner = _QrPairingOwner(
      ref.watch(deviceSetupProvider),
      ref.watch(deviceManagementProvider),
    );
    ref.onDispose(owner.dispose);
    return const QrPairingState();
  }

  bool _current(_QrPairingOwner owner) =>
      ref.mounted &&
      !owner.disposed &&
      identical(_owner, owner) &&
      identical(ref.read(deviceSetupProvider), owner.setup) &&
      identical(ref.read(deviceManagementProvider), owner.management);

  bool _accepts(_QrPairingOwner owner, _QrAttempt attempt) =>
      _current(owner) && identical(owner.attempt, attempt) && attempt.accepting;

  Future<bool> leaveMode() async {
    final owner = _owner;
    final session = owner.attempt?.session;
    if (!await cancel() || !_current(owner)) return false;
    owner.paused = session;
    return true;
  }

  Future<void> resume() async {
    if (state.phase != .idle && state.phase != .cancelled) return;
    final previous = _owner.paused;
    if (previous != null && !previous.expiresAt.isAfter(DateTime.now())) {
      _owner.paused = null;
      state = QrPairingState(
        phase: .expired,
        message: AppText('setupQrExpired', (l10n) => l10n.setupQrExpired),
      );
      return;
    }
    await generate(resume: previous);
  }

  Future<void> generate({QrPairingSession? resume}) async {
    final owner = _owner;
    if (!_current(owner) || state.busy) return;
    if (owner.attempt != null && !await cancel()) return;
    if (!_current(owner) || owner.attempt != null) return;
    final attempt = owner.attempt = _QrAttempt(
      'qr-${DateTime.now().microsecondsSinceEpoch}-${identityHashCode(owner)}-${owner.next++}',
    );
    owner.paused = null;
    state = const QrPairingState(phase: .generating);
    try {
      final session = await owner.setup.beginQrPairing(
        resume: resume,
        deviceId: deviceId,
        attemptId: attempt.id,
      );
      // 无论页面是否还在，都观察完成句柄，避免迟到的失败成为未处理异常。
      unawaited(_receive(owner, attempt, session));
      if (!_accepts(owner, attempt)) return;
      attempt.session = session;
      state = QrPairingState(
        phase: .waiting,
        payload: session.payload,
        expiresAt: session.expiresAt,
      );
      final remaining = session.expiresAt.difference(DateTime.now());
      attempt.expiry = Timer(
        remaining.isNegative ? Duration.zero : remaining,
        () {
          if (_accepts(owner, attempt)) {
            unawaited(_cancel(owner, attempt, expired: true));
          }
        },
      );
    } catch (error) {
      if (!_accepts(owner, attempt)) return;
      _fail(owner, attempt, error);
    }
  }

  Future<void> _receive(
    _QrPairingOwner owner,
    _QrAttempt attempt,
    QrPairingSession session,
  ) async {
    PairingReceipt? receipt;
    Object? failure;
    try {
      receipt = await session.result;
    } catch (error) {
      failure = error;
      if (error case DeviceSetupFailure(receipt: PairingReceipt known)
          when known.recorded) {
        receipt = known;
      }
    }
    if (!_accepts(owner, attempt)) return;
    attempt.expiry?.cancel();
    final cleanupRequired =
        failure is DeviceSetupFailure &&
        failure.code == 'setup_cleanup_unconfirmed';
    if (receipt case final paired? when paired.recorded) {
      if (deviceId != null && paired.deviceId != deviceId) {
        if (cleanupRequired) {
          attempt.accepting = false;
        } else {
          owner.attempt = null;
        }
        state = QrPairingState(
          phase: cleanupRequired ? .cleanupRequired : .failed,
          message: AppText(
            'setupPairedOtherPhone',
            (l10n) => l10n.setupPairedOtherPhone,
          ),
        );
        return;
      }
      if (cleanupRequired) {
        attempt.accepting = false;
      } else {
        owner.attempt = null;
      }
      state = QrPairingState(
        phase: cleanupRequired ? .cleanupRequired : .completed,
        receipt: paired,
        message: switch ((
          failure,
          paired.connected,
          paired.connectionFailure,
        )) {
          (Object(), _, _) => AppText(
            'setupPairedCheckConnection',
            (l10n) => l10n.setupPairedCheckConnection,
          ),
          (_, true, _) => AppText(
            'setupPairedAndConnected',
            (l10n) => l10n.setupPairedAndConnected,
          ),
          (_, _, final issue?) => failureText(
            issue,
            fallback: AppText(
              'setupPairedConnectFailed',
              (l10n) => l10n.setupPairedConnectFailed,
            ),
          ),
          _ => AppText(
            'setupPairedNotConnected',
            (l10n) => l10n.setupPairedNotConnected,
          ),
        },
      );
      unawaited(ref.read(deviceListProvider.notifier).refresh());
    } else {
      _fail(owner, attempt, failure);
    }
  }

  void _fail(_QrPairingOwner owner, _QrAttempt attempt, Object? error) {
    attempt.expiry?.cancel();
    final cleanupRequired =
        error is DeviceSetupFailure &&
        error.code == 'setup_cleanup_unconfirmed';
    final expired = error is RequestFailure && error.code == 'expired';
    if (cleanupRequired) {
      attempt.accepting = false;
    } else {
      owner.attempt = null;
    }
    state = QrPairingState(
      phase: cleanupRequired
          ? .cleanupRequired
          : expired
          ? .expired
          : .failed,
      message: expired
          ? AppText('setupQrExpired', (l10n) => l10n.setupQrExpired)
          : failureText(
              error,
              fallback: AppText(
                'setupQrPairingFailed',
                (l10n) => l10n.setupQrPairingFailed,
              ),
            ),
    );
  }

  Future<bool> cancel() {
    final owner = _owner;
    if (!_current(owner)) return Future.value(false);
    final attempt = owner.attempt;
    if (attempt == null) return Future.value(true);
    return _cancel(owner, attempt, expired: false);
  }

  Future<bool> _cancel(
    _QrPairingOwner owner,
    _QrAttempt attempt, {
    required bool expired,
  }) {
    if (attempt.cancellation case final pending?) return pending;
    attempt.accepting = false;
    attempt.expiry?.cancel();
    state = state.copyWith(
      phase: .cancelling,
      message: expired
          ? AppText('setupQrExpired', (l10n) => l10n.setupQrExpired)
          : state.message,
    );
    return attempt.cancellation = _drain(owner, attempt, expired: expired);
  }

  Future<bool> _drain(
    _QrPairingOwner owner,
    _QrAttempt attempt, {
    required bool expired,
  }) async {
    try {
      await owner.management.cancelConnectionAttempt(attempt.id);
      if (!_current(owner) || !identical(owner.attempt, attempt)) return false;
      owner.attempt = null;
      state = state.copyWith(
        phase: expired ? .expired : .cancelled,
        payload: null,
        expiresAt: null,
        message: expired
            ? AppText('setupQrExpired', (l10n) => l10n.setupQrExpired)
            : state.receipt?.recorded == true
            ? AppText(
                'setupQrCancelledKeptPairing',
                (l10n) => l10n.setupQrCancelledKeptPairing,
              )
            : AppText('setupQrCancelled', (l10n) => l10n.setupQrCancelled),
      );
      return true;
    } catch (error) {
      if (_current(owner) && identical(owner.attempt, attempt)) {
        state = state.copyWith(
          phase: .cleanupRequired,
          message: failureText(
            error,
            fallback: AppText(
              'setupPreviousPairingPending',
              (l10n) => l10n.setupPreviousPairingPending,
            ),
          ),
        );
      }
      return false;
    } finally {
      attempt.cancellation = null;
    }
  }
}

final class _QrPairingOwner {
  _QrPairingOwner(this.setup, this.management);
  final DeviceSetup setup;
  final DeviceManagement management;
  _QrAttempt? attempt;
  QrPairingSession? paused;
  int next = 0;
  bool disposed = false;

  void dispose() {
    disposed = true;
    final pending = attempt;
    if (pending == null) return;
    pending.accepting = false;
    pending.expiry?.cancel();
    if (pending.cancellation == null) {
      management.cancelConnectionAttempt(pending.id).ignore();
    }
  }
}

final class _QrAttempt {
  _QrAttempt(this.id);
  final String id;
  QrPairingSession? session;
  bool accepting = true;
  Timer? expiry;
  Future<bool>? cancellation;
}
