import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

/// Tiny key/value surface so the app never talks to a platform plugin directly.
/// Tests use [MemoryKeyValueStore]; the app uses [PreferencesKeyValueStore].
abstract class KeyValueStore {
  Future<String?> read(String key);

  Future<void> write(String key, String value);

  Future<void> delete(String key);

  Future<Map<String, String>> readAll(String prefix);
}

/// JSON helpers on top of [KeyValueStore].
extension JsonKeyValueStore on KeyValueStore {
  Future<void> writeJson(String key, Object? value) =>
      write(key, jsonEncode(value));
}

class MemoryKeyValueStore implements KeyValueStore {
  MemoryKeyValueStore([Map<String, String>? seed])
      : _data = <String, String>{...?seed};

  final Map<String, String> _data;

  @override
  Future<String?> read(String key) async => _data[key];

  @override
  Future<void> write(String key, String value) async => _data[key] = value;

  @override
  Future<void> delete(String key) async => _data.remove(key);

  @override
  Future<Map<String, String>> readAll(String prefix) async {
    return <String, String>{
      for (final entry in _data.entries)
        if (entry.key.startsWith(prefix)) entry.key: entry.value,
    };
  }

  Map<String, String> get snapshot => Map<String, String>.unmodifiable(_data);
}

class PreferencesKeyValueStore implements KeyValueStore {
  PreferencesKeyValueStore(this._prefs);

  final SharedPreferences _prefs;

  static Future<PreferencesKeyValueStore> open() async {
    final prefs = await SharedPreferences.getInstance();
    return PreferencesKeyValueStore(prefs);
  }

  @override
  Future<String?> read(String key) async => _prefs.getString(key);

  @override
  Future<void> write(String key, String value) async {
    await _prefs.setString(key, value);
  }

  @override
  Future<void> delete(String key) async {
    await _prefs.remove(key);
  }

  @override
  Future<Map<String, String>> readAll(String prefix) async {
    return <String, String>{
      for (final key in _prefs.getKeys())
        if (key.startsWith(prefix)) key: _prefs.getString(key) ?? '',
    };
  }
}
