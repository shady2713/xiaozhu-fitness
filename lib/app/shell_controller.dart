import 'dart:async';

import 'package:flutter/foundation.dart';

import '../fixtures/fitness_fixtures.dart';
import '../shared/models/fitness_models.dart';
import '../shared/storage/local_storage.dart';

enum AppTab { today, progress, coach, exercises, profile }

@immutable
class CoachExerciseContext {
  const CoachExerciseContext({
    required this.exerciseId,
    required this.exerciseName,
    required this.muscleGroupLabel,
    required this.equipmentSummary,
    required this.draftPrompt,
  });

  final String exerciseId;
  final String exerciseName;
  final String muscleGroupLabel;
  final String equipmentSummary;
  final String draftPrompt;
}

class ShellController extends ChangeNotifier {
  ShellController({
    required FitnessShellFixture fixture,
    required KeyValueStorage storage,
    required bool usePersistedState,
  }) : _fixture = fixture,
       _storage = storage,
       _isReady = usePersistedState
           ? (storage.getBool(_readyKey(fixture.id)) ?? fixture.initialReady)
           : fixture.initialReady,
       _isDarkMode = usePersistedState
           ? (storage.getBool(_darkModeKey(fixture.id)) ??
                 fixture.initialDarkMode)
           : fixture.initialDarkMode,
       _restSoundEnabled = usePersistedState
           ? (storage.getBool(_restSoundKey(fixture.id)) ??
                 fixture.initialRestSoundEnabled)
           : fixture.initialRestSoundEnabled,
       _profile = _loadProfile(
         fixture: fixture,
         storage: storage,
         usePersistedState: usePersistedState,
       ),
       _weightHistory = List<WeightEntry>.from(fixture.sampleWeights) {
    _showOnboarding = usePersistedState
        ? (!_profile.onboardingCompleted)
        : fixture.initialShowOnboarding;
  }

  static String _readyKey(String fixtureId) => 'shell.ready.$fixtureId';
  static String _darkModeKey(String fixtureId) => 'app.darkMode.$fixtureId';
  static String _restSoundKey(String fixtureId) => 'app.restSound.$fixtureId';
  static String _profileKey(String fixtureId) => 'profile.v1.$fixtureId';

  static UserProfile _loadProfile({
    required FitnessShellFixture fixture,
    required KeyValueStorage storage,
    required bool usePersistedState,
  }) {
    if (!usePersistedState) {
      return fixture.initialProfile;
    }
    final Map<String, dynamic>? saved = storage.getJson(
      _profileKey(fixture.id),
    );
    if (saved == null) {
      return fixture.initialProfile;
    }
    return UserProfile.fromJson(saved, fallback: fixture.initialProfile);
  }

  final KeyValueStorage _storage;
  final FitnessShellFixture _fixture;
  bool _isReady;
  bool _isDarkMode;
  bool _restSoundEnabled;
  bool _showOnboarding = false;
  AppTab _activeTab = AppTab.today;
  int _selectedDayIndex = 2;
  UserProfile _profile;
  CoachExerciseContext? _coachExerciseContext;
  final List<WeightEntry> _weightHistory;

  FitnessShellFixture get fixture => _fixture;
  bool get isReady => _isReady;
  bool get isDarkMode => _isDarkMode;
  bool get restSoundEnabled => _restSoundEnabled;
  bool get showOnboarding => _showOnboarding;
  AppTab get activeTab => _activeTab;
  int get selectedDayIndex => _selectedDayIndex;
  UserProfile get profile => _profile;
  CoachExerciseContext? get coachExerciseContext => _coachExerciseContext;
  List<WeightEntry> get weightHistory =>
      List<WeightEntry>.unmodifiable(_weightHistory);

  int get supportedExerciseCount => kSampleExercises
      .where(
        (ExerciseItem item) =>
            item.isSupportedByEquipment(_profile.equipmentIds),
      )
      .length;

  void toggleReadiness() {
    _isReady = !_isReady;
    notifyListeners();
    unawaited(_storage.setBool(_readyKey(_fixture.id), _isReady));
  }

  void selectTab(AppTab tab) {
    if (_activeTab == tab) {
      return;
    }
    _activeTab = tab;
    notifyListeners();
  }

  void openCoachWithExercise(CoachExerciseContext context) {
    _coachExerciseContext = context;
    _activeTab = AppTab.coach;
    notifyListeners();
  }

  void clearCoachExerciseContext() {
    if (_coachExerciseContext == null) {
      return;
    }
    _coachExerciseContext = null;
    notifyListeners();
  }

  void selectWeekDay(int dayIndex) {
    if (dayIndex < 0 || dayIndex > 6 || _selectedDayIndex == dayIndex) {
      return;
    }
    _selectedDayIndex = dayIndex;
    notifyListeners();
  }

  void toggleDarkMode([bool? enabled]) {
    final bool next = enabled ?? !_isDarkMode;
    if (_isDarkMode == next) {
      return;
    }
    _isDarkMode = next;
    notifyListeners();
    unawaited(_storage.setBool(_darkModeKey(_fixture.id), _isDarkMode));
  }

  void toggleRestSound([bool? enabled]) {
    final bool next = enabled ?? !_restSoundEnabled;
    if (_restSoundEnabled == next) {
      return;
    }
    _restSoundEnabled = next;
    notifyListeners();
    unawaited(_storage.setBool(_restSoundKey(_fixture.id), _restSoundEnabled));
  }

  void startOnboarding() {
    _showOnboarding = true;
    notifyListeners();
  }

  void skipOnboarding() {
    _showOnboarding = false;
    _profile = _profile.copyWith(onboardingCompleted: true);
    _persistProfile();
    notifyListeners();
  }

  void completeOnboarding(UserProfile updatedProfile) {
    _recordWeightIfChanged(updatedProfile.weightKg);
    _profile = updatedProfile.copyWith(onboardingCompleted: true);
    _showOnboarding = false;
    _activeTab = AppTab.today;
    _persistProfile();
    notifyListeners();
  }

  void updateProfileCard({
    required String nickname,
    required String signature,
  }) {
    final String trimmedName = nickname.trim();
    if (trimmedName.isEmpty) {
      return;
    }
    _profile = _profile.copyWith(
      nickname: trimmedName.length > 12
          ? trimmedName.substring(0, 12)
          : trimmedName,
      signature: signature.trim().length > 30
          ? signature.trim().substring(0, 30)
          : signature.trim(),
    );
    _persistProfile();
    notifyListeners();
  }

  void selectPresetAvatar(String presetId) {
    _profile = _profile.copyWith(avatar: AvatarConfig.preset(presetId));
    _persistProfile();
    notifyListeners();
  }

  void setCustomAvatarBase64(String base64Data) {
    if (base64Data.isEmpty) {
      return;
    }
    _profile = _profile.copyWith(
      avatar: AvatarConfig.custom(
        base64Data,
        presetId: _profile.avatar.presetId,
      ),
    );
    _persistProfile();
    notifyListeners();
  }

  void updateGender(BodyGender gender) {
    if (_profile.gender == gender) {
      return;
    }
    _profile = _profile.copyWith(gender: gender);
    _persistProfile();
    notifyListeners();
  }

  void updateBodyMetrics({
    required BodyGender gender,
    required double heightCm,
    required double weightKg,
    required int age,
  }) {
    _recordWeightIfChanged(weightKg);
    _profile = _profile.copyWith(
      gender: gender,
      heightCm: heightCm,
      weightKg: weightKg,
      age: age,
    );
    _persistProfile();
    notifyListeners();
  }

  void updateGoalAndIntensity({
    required FitnessGoal goal,
    required TrainingIntensity intensity,
  }) {
    _profile = _profile.copyWith(goal: goal, intensity: intensity);
    _persistProfile();
    notifyListeners();
  }

  void toggleLimitation(BodyLimitation limitation) {
    final List<BodyLimitation> next = List<BodyLimitation>.from(
      _profile.limitations,
    );
    if (next.contains(limitation)) {
      next.remove(limitation);
    } else {
      next.add(limitation);
    }
    _profile = _profile.copyWith(limitations: next);
    _persistProfile();
    notifyListeners();
  }

  void updateLimitationNote(String note) {
    final String trimmed = note.trim();
    _profile = _profile.copyWith(
      limitationNote: trimmed.length > 120
          ? trimmed.substring(0, 120)
          : trimmed,
    );
    _persistProfile();
    notifyListeners();
  }

  void applyScene(TrainingScene scene) {
    _profile = _profile.copyWith(
      scene: scene,
      equipmentIds: List<String>.from(scene.defaultEquipmentIds),
    );
    _persistProfile();
    notifyListeners();
  }

  void toggleEquipment(String equipmentId) {
    final List<String> next = List<String>.from(_profile.equipmentIds);
    if (next.contains(equipmentId)) {
      next.remove(equipmentId);
    } else {
      next.add(equipmentId);
    }
    _profile = _profile.copyWith(
      equipmentIds: next,
      scene: TrainingScene.inferFromEquipment(next),
    );
    _persistProfile();
    notifyListeners();
  }

  void _recordWeightIfChanged(double weightKg) {
    if ((weightKg - _profile.weightKg).abs() < 0.05) {
      return;
    }
    _weightHistory.add(WeightEntry(dateIso: '2026-12-09', weightKg: weightKg));
    if (_weightHistory.length > 12) {
      _weightHistory.removeAt(0);
    }
  }

  void _persistProfile() {
    unawaited(_storage.setJson(_profileKey(_fixture.id), _profile.toJson()));
  }
}
