import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:spendwise/features/security/data/argon_pin_hasher.dart';
import 'package:spendwise/features/security/data/secure_lock_store.dart';
import 'package:spendwise/features/security/domain/app_lock.dart';

import '../../support/phone.dart';

/// Fast, and it shows whether it was asked.
class _PlainHasher implements PinHasher {
  int checks = 0;
  @override
  Future<String> hash(String pin) async => 'hash of $pin';
  @override
  Future<bool> matches(String pin, String hash) async {
    checks++;
    return hash == 'hash of $pin';
  }
}

void main() {
  late FakeSecureStore secure;
  late File marker;
  late DateTime time;
  late _PlainHasher hasher;
  late AppLock lock;

  setUp(() {
    secure = FakeSecureStore();
    marker = File('${temporaryFolder().path}/lock');
    time = DateTime(2026, 7, 28, 9, 30);
    hasher = _PlainHasher();
    lock = AppLock(SecureLockStore(secure, marker), hasher, () => time);
  });

  /// The wait after a wrong attempt, in seconds.
  Future<int> wrong() async => switch (await lock.check('000000')) {
    PinWrong(:final until?) => until.difference(time).inSeconds,
    PinWrong() => 0,
    PinRight() => fail('that was right'),
  };

  test('I1: the right PIN opens, and the PIN itself is not stored', () async {
    expect(await lock.read(), isA<LockOff>());
    await lock.setPin('482913');
    expect(await lock.check('482913'), isA<PinRight>());
    expect(await lock.check('482914'), isA<PinWrong>());
    final real = AppLock(
      SecureLockStore(secure, marker),
      const ArgonPinHasher(),
      () => time,
    );
    await real.setPin('482913');
    expect(secure.text, isNot(contains('482913')));
    expect(secure.text, contains(r'$argon2id$v=19$m=19456,t=2,p=1$'));
    expect(await real.check('482913'), isA<PinRight>());
    expect(await real.check('482931'), isA<PinWrong>());
  });

  test('I1: two equal PINs are stored differently', () async {
    const real = ArgonPinHasher();
    expect(await real.hash('111111'), isNot(await real.hash('111111')));
  });

  test('I1: the wait grows, and the right PIN ends it', () async {
    await lock.setPin('482913');
    final waits = <int>[];
    for (var i = 0; i < 10; i++) {
      final wait = await wrong();
      waits.add(wait);
      time = time.add(Duration(seconds: wait));
    }
    expect(waits, [0, 0, 0, 0, 30, 60, 300, 900, 3600, 3600]);
    expect(await lock.check('482913'), isA<PinRight>());
    expect(await wrong(), 0);
  });

  test('I1: during a wait, not even the right PIN is checked', () async {
    await lock.setPin('482913');
    for (var i = 0; i < 5; i++) {
      await wrong();
    }
    final checks = hasher.checks;
    time = time.add(const Duration(seconds: 29));
    expect(await lock.check('482913'), isA<PinWrong>());
    expect(hasher.checks, checks);
    // Closing the app does not help.
    final again = AppLock(SecureLockStore(secure, marker), hasher, () => time);
    expect(await again.blockedUntil(), isNotNull);
    time = time.add(const Duration(seconds: 1));
    expect(await again.check('482913'), isA<PinRight>());
  });

  test('I1: an attempt counts before it is checked', () async {
    await lock.setPin('482913');
    final before = secure.text;
    final seen = <String?>[];
    final spy = AppLock(
      SecureLockStore(secure, marker),
      _SpyHasher(() => seen.add(secure.text)),
      () => time,
    );
    await spy.check('000000');
    expect(seen.single, isNot(before));
    expect(seen.single, contains('"wrong":1'));
  });

  test('I1: a clock that is moved back starts the wait again', () async {
    await lock.setPin('482913');
    for (var i = 0; i < 6; i++) {
      time = time.add(Duration(seconds: await wrong()));
    }
    // Two minutes before the last attempt.
    time = time.subtract(const Duration(minutes: 3));
    expect(await lock.blockedUntil(), time.add(const Duration(minutes: 1)));
    time = time.add(const Duration(minutes: 1));
    expect(await lock.check('482913'), isA<PinRight>());
  });

  group('the phone', () {
    test('cannot read its storage: locked, never open', () async {
      await lock.setPin('482913');
      secure.isBroken = true;
      expect(await lock.read(), isA<LockUnreadable>());
      secure
        ..isBroken = false
        ..text = null;
      expect(await lock.read(), isA<LockUnreadable>());
      secure.text = 'nonsense';
      expect(await lock.read(), isA<LockUnreadable>());
    });

    test('gets a new PIN after its storage broke', () async {
      await lock.setPin('482913');
      secure.isBroken = true;
      await lock.setPin('777123');
      expect(await lock.check('777123'), isA<PinRight>());
    });

    test('never had a PIN: broken storage locks nobody out', () async {
      secure.isBroken = true;
      expect(await lock.read(), isA<LockOff>());
    });

    test('kept an old PIN after the app was installed again', () async {
      await lock.setPin('482913');
      marker.deleteSync();
      expect(await lock.read(), isA<LockOff>());
    });
  });

  test('I3: a new PIN keeps biometrics, turning off removes all', () async {
    await lock.setPin('482913');
    await lock.setBiometrics(isOn: true);
    await lock.setPin('111222');
    expect(
      await lock.read(),
      isA<LockOn>().having((l) => l.record.useBiometrics, 'on', isTrue),
    );
    await lock.turnOff();
    expect(await lock.read(), isA<LockOff>());
    expect(secure.text, isNull);
  });
}

class const _SpyHasher(final void Function() _onCheck) implements PinHasher {
  @override
  Future<String> hash(String pin) async => pin;
  @override
  Future<bool> matches(String pin, String hash) async {
    _onCheck();
    return false;
  }
}
