import 'dart:developer';

import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:spendwise/core/services/secure_store.dart';

/// The only file that knows the plugin for secure storage.
final class const PhoneSecureStore() implements SecureStore {
  static const _key = 'app_lock';
  static const _storage = FlutterSecureStorage(
    // By default the plugin deletes everything it cannot read. That would open
    // the lock.
    aOptions: AndroidOptions(resetOnError: false),
    // Never copied to another device.
    iOptions: IOSOptions(
      accessibility: KeychainAccessibility.unlocked_this_device,
    ),
  );

  @override
  Future<String?> read() => _run(() => _storage.read(key: _key));

  @override
  Future<void> write(String text) =>
      _run(() => _storage.write(key: _key, value: text));

  @override
  Future<void> delete() => _run(() => _storage.delete(key: _key));

  Future<T> _run<T>(Future<T> Function() work) async {
    try {
      return await work();
    } on PlatformException catch (error, stack) {
      log('Secure storage failed: ${error.code}', stackTrace: stack);
      throw const SecureStoreFailed();
    } on MissingPluginException {
      throw const SecureStoreFailed();
    }
  }
}
