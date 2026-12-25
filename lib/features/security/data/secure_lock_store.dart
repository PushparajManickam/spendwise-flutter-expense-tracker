import 'dart:convert';
import 'dart:io';

import 'package:spendwise/core/services/secure_store.dart';
import 'package:spendwise/features/security/domain/app_lock.dart';

/// Keeps the lock in the secure storage of the phone, and beside it an empty
/// file that says "there is a lock".
///
/// The file answers two questions that the storage alone cannot. If the
/// storage is unreadable, was there a lock at all? And after the app was
/// installed again on iOS, which keeps the storage, is this an old PIN?
final class const SecureLockStore(final SecureStore _store, final File _marker)
    implements LockStore {
  @override
  Future<StoredLock> read() async {
    if (!_marker.existsSync()) return const LockOff();
    try {
      return switch (await _store.read()) {
        final text? => LockOn(_decode(text)),
        null => const LockUnreadable(),
      };
    } on SecureStoreFailed {
      return const LockUnreadable();
    } on FormatException {
      return const LockUnreadable();
    }
  }

  @override
  Future<void> write(LockRecord record) async {
    await _store.write(
      jsonEncode({
        'hash': record.hash,
        'biometrics': record.useBiometrics,
        'wrong': record.wrong,
        'lastTry': record.lastTry?.millisecondsSinceEpoch,
      }),
    );
    // Second. If the app stops in between, the lock is not on yet.
    if (!_marker.existsSync()) await _marker.create();
  }

  @override
  Future<void> clear() async {
    if (_marker.existsSync()) await _marker.delete();
    try {
      await _store.delete();
    } on SecureStoreFailed {
      // Without the file, nobody asks for it any more.
    }
  }

  static LockRecord _decode(String text) => switch (jsonDecode(text)) {
    {
      'hash': final String hash,
      'biometrics': final bool useBiometrics,
      'wrong': final int wrong,
      'lastTry': final int? lastTry,
    } =>
      LockRecord(
        hash: hash,
        useBiometrics: useBiometrics,
        wrong: wrong,
        lastTry: lastTry == null
            ? null
            : DateTime.fromMillisecondsSinceEpoch(lastTry),
      ),
    _ => throw const FormatException('Unknown lock'),
  };
}
