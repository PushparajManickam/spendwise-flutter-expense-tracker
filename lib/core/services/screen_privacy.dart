import 'package:flutter/services.dart';

/// Hides the content of the app in the list of recent apps.
abstract interface class ScreenPrivacy {
  Future<void> hide({required bool isHidden});
}

/// A few lines in `MainActivity.kt`. On iOS, `AppLockGate` covers the app
/// instead.
final class const PhoneScreenPrivacy() implements ScreenPrivacy {
  static const _channel = MethodChannel('spendwise/privacy');

  @override
  Future<void> hide({required bool isHidden}) async {
    try {
      await _channel.invokeMethod<void>('hide', isHidden);
    } on MissingPluginException {
      // Not on Android.
    }
  }
}
