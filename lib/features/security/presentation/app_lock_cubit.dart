import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:spendwise/core/errors/failure.dart';
import 'package:spendwise/core/errors/result.dart';
import 'package:spendwise/core/services/phone_lock.dart';
import 'package:spendwise/core/services/screen_privacy.dart';
import 'package:spendwise/core/services/secure_store.dart';
import 'package:spendwise/core/utils/clock.dart';
import 'package:spendwise/features/security/domain/app_lock.dart';

enum LockStatus {
  off,

  /// On, and the right PIN was given.
  open,
  locked,

  /// Locked, and the phone cannot read the PIN any more.
  unreadable,
}

final class const AppLockState({
  required final LockStatus status,
  final bool useBiometrics = false,
}) extends Equatable {
  /// The lock covers the app.
  bool get coversApp =>
      status == LockStatus.locked || status == LockStatus.unreadable;

  bool get isOn => status != LockStatus.off;

  @override
  List<Object?> get props => [status, useBiometrics];
}

/// Whether the app is locked. The rules are in [AppLock].
class AppLockCubit(
  final AppLock _lock,
  final PhoneLock _phone,
  final ScreenPrivacy _privacy,
  final Clock _now,
  StoredLock first,
) extends Cubit<AppLockState> {
  this : super(_stateOf(first, LockStatus.locked)) {
    unawaited(_privacy.hide(isHidden: state.isOn));
  }

  static const _maxAbsence = Duration(minutes: 1);
  DateTime? _leftAt;

  static AppLockState _stateOf(StoredLock stored, LockStatus on) =>
      switch (stored) {
        LockOff() => const AppLockState(status: LockStatus.off),
        LockUnreadable() => const AppLockState(status: LockStatus.unreadable),
        LockOn(:final record) => AppLockState(
          status: on,
          useBiometrics: record.useBiometrics,
        ),
      };

  /// The way back passes the same states again. Only the first one counts.
  void leave() => _leftAt ??= _now();

  /// Locks after an absence of a minute, or if the clock says something
  /// impossible.
  void comeBack() {
    final leftAt = _leftAt;
    _leftAt = null;
    if (leftAt == null || state.status != LockStatus.open) return;
    final absence = _now().difference(leftAt);
    if (absence.isNegative || absence >= _maxAbsence) {
      emit(
        AppLockState(
          status: LockStatus.locked,
          useBiometrics: state.useBiometrics,
        ),
      );
    }
  }

  Future<DateTime?> blockedUntil() => _lock.blockedUntil();

  /// Checks a PIN. The right one also opens the app.
  Future<PinAnswer> enter(String pin) async {
    try {
      final answer = await _lock.check(pin);
      if (answer is PinRight) await _refresh();
      return answer;
    } on SecureStoreFailed {
      emit(const AppLockState(status: LockStatus.unreadable));
      return const PinWrong();
    }
  }

  Future<bool> hasBiometrics() => _phone.hasBiometrics();

  Future<bool> openWithBiometrics(String reason) async {
    if (!state.useBiometrics || !await _phone.confirmBiometrics(reason)) {
      return false;
    }
    await _refresh();
    return true;
  }

  /// Without the PIN, only somebody the phone knows may choose a new one.
  /// Null means that this phone has no way to ask.
  Future<bool?> confirmOwner(String reason) async {
    if (state.status == LockStatus.unreadable) {
      return await _phone.hasScreenLock()
          ? await _phone.confirmOwner(reason)
          : null;
    }
    return state.useBiometrics && await _phone.hasBiometrics()
        ? await _phone.confirmBiometrics(reason)
        : null;
  }

  /// Turns the lock on, or changes the PIN. The caller has made sure that the
  /// user may do it.
  Future<Result<void>> setPin(String pin) => _change(() => _lock.setPin(pin));

  Future<Result<void>> turnOff() => _change(_lock.turnOff);

  /// Asks for the finger or face once, so that nobody turns on what does not
  /// work.
  Future<Result<void>> setBiometrics({
    required bool isOn,
    required String reason,
  }) async {
    if (isOn && !await _phone.confirmBiometrics(reason)) return const Ok(null);
    return await _change(() => _lock.setBiometrics(isOn: isOn));
  }

  Future<Result<void>> _change(Future<void> Function() change) async {
    try {
      await change();
    } on SecureStoreFailed {
      return const Err(PinNotStored());
    }
    await _refresh();
    return const Ok(null);
  }

  /// Reads the stored lock again, for example after everything was erased.
  Future<void> refresh() async {
    final stored = await _lock.read();
    if (isClosed || stored is! LockOff) return;
    await _refresh();
  }

  Future<void> _refresh() async {
    final stored = await _lock.read();
    if (isClosed) return;
    emit(_stateOf(stored, LockStatus.open));
    await _privacy.hide(isHidden: state.isOn);
  }
}
