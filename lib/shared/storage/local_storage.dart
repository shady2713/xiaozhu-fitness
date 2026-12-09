import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

abstract interface class KeyValueStorage {
  bool? getBool(String key);
  Future<void> setBool(String key, bool value);

  String? getString(String key);
  Future<void> setString(String key, String value);

  Future<void> remove(String key);

  Map<String, dynamic>? getJson(String key);
  Future<void> setJson(String key, Map<String, dynamic> value);
}

class SharedPreferencesStorage implements KeyValueStorage {
  SharedPreferencesStorage(this._preferences);

  final SharedPreferences _preferences;

  @override
  bool? getBool(String key) => _preferences.getBool(key);

  @override
  Future<void> setBool(String key, bool value) async {
    await _preferences.setBool(key, value);
  }

  @override
  String? getString(String key) => _preferences.getString(key);

  @override
  Future<void> setString(String key, String value) async {
    await _preferences.setString(key, value);
  }

  @override
  Future<void> remove(String key) async {
    await _preferences.remove(key);
  }

  @override
  Map<String, dynamic>? getJson(String key) =>
      _decodeJsonMap(_preferences.getString(key));

  @override
  Future<void> setJson(String key, Map<String, dynamic> value) async {
    await _preferences.setString(key, jsonEncode(value));
  }
}

class MemoryKeyValueStorage implements KeyValueStorage {
  final Map<String, bool> _bools = <String, bool>{};
  final Map<String, String> _strings = <String, String>{};

  @override
  bool? getBool(String key) => _bools[key];

  @override
  Future<void> setBool(String key, bool value) async {
    _bools[key] = value;
  }

  @override
  String? getString(String key) => _strings[key];

  @override
  Future<void> setString(String key, String value) async {
    _strings[key] = value;
  }

  @override
  Future<void> remove(String key) async {
    _bools.remove(key);
    _strings.remove(key);
  }

  @override
  Map<String, dynamic>? getJson(String key) => _decodeJsonMap(_strings[key]);

  @override
  Future<void> setJson(String key, Map<String, dynamic> value) async {
    _strings[key] = jsonEncode(value);
  }
}

Map<String, dynamic>? _decodeJsonMap(String? raw) {
  if (raw == null || raw.isEmpty) {
    return null;
  }
  try {
    final Object? decoded = jsonDecode(raw);
    if (decoded is Map<String, dynamic>) {
      return decoded;
    }
    return null;
  } on FormatException {
    return null;
  }
}
