/// One text in the protected storage of the phone. Other apps cannot read it.
abstract interface class SecureStore {
  /// Null when nothing is stored. Throws [SecureStoreFailed] when the phone
  /// cannot read its storage any more. The two mean very different things.
  Future<String?> read();

  Future<void> write(String text);

  Future<void> delete();
}

final class const SecureStoreFailed() implements Exception;
