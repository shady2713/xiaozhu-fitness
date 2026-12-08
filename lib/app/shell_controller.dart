import 'dart:async';

import 'package:flutter/foundation.dart';

import '../fixtures/fitness_fixtures.dart';
import '../shared/storage/local_storage.dart';

class ShellController extends ChangeNotifier {
  ShellController({
    required FitnessShellFixture fixture,
    required KeyValueStorage storage,
    required bool usePersistedState,
  }) : _fixture = fixture,
       _storage = storage,
       _isReady = usePersistedState
           ? (storage.getBool(_readyKey(fixture.id)) ?? fixture.initialReady)
           : fixture.initialReady;

  static String _readyKey(String fixtureId) => 'shell.ready.$fixtureId';

  final KeyValueStorage _storage;
  final FitnessShellFixture _fixture;
  bool _isReady;

  FitnessShellFixture get fixture => _fixture;
  bool get isReady => _isReady;

  void toggleReadiness() {
    _isReady = !_isReady;
    notifyListeners();
    unawaited(_storage.setBool(_readyKey(_fixture.id), _isReady));
  }
}
