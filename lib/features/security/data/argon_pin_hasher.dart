import 'dart:isolate';
import 'dart:math';

import 'package:hashlib/hashlib.dart';
import 'package:spendwise/features/security/domain/app_lock.dart';

/// Argon2id with the smallest settings that OWASP recommends: 19 MiB of
/// memory and two rounds. The text it gives back names them, so they can grow
/// later without locking anybody out.
///
/// It works beside the screen, because it is slow on purpose.
final class const ArgonPinHasher() implements PinHasher {
  static const _security = Argon2Security('pin', m: 19456, p: 1, t: 2);

  @override
  Future<String> hash(String pin) {
    final random = Random.secure();
    final salt = [for (var i = 0; i < 16; i++) random.nextInt(256)];
    return Isolate.run(
      () => argon2id(
        pin.codeUnits,
        salt,
        hashLength: 32,
        security: _security,
      ).encoded(),
    );
  }

  @override
  Future<bool> matches(String pin, String hash) =>
      Isolate.run(() => argon2Verify(hash, pin.codeUnits));
}
