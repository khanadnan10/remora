import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Abstraction over Android Keystore-backed secure storage for pairing secrets.
abstract interface class SecureCredentialStore {
  Future<void> saveSecret({required String deviceId, required String secret});
  Future<String?> readSecret(String deviceId);
  Future<void> deleteSecret(String deviceId);
}

final class FlutterSecureCredentialStore implements SecureCredentialStore {
  FlutterSecureCredentialStore([FlutterSecureStorage? storage])
      : _storage = storage ??
            const FlutterSecureStorage(
              aOptions: AndroidOptions(encryptedSharedPreferences: true),
            );

  static const _keyPrefix = 'remora_pairing_secret_';
  final FlutterSecureStorage _storage;

  @override
  Future<void> saveSecret({
    required String deviceId,
    required String secret,
  }) {
    return _storage.write(key: '$_keyPrefix$deviceId', value: secret);
  }

  @override
  Future<String?> readSecret(String deviceId) {
    return _storage.read(key: '$_keyPrefix$deviceId');
  }

  @override
  Future<void> deleteSecret(String deviceId) {
    return _storage.delete(key: '$_keyPrefix$deviceId');
  }
}
