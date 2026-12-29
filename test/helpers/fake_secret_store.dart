import 'package:leo_ai_assistant/core/security/secret_store.dart';

/// In-memory [SecretStore] fake for unit and widget tests.
final class FakeSecretStore implements SecretStore {
  final Map<String, String> _secrets = <String, String>{};

  @override
  Future<String?> read(String key) async => _secrets[key];

  @override
  Future<void> write({required String key, required String value}) async {
    final trimmed = value.trim();
    if (trimmed.isEmpty) {
      _secrets.remove(key);
      return;
    }
    _secrets[key] = trimmed;
  }

  @override
  Future<void> delete(String key) async {
    _secrets.remove(key);
  }
}
