import 'dart:async';

import 'package:flutter/foundation.dart';

import '../features/coach/byok_client.dart';
import '../features/coach/coach_plan_engine.dart';
import '../features/plan/weekly_plan_state.dart';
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
       _weeklySchedule = _loadWeeklySchedule(
         fixture: fixture,
         storage: storage,
         usePersistedState: usePersistedState,
       ),
       _byokConfig = _loadByokConfig(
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
  static String _weeklyScheduleKey(String fixtureId) => 'plan.v1.$fixtureId';
  static String _byokKey(String fixtureId) => 'byok.v1.$fixtureId';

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

  static WeeklyScheduleState _loadWeeklySchedule({
    required FitnessShellFixture fixture,
    required KeyValueStorage storage,
    required bool usePersistedState,
  }) {
    final WeeklyScheduleState fallback = WeeklyScheduleState.fromFixture(
      fixture,
    );
    if (!usePersistedState) {
      return fallback;
    }
    final Map<String, dynamic>? saved = storage.getJson(
      _weeklyScheduleKey(fixture.id),
    );
    if (saved == null) {
      return fallback;
    }
    return WeeklyScheduleState.fromJson(saved, fallback: fallback);
  }

  static ByokConfig _loadByokConfig({
    required FitnessShellFixture fixture,
    required KeyValueStorage storage,
    required bool usePersistedState,
  }) {
    if (!usePersistedState) {
      return const ByokConfig.localFallback();
    }
    return ByokConfig.fromJson(storage.getJson(_byokKey(fixture.id)));
  }

  final KeyValueStorage _storage;
  final FitnessShellFixture _fixture;
  bool _isReady;
  bool _isDarkMode;
  bool _restSoundEnabled;
  bool _showOnboarding = false;
  AppTab _activeTab = AppTab.today;
  int _selectedDayIndex = kTodayDayIndex;
  UserProfile _profile;
  WeeklyScheduleState _weeklySchedule;
  ByokConfig _byokConfig;
  CoachExerciseContext? _coachExerciseContext;
  String? _pendingCoachPrompt;
  String? _lastScheduleFeedback;
  final List<WeightEntry> _weightHistory;

  FitnessShellFixture get fixture => _fixture;
  bool get isReady => _isReady;
  bool get isDarkMode => _isDarkMode;
  bool get restSoundEnabled => _restSoundEnabled;
  bool get showOnboarding => _showOnboarding;
  AppTab get activeTab => _activeTab;
  int get selectedDayIndex => _selectedDayIndex;
  UserProfile get profile => _profile;
  WeeklyScheduleState get weeklySchedule => _weeklySchedule;
  ByokConfig get byokConfig => _byokConfig;
  CoachExerciseContext? get coachExerciseContext => _coachExerciseContext;
  String? get lastScheduleFeedback => _lastScheduleFeedback;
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
    _pendingCoachPrompt = null;
    _activeTab = AppTab.coach;
    notifyListeners();
  }

  void openCoachWithPrompt(String prompt) {
    final String trimmed = prompt.trim();
    if (trimmed.isEmpty) {
      return;
    }
    _coachExerciseContext = null;
    _pendingCoachPrompt = trimmed;
    _activeTab = AppTab.coach;
    notifyListeners();
  }

  String? consumePendingCoachPrompt() {
    final String? prompt = _pendingCoachPrompt;
    _pendingCoachPrompt = null;
    return prompt;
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

  WeeklyScheduleActionResult postponeTodaySession() =>
      _commitScheduleAction(_weeklySchedule.postponeToday());

  WeeklyScheduleActionResult moveDayToToday(int sourceDayIndex) =>
      _commitScheduleAction(_weeklySchedule.moveDayToToday(sourceDayIndex));

  WeeklyScheduleActionResult _commitScheduleAction(
    WeeklyScheduleActionResult result,
  ) {
    if (result.changed) {
      _weeklySchedule = result.schedule;
      if (result.nextSelectedDayIndex != null) {
        _selectedDayIndex = result.nextSelectedDayIndex!;
      }
      _persistWeeklySchedule();
    }
    _lastScheduleFeedback = result.message;
    notifyListeners();
    return result;
  }

  void applyWeeklyPlanDraft(PlanDraft draft) {
    final Map<int, WorkoutSessionPlan> upcoming =
        CoachPlanEngine.toUpcomingSessions(
          draft: draft,
          profile: _profile,
          recentFeeling: _weeklySchedule.recentFeeling,
        );
    if (upcoming.isEmpty) {
      return;
    }
    _weeklySchedule = _weeklySchedule.replaceUpcomingSessions(
      upcomingByDay: upcoming,
      source: draft.sourceLabel,
    );
    _selectedDayIndex = kTodayDayIndex;
    _lastScheduleFeedback = '已应用到本周排期，今日训练同步更新';
    _persistWeeklySchedule();
    notifyListeners();
  }

  void saveByokConfig(ByokConfig config) {
    _byokConfig = config;
    _persistByokConfig();
    notifyListeners();
  }

  void disableByok() {
    _byokConfig = _byokConfig.copyWith(enabled: false);
    _persistByokConfig();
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

  void _persistWeeklySchedule() {
    unawaited(
      _storage.setJson(
        _weeklyScheduleKey(_fixture.id),
        _weeklySchedule.toJson(),
      ),
    );
  }

  void _persistByokConfig() {
    unawaited(_storage.setJson(_byokKey(_fixture.id), _byokConfig.toJson()));
  }
}
