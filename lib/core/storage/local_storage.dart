import 'dart:convert';

import 'package:leo_ai_assistant/core/errors/app_exception.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Abstraction over local key-value persistence.
abstract interface class LocalStorage {
  bool getBool(String key, {bool defaultValue = false});
  Future<void> setBool(String key, bool value);

  String? getString(String key);
  Future<void> setString(String key, String value);

  Map<String, Object?>? getJsonMap(String key);
  Future<void> setJsonMap(String key, Map<String, Object?> value);

  List<Map<String, Object?>> getJsonList(String key);
  Future<void> setJsonList(String key, List<Map<String, Object?>> value);

  Future<void> remove(String key);
}

/// [SharedPreferences]-backed [LocalStorage] with defensive JSON decoding.
final class SharedPrefsLocalStorage implements LocalStorage {
  SharedPrefsLocalStorage(this._prefs);

  final SharedPreferences _prefs;

  @override
  bool getBool(String key, {bool defaultValue = false}) {
    return _prefs.getBool(key) ?? defaultValue;
  }

  @override
  Future<void> setBool(String key, bool value) async {
    final ok = await _prefs.setBool(key, value);
    if (!ok) {
      throw StorageException(message: 'Failed to persist preference "$key".');
    }
  }

  @override
  String? getString(String key) => _prefs.getString(key);

  @override
  Future<void> setString(String key, String value) async {
    final ok = await _prefs.setString(key, value);
    if (!ok) {
      throw StorageException(message: 'Failed to persist value for "$key".');
    }
  }

  @override
  Map<String, Object?>? getJsonMap(String key) {
    final raw = _prefs.getString(key);
    if (raw == null || raw.isEmpty) return null;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map) {
        return decoded.cast<String, Object?>();
      }
      return null;
    } catch (_) {
      return null;
    }
  }

  @override
  Future<void> setJsonMap(String key, Map<String, Object?> value) {
    return setString(key, jsonEncode(value));
  }

  @override
  List<Map<String, Object?>> getJsonList(String key) {
    final raw = _prefs.getString(key);
    if (raw == null || raw.isEmpty) return <Map<String, Object?>>[];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) return <Map<String, Object?>>[];
      return decoded
          .whereType<Map<dynamic, dynamic>>()
          .map((item) => item.cast<String, Object?>())
          .toList(growable: false);
    } catch (_) {
      return <Map<String, Object?>>[];
    }
  }

  @override
  Future<void> setJsonList(String key, List<Map<String, Object?>> value) {
    return setString(key, jsonEncode(value));
  }

  @override
  Future<void> remove(String key) async {
    await _prefs.remove(key);
  }
}
