import 'dart:convert';

import 'package:leo_ai_assistant/core/errors/app_exception.dart';
import 'package:leo_ai_assistant/core/storage/local_storage.dart';

/// In-memory [LocalStorage] fake with optional failure injection for rollback tests.
final class FakeLocalStorage implements LocalStorage {
  final Map<String, Object?> _data = <String, Object?>{};
  bool throwOnWrite = false;

  void _checkWrite() {
    if (throwOnWrite) {
      throw const StorageException(message: 'Simulated storage write failure.');
    }
  }

  @override
  bool getBool(String key, {bool defaultValue = false}) {
    final value = _data[key];
    return value is bool ? value : defaultValue;
  }

  @override
  Future<void> setBool(String key, bool value) async {
    _checkWrite();
    _data[key] = value;
  }

  @override
  String? getString(String key) {
    final value = _data[key];
    return value is String ? value : null;
  }

  @override
  Future<void> setString(String key, String value) async {
    _checkWrite();
    _data[key] = value;
  }

  @override
  Map<String, Object?>? getJsonMap(String key) {
    final raw = getString(key);
    if (raw == null || raw.isEmpty) return null;
    final decoded = jsonDecode(raw);
    return decoded is Map ? decoded.cast<String, Object?>() : null;
  }

  @override
  Future<void> setJsonMap(String key, Map<String, Object?> value) {
    return setString(key, jsonEncode(value));
  }

  @override
  List<Map<String, Object?>> getJsonList(String key) {
    final raw = getString(key);
    if (raw == null || raw.isEmpty) return <Map<String, Object?>>[];
    final decoded = jsonDecode(raw);
    if (decoded is! List) return <Map<String, Object?>>[];
    return decoded
        .whereType<Map<dynamic, dynamic>>()
        .map((item) => item.cast<String, Object?>())
        .toList(growable: false);
  }

  @override
  Future<void> setJsonList(String key, List<Map<String, Object?>> value) {
    return setString(key, jsonEncode(value));
  }

  @override
  Future<void> remove(String key) async {
    _data.remove(key);
  }
}
