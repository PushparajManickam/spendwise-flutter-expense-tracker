/// What the phone itself can check: a finger, a face, or its own screen lock.
abstract interface class PhoneLock {
  /// A finger or a face is set up on this phone.
  Future<bool> hasBiometrics();

  /// The phone has a screen lock of its own.
  Future<bool> hasScreenLock();

  /// False when the user gave up, or when it did not work.
  Future<bool> confirmBiometrics(String reason);

  /// Also takes the code of the phone.
  Future<bool> confirmOwner(String reason);
}
