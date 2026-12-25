import 'package:equatable/equatable.dart';
import 'package:spendwise/core/utils/clock.dart';

/// Everything the lock remembers. Never the PIN itself.
final class const LockRecord({
  /// The result of a slow calculation with the PIN.
  required final String hash,
  final bool useBiometrics = false,

  /// Wrong attempts in a row.
  final int wrong = 0,
  final DateTime? lastTry,
}) extends Equatable {
  @override
  List<Object?> get props => [hash, useBiometrics, wrong, lastTry];
}

/// What is stored about the lock.
sealed class const StoredLock();

final class const LockOff() extends StoredLock;

final class const LockOn(final LockRecord record) extends StoredLock;

/// There is a lock, but the phone cannot read it any more.
final class const LockUnreadable() extends StoredLock;

abstract interface class LockStore {
  Future<StoredLock> read();
  Future<void> write(LockRecord record);
  Future<void> clear();
}

/// Turns a PIN into something that is slow to guess.
abstract interface class PinHasher {
  Future<String> hash(String pin);
  Future<bool> matches(String pin, String hash);
}

sealed class const PinAnswer();

final class const PinRight() extends PinAnswer;

/// [until] is set when the next attempt has to wait.
final class const PinWrong({final DateTime? until}) extends PinAnswer;

const pinLength = 6;

/// How long the next attempt has to wait after this many wrong ones.
Duration waitAfter(int wrong) => switch (wrong) {
  < 5 => Duration.zero,
  5 => const Duration(seconds: 30),
  6 => const Duration(minutes: 1),
  7 => const Duration(minutes: 5),
  8 => const Duration(minutes: 15),
  _ => const Duration(hours: 1),
};

/// The rules of the app lock.
final class AppLock(
  final LockStore _store,
  final PinHasher _hasher,
  final Clock _now,
) {
  Future<StoredLock> read() => _store.read();

  /// When the next attempt is allowed. Null means now.
  Future<DateTime?> blockedUntil() async => switch (await read()) {
    LockOn(:final record) => await _blockedUntil(record),
    _ => null,
  };

  Future<DateTime?> _blockedUntil(LockRecord record) async {
    final wait = waitAfter(record.wrong);
    final last = record.lastTry;
    if (last == null || wait == Duration.zero) return null;
    final now = _now();
    if (now.isBefore(last)) {
      // The clock was moved back. The wait starts again.
      await _store.write(_with(record, wrong: record.wrong, lastTry: now));
      return now.add(wait);
    }
    final until = last.add(wait);
    return until.isAfter(now) ? until : null;
  }

  /// Checks one attempt.
  Future<PinAnswer> check(String pin) async {
    final stored = await read();
    if (stored is! LockOn) return const PinWrong();
    final record = stored.record;
    if (await _blockedUntil(record) case final until?) {
      return PinWrong(until: until);
    }
    final now = _now();
    final counted = _with(record, wrong: record.wrong + 1, lastTry: now);
    // Before the check. Otherwise, closing the app at the right moment would
    // give a free attempt.
    await _store.write(counted);
    if (await _hasher.matches(pin, record.hash)) {
      await _store.write(_with(record));
      return const PinRight();
    }
    final wait = waitAfter(counted.wrong);
    return PinWrong(until: wait == Duration.zero ? null : now.add(wait));
  }

  /// Turns the lock on, or gives it another PIN.
  Future<void> setPin(String pin) async {
    final before = await read();
    // What cannot be read may also refuse to be replaced.
    if (before is LockUnreadable) await _store.clear();
    await _store.write(
      LockRecord(
        hash: await _hasher.hash(pin),
        useBiometrics: before is LockOn && before.record.useBiometrics,
      ),
    );
  }

  Future<void> setBiometrics({required bool isOn}) async {
    if (await read() case LockOn(:final record)) {
      await _store.write(LockRecord(hash: record.hash, useBiometrics: isOn));
    }
  }

  Future<void> turnOff() => _store.clear();

  static LockRecord _with(
    LockRecord record, {
    int wrong = 0,
    DateTime? lastTry,
  }) => LockRecord(
    hash: record.hash,
    useBiometrics: record.useBiometrics,
    wrong: wrong,
    lastTry: lastTry,
  );
}
