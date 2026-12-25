import 'dart:developer';

import 'package:flutter/services.dart';
import 'package:local_auth/local_auth.dart';
import 'package:spendwise/core/services/phone_lock.dart';

/// The only file that knows the plugin for fingerprint and face.
final class PluginPhoneLock implements PhoneLock {
  final _plugin = LocalAuthentication();

  @override
  Future<bool> hasBiometrics() =>
      _run(() async => (await _plugin.getAvailableBiometrics()).isNotEmpty);

  @override
  Future<bool> hasScreenLock() => _run(_plugin.isDeviceSupported);

  @override
  Future<bool> confirmBiometrics(String reason) => _run(
    () => _plugin.authenticate(localizedReason: reason, biometricOnly: true),
  );

  @override
  Future<bool> confirmOwner(String reason) =>
      _run(() => _plugin.authenticate(localizedReason: reason));

  /// Whatever goes wrong, the answer is no. The PIN always works too.
  Future<bool> _run(Future<bool> Function() work) async {
    try {
      return await work();
    } on LocalAuthException catch (error) {
      log('Biometrics: ${error.code.name}');
      return false;
    } on PlatformException catch (error) {
      log('Biometrics: ${error.code}');
      return false;
    } on MissingPluginException {
      return false;
    }
  }
}
