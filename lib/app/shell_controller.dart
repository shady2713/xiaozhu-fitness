import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';

import '../features/coach/byok_client.dart';
import '../features/coach/coach_plan_engine.dart';
import '../features/plan/plan_templates.dart';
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

@immutable
class ExerciseLastRecord {
  const ExerciseLastRecord({required this.weightKg, required this.reps});

  final double weightKg;
  final int reps;

  Map<String, dynamic> toJson() => <String, dynamic>{
    'weightKg': weightKg,
    'reps': reps,
  };

  factory ExerciseLastRecord.fromJson(Map<String, dynamic> json) {
    return ExerciseLastRecord(
      weightKg: json['weightKg'] is num
          ? (json['weightKg'] as num).toDouble()
          : 0,
      reps: json['reps'] is num ? (json['reps'] as num).round() : 10,
    );
  }
}

class _PersistedProgress {
  const _PersistedProgress({
    required this.streakDays,
    required this.monthMinutes,
    required this.relaxCount,
    required this.weightLogged,
    required this.logs,
    required this.nextLogSeq,
    required this.exerciseHistory,
    required this.trainedByDay,
  });

  final int streakDays;
  final int monthMinutes;
  final int relaxCount;
  final bool weightLogged;
  final List<WorkoutLog> logs;
  final int nextLogSeq;
  final Map<String, ExerciseLastRecord> exerciseHistory;
  final Map<int, List<String>> trainedByDay;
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
       _weightHistory = _loadWeightHistory(
         fixture: fixture,
         storage: storage,
         usePersistedState: usePersistedState,
       ) {
    final _PersistedProgress progress = _loadProgress(
      fixture: fixture,
      storage: storage,
      usePersistedState: usePersistedState,
    );
    _streakDays = progress.streakDays;
    _monthMinutes = progress.monthMinutes;
    _relaxCount = progress.relaxCount;
    _weightLogged = progress.weightLogged;
    _workoutLogs = List<WorkoutLog>.from(progress.logs);
    _nextWorkoutLogSeq = progress.nextLogSeq;
    _exerciseHistory = Map<String, ExerciseLastRecord>.from(
      progress.exerciseHistory,
    );
    _trainedByDay = Map<int, List<String>>.from(progress.trainedByDay);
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
  static String _weightHistoryKey(String fixtureId) => 'weights.v1.$fixtureId';
  static String _progressKey(String fixtureId) => 'progress.v1.$fixtureId';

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

  static List<WeightEntry> _loadWeightHistory({
    required FitnessShellFixture fixture,
    required KeyValueStorage storage,
    required bool usePersistedState,
  }) {
    if (!usePersistedState) {
      return List<WeightEntry>.from(fixture.sampleWeights);
    }
    final Map<String, dynamic>? saved = storage.getJson(
      _weightHistoryKey(fixture.id),
    );
    final Object? rawItems = saved?['entries'];
    if (rawItems is! List<dynamic> || rawItems.isEmpty) {
      return List<WeightEntry>.from(fixture.sampleWeights);
    }
    final List<WeightEntry> parsed = rawItems
        .whereType<Map<String, dynamic>>()
        .map(WeightEntry.fromJson)
        .toList();
    return parsed.isEmpty
        ? List<WeightEntry>.from(fixture.sampleWeights)
        : parsed;
  }

  static int _inferNextLogSeq(List<WorkoutLog> logs, Object? savedSeq) {
    int maxSeq = logs.length;
    final RegExp pattern = RegExp(r'^log-\d{4}-\d{2}-\d{2}-(\d+)$');
    for (final WorkoutLog log in logs) {
      final RegExpMatch? match = pattern.firstMatch(log.id);
      if (match != null) {
        final int? parsed = int.tryParse(match.group(1)!);
        if (parsed != null && parsed > maxSeq) {
          maxSeq = parsed;
        }
      }
    }
    final int persisted = savedSeq is num ? savedSeq.round() : 0;
    return math.max(persisted, maxSeq + 1);
  }

  static _PersistedProgress _loadProgress({
    required FitnessShellFixture fixture,
    required KeyValueStorage storage,
    required bool usePersistedState,
  }) {
    final List<WorkoutLog> defaultLogs = List<WorkoutLog>.from(
      fixture.sampleLogs.reversed,
    );
    if (!usePersistedState) {
      return _PersistedProgress(
        streakDays: fixture.streakDays,
        monthMinutes: fixture.monthMinutes,
        relaxCount: 0,
        weightLogged: false,
        logs: defaultLogs,
        nextLogSeq: _inferNextLogSeq(defaultLogs, null),
        exerciseHistory: const <String, ExerciseLastRecord>{},
        trainedByDay: const <int, List<String>>{},
      );
    }
    final Map<String, dynamic>? saved = storage.getJson(
      _progressKey(fixture.id),
    );
    if (saved == null) {
      return _PersistedProgress(
        streakDays: fixture.streakDays,
        monthMinutes: fixture.monthMinutes,
        relaxCount: 0,
        weightLogged: false,
        logs: defaultLogs,
        nextLogSeq: _inferNextLogSeq(defaultLogs, null),
        exerciseHistory: const <String, ExerciseLastRecord>{},
        trainedByDay: const <int, List<String>>{},
      );
    }

    final List<WorkoutLog> parsedLogs = <WorkoutLog>[];
    if (saved['logs'] is List<dynamic>) {
      for (final dynamic item in saved['logs'] as List<dynamic>) {
        if (item is Map<String, dynamic>) {
          final List<String> exIds = item['exerciseIds'] is List<dynamic>
              ? (item['exerciseIds'] as List<dynamic>)
                    .map((dynamic e) => e.toString())
                    .where((String e) => e.isNotEmpty)
                    .toList()
              : const <String>[];
          parsedLogs.add(
            WorkoutLog(
              id: item['id'] is String ? item['id'] as String : 'log',
              dateIso: item['dateIso'] is String
                  ? item['dateIso'] as String
                  : '2026-12-09',
              sessionTitle: item['sessionTitle'] is String
                  ? item['sessionTitle'] as String
                  : '轻盈训练',
              durationMinutes: item['durationMinutes'] is num
                  ? (item['durationMinutes'] as num).round()
                  : 15,
              completedSets: item['completedSets'] is num
                  ? (item['completedSets'] as num).round()
                  : 1,
              exerciseIds: List<String>.unmodifiable(exIds),
              feeling: item['feeling'] is String
                  ? item['feeling'] as String
                  : null,
            ),
          );
        }
      }
    }

    final Map<String, ExerciseLastRecord> history =
        <String, ExerciseLastRecord>{};
    if (saved['exerciseHistory'] is Map<String, dynamic>) {
      (saved['exerciseHistory'] as Map<String, dynamic>).forEach((
        String key,
        dynamic value,
      ) {
        if (value is Map<String, dynamic>) {
          history[key] = ExerciseLastRecord.fromJson(value);
        }
      });
    }

    final Map<int, List<String>> trainedByDay = <int, List<String>>{};
    if (saved['trainedByDay'] is Map<String, dynamic>) {
      (saved['trainedByDay'] as Map<String, dynamic>).forEach((
        String key,
        dynamic value,
      ) {
        final int? day = int.tryParse(key);
        if (day != null && value is List<dynamic>) {
          trainedByDay[day] = value
              .map((dynamic e) => e.toString())
              .where((String e) => e.isNotEmpty)
              .toList(growable: false);
        }
      });
    }

    final List<WorkoutLog> resolvedLogs = parsedLogs.isEmpty
        ? defaultLogs
        : parsedLogs;
    return _PersistedProgress(
      streakDays: saved['streakDays'] is num
          ? (saved['streakDays'] as num).round()
          : fixture.streakDays,
      monthMinutes: saved['monthMinutes'] is num
          ? (saved['monthMinutes'] as num).round()
          : fixture.monthMinutes,
      relaxCount: saved['relaxCount'] is num
          ? (saved['relaxCount'] as num).round()
          : 0,
      weightLogged: saved['weightLogged'] is bool
          ? saved['weightLogged'] as bool
          : false,
      logs: resolvedLogs,
      nextLogSeq: _inferNextLogSeq(resolvedLogs, saved['nextLogSeq']),
      exerciseHistory: history,
      trainedByDay: trainedByDay,
    );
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
  late int _streakDays;
  late int _monthMinutes;
  late int _relaxCount;
  late bool _weightLogged;
  late List<WorkoutLog> _workoutLogs;
  late int _nextWorkoutLogSeq;
  late Map<String, ExerciseLastRecord> _exerciseHistory;
  late Map<int, List<String>> _trainedByDay;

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
  int get streakDays => _streakDays;
  int get monthMinutes => _monthMinutes;
  int get relaxCount => _relaxCount;
  bool get weightLogged => _weightLogged;
  List<WorkoutLog> get workoutLogs =>
      List<WorkoutLog>.unmodifiable(_workoutLogs);

  ExerciseLastRecord? lastRecordForExercise(String exerciseId) =>
      _exerciseHistory[exerciseId];

  List<String> trainedExerciseIdsForDay(int dayIndex) {
    if (!_weeklySchedule.isDayCompleted(dayIndex)) {
      return const <String>[];
    }
    final List<String>? trained = _trainedByDay[dayIndex];
    if (trained != null && trained.isNotEmpty) {
      return trained;
    }
    return _weeklySchedule.sessionForDay(dayIndex)?.exerciseIds ??
        const <String>[];
  }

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

  WeeklyScheduleActionResult saveManualDayPlan({
    required Set<int> dayIndices,
    required String title,
    required List<String> exerciseIds,
    required int setsPerExercise,
    int? primaryDayIndex,
  }) {
    return _commitScheduleAction(
      _weeklySchedule.upsertSessionForDays(
        dayIndices: dayIndices,
        title: title,
        exerciseIds: exerciseIds,
        setsPerExercise: setsPerExercise,
        intensity: _profile.intensity,
        primaryDayIndex: primaryDayIndex,
      ),
    );
  }

  WeeklyScheduleActionResult setDayAsRest(int dayIndex) =>
      _commitScheduleAction(_weeklySchedule.setDayAsRest(dayIndex));

  WeeklyScheduleActionResult applyManualPlanTemplate(
    ManualPlanTemplate template,
  ) {
    final Map<int, WorkoutSessionPlan> sessions = template.buildSessions(
      intensity: _profile.intensity,
      recentFeeling: _weeklySchedule.recentFeeling,
    );
    return _commitScheduleAction(
      _weeklySchedule.applyTemplateSchedule(
        sessionsByDay: sessions,
        templateTitle: template.title,
      ),
    );
  }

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

  bool addWeightEntry(double weightKg, {String dateIso = '2026-12-09'}) {
    if (!weightKg.isFinite || weightKg < 30 || weightKg > 250) {
      return false;
    }
    final double rounded = double.parse(weightKg.toStringAsFixed(1));
    _weightHistory.add(WeightEntry(dateIso: dateIso, weightKg: rounded));
    if (_weightHistory.length > 12) {
      _weightHistory.removeAt(0);
    }
    _weightLogged = true;
    _profile = _profile.copyWith(weightKg: rounded);
    _persistProfile();
    _persistWeightHistory();
    _persistProgress();
    notifyListeners();
    return true;
  }

  WorkoutLog completeWorkout({
    required int dayIndex,
    required String sessionTitle,
    required int durationMinutes,
    required int completedSets,
    required List<String> exerciseIds,
    required Map<String, ExerciseLastRecord> records,
    String? feeling,
  }) {
    final List<String> existingTrainedForDay = trainedExerciseIdsForDay(
      dayIndex,
    );
    final bool firstCompletionToday =
        dayIndex == kTodayDayIndex &&
        !_weeklySchedule.isDayCompleted(kTodayDayIndex);
    final Set<int> nextCompleted = Set<int>.from(_weeklySchedule.completedDays)
      ..add(dayIndex);
    _weeklySchedule = _weeklySchedule.copyWith(
      completedDays: nextCompleted,
      recentFeeling: feeling ?? _weeklySchedule.recentFeeling,
    );

    final int clampedMins = durationMinutes.clamp(1, 240);
    _monthMinutes += clampedMins;
    if (firstCompletionToday) {
      _streakDays += 1;
    }

    final List<String> uniqueExerciseIds = exerciseIds
        .where((String id) => id.isNotEmpty)
        .toSet()
        .toList(growable: false);
    final List<String> mergedDayExerciseIds = <String>{
      ...existingTrainedForDay,
      ...uniqueExerciseIds,
    }.toList(growable: false);
    _trainedByDay[dayIndex] = mergedDayExerciseIds;
    _exerciseHistory.addAll(records);

    String nextLogId = 'log-2026-12-09-$_nextWorkoutLogSeq';
    _nextWorkoutLogSeq += 1;
    while (_workoutLogs.any(
      (WorkoutLog existing) => existing.id == nextLogId,
    )) {
      nextLogId = 'log-2026-12-09-$_nextWorkoutLogSeq';
      _nextWorkoutLogSeq += 1;
    }

    final WorkoutLog log = WorkoutLog(
      id: nextLogId,
      dateIso: '2026-12-09',
      sessionTitle: sessionTitle,
      durationMinutes: clampedMins,
      completedSets: completedSets,
      exerciseIds: List<String>.unmodifiable(uniqueExerciseIds),
      feeling: feeling,
    );
    _workoutLogs.insert(0, log);
    if (_workoutLogs.length > 20) {
      _workoutLogs.removeRange(20, _workoutLogs.length);
    }

    _selectedDayIndex = kTodayDayIndex;
    _lastScheduleFeedback = '今天已完成「$sessionTitle」，连续轻打卡 $_streakDays 天';
    _persistWeeklySchedule();
    _persistProgress();
    notifyListeners();
    return log;
  }

  void updateLatestWorkoutFeeling(String feeling) {
    if (feeling != 'easy' && feeling != 'right' && feeling != 'tired') {
      return;
    }
    _weeklySchedule = _weeklySchedule.copyWith(recentFeeling: feeling);
    if (_workoutLogs.isNotEmpty) {
      final WorkoutLog latest = _workoutLogs.first;
      _workoutLogs[0] = WorkoutLog(
        id: latest.id,
        dateIso: latest.dateIso,
        sessionTitle: latest.sessionTitle,
        durationMinutes: latest.durationMinutes,
        completedSets: latest.completedSets,
        exerciseIds: latest.exerciseIds,
        feeling: feeling,
      );
    }
    _persistWeeklySchedule();
    _persistProgress();
    notifyListeners();
  }

  void recordRelaxCompleted({required String title, int minutes = 5}) {
    _relaxCount += 1;
    _monthMinutes += minutes.clamp(1, 60);
    _lastScheduleFeedback = '「$title」完成，身体会记得';
    _persistProgress();
    notifyListeners();
  }

  void _recordWeightIfChanged(double weightKg) {
    if ((weightKg - _profile.weightKg).abs() < 0.05) {
      return;
    }
    final double rounded = double.parse(weightKg.toStringAsFixed(1));
    _weightHistory.add(WeightEntry(dateIso: '2026-12-09', weightKg: rounded));
    if (_weightHistory.length > 12) {
      _weightHistory.removeAt(0);
    }
    _weightLogged = true;
    _persistWeightHistory();
    _persistProgress();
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

  void _persistWeightHistory() {
    unawaited(
      _storage.setJson(_weightHistoryKey(_fixture.id), <String, dynamic>{
        'entries': _weightHistory.map((WeightEntry e) => e.toJson()).toList(),
      }),
    );
  }

  void _persistProgress() {
    unawaited(
      _storage.setJson(_progressKey(_fixture.id), <String, dynamic>{
        'streakDays': _streakDays,
        'monthMinutes': _monthMinutes,
        'relaxCount': _relaxCount,
        'weightLogged': _weightLogged,
        'nextLogSeq': _nextWorkoutLogSeq,
        'logs': _workoutLogs
            .map(
              (WorkoutLog log) => <String, dynamic>{
                'id': log.id,
                'dateIso': log.dateIso,
                'sessionTitle': log.sessionTitle,
                'durationMinutes': log.durationMinutes,
                'completedSets': log.completedSets,
                'exerciseIds': log.exerciseIds,
                'feeling': log.feeling,
              },
            )
            .toList(),
        'exerciseHistory': _exerciseHistory.map(
          (String key, ExerciseLastRecord value) =>
              MapEntry<String, dynamic>(key, value.toJson()),
        ),
        'trainedByDay': _trainedByDay.map(
          (int key, List<String> value) =>
              MapEntry<String, dynamic>(key.toString(), value),
        ),
      }),
    );
  }
}
