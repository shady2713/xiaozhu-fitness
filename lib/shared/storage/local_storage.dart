import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

abstract interface class KeyValueStorage {
  bool? getBool(String key);
  Future<bool> setBool(String key, bool value);

  String? getString(String key);
  Future<bool> setString(String key, String value);

  Future<bool> remove(String key);

  Map<String, dynamic>? getJson(String key);
  Future<bool> setJson(String key, Map<String, dynamic> value);
}

class SharedPreferencesStorage implements KeyValueStorage {
  SharedPreferencesStorage(this._preferences);

  final SharedPreferences _preferences;

  @override
  bool? getBool(String key) => _preferences.getBool(key);

  @override
  Future<bool> setBool(String key, bool value) async {
    try {
      return await _preferences.setBool(key, value);
    } on Object {
      return false;
    }
  }

  @override
  String? getString(String key) => _preferences.getString(key);

  @override
  Future<bool> setString(String key, String value) async {
    try {
      return await _preferences.setString(key, value);
    } on Object {
      return false;
    }
  }

  @override
  Future<bool> remove(String key) async {
    try {
      return await _preferences.remove(key);
    } on Object {
      return false;
    }
  }

  @override
  Map<String, dynamic>? getJson(String key) =>
      _decodeJsonMap(_preferences.getString(key));

  @override
  Future<bool> setJson(String key, Map<String, dynamic> value) async {
    try {
      return await _preferences.setString(key, jsonEncode(value));
    } on Object {
      return false;
    }
  }
}

class MemoryKeyValueStorage implements KeyValueStorage {
  MemoryKeyValueStorage({this.failWrites = false, this.shouldFailWrite});

  final Map<String, bool> _bools = <String, bool>{};
  final Map<String, String> _strings = <String, String>{};
  bool failWrites;
  bool Function(String key)? shouldFailWrite;

  bool _isWriteBlocked(String key) =>
      failWrites || (shouldFailWrite?.call(key) ?? false);

  @override
  bool? getBool(String key) => _bools[key];

  @override
  Future<bool> setBool(String key, bool value) async {
    if (_isWriteBlocked(key)) {
      return false;
    }
    _bools[key] = value;
    return true;
  }

  @override
  String? getString(String key) => _strings[key];

  @override
  Future<bool> setString(String key, String value) async {
    if (_isWriteBlocked(key)) {
      return false;
    }
    _strings[key] = value;
    return true;
  }

  @override
  Future<bool> remove(String key) async {
    if (_isWriteBlocked(key)) {
      return false;
    }
    _bools.remove(key);
    _strings.remove(key);
    return true;
  }

  @override
  Map<String, dynamic>? getJson(String key) => _decodeJsonMap(_strings[key]);

  @override
  Future<bool> setJson(String key, Map<String, dynamic> value) async {
    if (_isWriteBlocked(key)) {
      return false;
    }
    try {
      _strings[key] = jsonEncode(value);
      return true;
    } on Object {
      return false;
    }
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
