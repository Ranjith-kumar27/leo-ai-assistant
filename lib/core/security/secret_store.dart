import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:leo_ai_assistant/core/errors/app_exception.dart';

/// Encrypted key-value store abstraction for sensitive credentials.
abstract interface class SecretStore {
  Future<String?> read(String key);
  Future<void> write({required String key, required String value});
  Future<void> delete(String key);
}

/// Platform-backed secure storage (iOS Keychain / Android Keystore).
final class SecureSecretStore implements SecretStore {
  SecureSecretStore({FlutterSecureStorage? storage})
    : _storage =
          storage ??
          const FlutterSecureStorage(
            aOptions: AndroidOptions(),
            iOptions: IOSOptions(
              accessibility: KeychainAccessibility.first_unlock_this_device,
            ),
          );

  final FlutterSecureStorage _storage;

  @override
  Future<String?> read(String key) async {
    try {
      return await _storage.read(key: key);
    } catch (error, stackTrace) {
      throw StorageException(
        message: 'Unable to read secure credential.',
        cause: error,
        stackTrace: stackTrace,
      );
    }
  }

  @override
  Future<void> write({required String key, required String value}) async {
    try {
      final trimmed = value.trim();
      if (trimmed.isEmpty) {
        await _storage.delete(key: key);
        return;
      }
      await _storage.write(key: key, value: trimmed);
    } catch (error, stackTrace) {
      throw StorageException(
        message: 'Unable to save secure credential.',
        cause: error,
        stackTrace: stackTrace,
      );
    }
  }

  @override
  Future<void> delete(String key) async {
    try {
      await _storage.delete(key: key);
    } catch (error, stackTrace) {
      throw StorageException(
        message: 'Unable to delete secure credential.',
        cause: error,
        stackTrace: stackTrace,
      );
    }
  }
}
