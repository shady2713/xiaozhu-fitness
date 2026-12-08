import 'package:shared_preferences/shared_preferences.dart';

abstract interface class KeyValueStorage {
  bool? getBool(String key);
  Future<void> setBool(String key, bool value);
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
}

class MemoryKeyValueStorage implements KeyValueStorage {
  final Map<String, bool> _bools = <String, bool>{};

  @override
  bool? getBool(String key) => _bools[key];

  @override
  Future<void> setBool(String key, bool value) async {
    _bools[key] = value;
  }
}
