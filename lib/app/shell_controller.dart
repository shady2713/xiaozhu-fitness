import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';

import '../features/coach/byok_client.dart';
import '../features/coach/coach_plan_engine.dart';
import '../features/plan/plan_templates.dart';
import '../features/plan/weekly_plan_state.dart';
import '../features/progress/progress_models.dart';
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
    DateTime Function()? nowProvider,
  }) : _fixture = fixture,
       _storage = storage,
       _nowProvider = nowProvider ?? defaultFixtureNow,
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
         referenceDate: (nowProvider ?? defaultFixtureNow)(),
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
    final DateTime initialNow = _nowProvider();
    _selectedDayIndex = dayIndexFromDate(initialNow);

    final _PersistedProgress progress = _loadProgress(
      fixture: fixture,
      storage: storage,
      usePersistedState: usePersistedState,
      fallbackDateIso: formatDateIso(initialNow),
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
    if (usePersistedState) {
      _reconcilePersistedState(
        fixture: fixture,
        storage: storage,
        fallbackDateIso: formatDateIso(initialNow),
      );
    }
    _showOnboarding = usePersistedState
        ? (!_profile.onboardingCompleted)
        : fixture.initialShowOnboarding;
  }

  static const String _storageFailureMessage = '本地保存失败，请检查存储空间后重试';

  static String _readyKey(String fixtureId) => 'shell.ready.$fixtureId';
  static String _darkModeKey(String fixtureId) => 'app.darkMode.$fixtureId';
  static String _restSoundKey(String fixtureId) => 'app.restSound.$fixtureId';
  static String _profileKey(String fixtureId) => 'profile.v1.$fixtureId';
  static String _weeklyScheduleKey(String fixtureId) => 'plan.v1.$fixtureId';
  static String _byokKey(String fixtureId) => 'byok.v1.$fixtureId';
  static String _weightHistoryKey(String fixtureId) => 'weights.v1.$fixtureId';
  static String _progressKey(String fixtureId) => 'progress.v1.$fixtureId';
  static String _coupledSnapshotKey(String fixtureId) =>
      'coupled.v1.$fixtureId';

  static int _readRev(Map<String, dynamic>? json) {
    final Object? raw = json?['_rev'];
    return raw is num && raw.isFinite ? raw.round() : 0;
  }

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
    required DateTime referenceDate,
  }) {
    final WeeklyScheduleState fallback = WeeklyScheduleState.fromFixture(
      fixture,
      referenceDate: referenceDate,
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

  static List<WeightEntry> _parseWeightEntries(
    Map<String, dynamic>? saved, {
    required List<WeightEntry> fallback,
  }) {
    final Object? rawItems = saved?['entries'];
    if (rawItems is! List<dynamic> || rawItems.isEmpty) {
      return List<WeightEntry>.from(
        normalizeWeightEntries(fallback, maxDays: kWeightHistoryMaxDays),
      );
    }
    final List<WeightEntry> parsed = rawItems
        .whereType<Map<String, dynamic>>()
        .map(WeightEntry.fromJson)
        .toList();
    final List<WeightEntry> normalized = normalizeWeightEntries(
      parsed,
      maxDays: kWeightHistoryMaxDays,
    );
    return normalized.isEmpty
        ? List<WeightEntry>.from(
            normalizeWeightEntries(fallback, maxDays: kWeightHistoryMaxDays),
          )
        : List<WeightEntry>.from(normalized);
  }

  static List<WeightEntry> _loadWeightHistory({
    required FitnessShellFixture fixture,
    required KeyValueStorage storage,
    required bool usePersistedState,
  }) {
    if (!usePersistedState) {
      return List<WeightEntry>.from(
        normalizeWeightEntries(
          fixture.sampleWeights,
          maxDays: kWeightHistoryMaxDays,
        ),
      );
    }
    return _parseWeightEntries(
      storage.getJson(_weightHistoryKey(fixture.id)),
      fallback: fixture.sampleWeights,
    );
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

  static _PersistedProgress _parseProgressJson({
    required Map<String, dynamic>? saved,
    required FitnessShellFixture fixture,
    required String fallbackDateIso,
  }) {
    final List<WorkoutLog> defaultLogs = List<WorkoutLog>.from(
      fixture.sampleLogs.reversed,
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
                  : fallbackDateIso,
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

  static _PersistedProgress _loadProgress({
    required FitnessShellFixture fixture,
    required KeyValueStorage storage,
    required bool usePersistedState,
    required String fallbackDateIso,
  }) {
    if (!usePersistedState) {
      return _parseProgressJson(
        saved: null,
        fixture: fixture,
        fallbackDateIso: fallbackDateIso,
      );
    }
    return _parseProgressJson(
      saved: storage.getJson(_progressKey(fixture.id)),
      fixture: fixture,
      fallbackDateIso: fallbackDateIso,
    );
  }

  void _reconcilePersistedState({
    required FitnessShellFixture fixture,
    required KeyValueStorage storage,
    required String fallbackDateIso,
  }) {
    final Map<String, dynamic>? profileJson = storage.getJson(
      _profileKey(fixture.id),
    );
    final Map<String, dynamic>? planJson = storage.getJson(
      _weeklyScheduleKey(fixture.id),
    );
    final Map<String, dynamic>? weightsJson = storage.getJson(
      _weightHistoryKey(fixture.id),
    );
    final Map<String, dynamic>? progressJson = storage.getJson(
      _progressKey(fixture.id),
    );
    final Map<String, dynamic>? coupledJson = storage.getJson(
      _coupledSnapshotKey(fixture.id),
    );

    final int profileRev = _readRev(profileJson);
    final int planRev = _readRev(planJson);
    final int weightsRev = _readRev(weightsJson);
    final int progressRev = _readRev(progressJson);
    int maxRev = math.max(
      math.max(profileRev, planRev),
      math.max(weightsRev, progressRev),
    );

    if (coupledJson != null) {
      final Object? rawWorkout = coupledJson['workoutBundle'];
      if (rawWorkout is Map<String, dynamic>) {
        final int workoutRev = _readRev(rawWorkout);
        maxRev = math.max(maxRev, workoutRev);
        if (workoutRev > 0) {
          if (planRev < workoutRev) {
            final Object? snapPlan = rawWorkout['plan'];
            if (snapPlan is Map<String, dynamic>) {
              _weeklySchedule = WeeklyScheduleState.fromJson(
                snapPlan,
                fallback: _weeklySchedule,
              );
            }
          }
          if (progressRev < workoutRev) {
            final Object? snapProgress = rawWorkout['progress'];
            if (snapProgress is Map<String, dynamic>) {
              final _PersistedProgress restored = _parseProgressJson(
                saved: snapProgress,
                fixture: fixture,
                fallbackDateIso: fallbackDateIso,
              );
              _streakDays = restored.streakDays;
              _monthMinutes = restored.monthMinutes;
              _relaxCount = restored.relaxCount;
              _weightLogged = restored.weightLogged;
              _workoutLogs = List<WorkoutLog>.from(restored.logs);
              _nextWorkoutLogSeq = restored.nextLogSeq;
              _exerciseHistory = Map<String, ExerciseLastRecord>.from(
                restored.exerciseHistory,
              );
              _trainedByDay = Map<int, List<String>>.from(
                restored.trainedByDay,
              );
            }
          }
        }
      }

      final Object? rawWeight = coupledJson['weightBundle'];
      if (rawWeight is Map<String, dynamic>) {
        final int weightRev = _readRev(rawWeight);
        maxRev = math.max(maxRev, weightRev);
        if (weightRev > 0) {
          if (profileRev < weightRev) {
            final Object? snapProfile = rawWeight['profile'];
            if (snapProfile is Map<String, dynamic>) {
              _profile = UserProfile.fromJson(snapProfile, fallback: _profile);
            }
          }
          if (weightsRev < weightRev) {
            final Object? snapWeights = rawWeight['weights'];
            if (snapWeights is Map<String, dynamic>) {
              final List<WeightEntry> restoredWeights = _parseWeightEntries(
                snapWeights,
                fallback: fixture.sampleWeights,
              );
              _weightHistory
                ..clear()
                ..addAll(restoredWeights);
            }
          }
          if (progressRev < weightRev && rawWeight['weightLogged'] is bool) {
            _weightLogged = rawWeight['weightLogged'] as bool;
          }
        }
      }
    }

    _storageRevision = maxRev;
  }

  final KeyValueStorage _storage;
  final FitnessShellFixture _fixture;
  final DateTime Function() _nowProvider;
  int _storageRevision = 0;
  bool _isReady;
  bool _isDarkMode;
  bool _restSoundEnabled;
  bool _showOnboarding = false;
  AppTab _activeTab = AppTab.today;
  late int _selectedDayIndex;
  UserProfile _profile;
  WeeklyScheduleState _weeklySchedule;
  ByokConfig _byokConfig;
  CoachExerciseContext? _coachExerciseContext;
  String? _pendingCoachPrompt;
  String? _lastScheduleFeedback;
  String? _lastStorageError;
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
  DateTime get currentDate => _nowProvider();
  int get todayDayIndex => dayIndexFromDate(currentDate);
  String get todayDateIso => formatDateIso(currentDate);
  String get todayHeadingLabel => formatTodayHeading(currentDate);
  List<int> get currentWeekDayDates => weekDayNumbersFor(currentDate);
  String get currentWeekLabel => formatWeekLabel(currentDate);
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
  String? get lastStorageError => _lastStorageError;
  List<WeightEntry> get weightHistory =>
      List<WeightEntry>.unmodifiable(_weightHistory);
  int get streakDays => _streakDays;
  int get monthMinutes => _monthMinutes;
  int get relaxCount => _relaxCount;
  bool get weightLogged => _weightLogged;
  List<WorkoutLog> get workoutLogs =>
      List<WorkoutLog>.unmodifiable(_workoutLogs);

  void clearStorageError() {
    if (_lastStorageError == null) {
      return;
    }
    _lastStorageError = null;
    notifyListeners();
  }

  ExerciseLastRecord? lastRecordForExercise(String exerciseId) =>
      _exerciseHistory[exerciseId];

  List<String> trainedExerciseIdsForDay(int dayIndex) {
    final List<String>? trained = _trainedByDay[dayIndex];
    if (trained != null && trained.isNotEmpty) {
      return trained;
    }
    if (!_weeklySchedule.isDayCompleted(dayIndex)) {
      return const <String>[];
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
    _trackBackgroundWrite(_storage.setBool(_readyKey(_fixture.id), _isReady));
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

  WeeklyScheduleActionResult postponeTodaySession() => _commitScheduleAction(
    _weeklySchedule.postponeToday(todayDayIndex: todayDayIndex),
  );

  WeeklyScheduleActionResult moveDayToToday(int sourceDayIndex) =>
      _commitScheduleAction(
        _weeklySchedule.moveDayToToday(
          sourceDayIndex,
          todayDayIndex: todayDayIndex,
        ),
      );

  WeeklyScheduleActionResult saveManualDayPlan({
    required Set<int> dayIndices,
    required String title,
    required List<String> exerciseIds,
    required int setsPerExercise,
    int? primaryDayIndex,
  }) {
    final bool snapshotted = _snapshotCompletedDaysHistory(dayIndices);
    final WeeklyScheduleActionResult result = _commitScheduleAction(
      _weeklySchedule.upsertSessionForDays(
        dayIndices: dayIndices,
        title: title,
        exerciseIds: exerciseIds,
        setsPerExercise: setsPerExercise,
        intensity: _profile.intensity,
        primaryDayIndex: primaryDayIndex,
      ),
    );
    if (snapshotted && result.changed) {
      _persistProgress();
    }
    return result;
  }

  WeeklyScheduleActionResult setDayAsRest(int dayIndex) {
    final bool snapshotted = _snapshotCompletedDaysHistory(<int>{dayIndex});
    final WeeklyScheduleActionResult result = _commitScheduleAction(
      _weeklySchedule.setDayAsRest(dayIndex),
    );
    if (snapshotted && result.changed) {
      _persistProgress();
    }
    return result;
  }

  WeeklyScheduleActionResult applyManualPlanTemplate(
    ManualPlanTemplate template,
  ) {
    final bool snapshotted = _snapshotCompletedDaysHistory(
      _weeklySchedule.completedDays,
    );
    final Map<int, WorkoutSessionPlan> sessions = template.buildSessions(
      intensity: _profile.intensity,
      recentFeeling: _weeklySchedule.recentFeeling,
    );
    final WeeklyScheduleActionResult result = _commitScheduleAction(
      _weeklySchedule.applyTemplateSchedule(
        sessionsByDay: sessions,
        templateTitle: template.title,
        todayDayIndex: todayDayIndex,
      ),
    );
    if (snapshotted && result.changed) {
      _persistProgress();
    }
    return result;
  }

  bool _snapshotCompletedDaysHistory(Iterable<int> dayIndices) {
    bool updated = false;
    for (final int day in dayIndices) {
      if (!_weeklySchedule.isDayCompleted(day)) {
        continue;
      }
      final List<String>? existing = _trainedByDay[day];
      if (existing != null && existing.isNotEmpty) {
        continue;
      }
      final WorkoutSessionPlan? session = _weeklySchedule.sessionForDay(day);
      if (session != null && session.exerciseIds.isNotEmpty) {
        _trainedByDay[day] = List<String>.unmodifiable(session.exerciseIds);
        updated = true;
      }
    }
    return updated;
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
      todayDayIndex: todayDayIndex,
    );
    _selectedDayIndex = todayDayIndex;
    _lastScheduleFeedback = '已应用到本周排期，今日训练同步更新';
    _persistWeeklySchedule();
    notifyListeners();
  }

  void saveByokConfig(ByokConfig config) {
    final Map<String, ByokProviderProfile> mergedProfiles =
        Map<String, ByokProviderProfile>.from(_byokConfig.providerProfiles)
          ..addAll(config.providerProfiles);
    final String effectiveBase = config.effectiveBaseUrl;
    final String trimmedModel = config.model.trim();
    if (effectiveBase.isNotEmpty || trimmedModel.isNotEmpty) {
      mergedProfiles[config.provider.id] = ByokProviderProfile(
        baseUrl: effectiveBase,
        model: trimmedModel,
      );
    }
    _byokConfig = config.copyWith(
      baseUrl: config.baseUrl.trim(),
      model: trimmedModel,
      apiKey: config.apiKey.trim(),
      providerProfiles: Map<String, ByokProviderProfile>.unmodifiable(
        mergedProfiles,
      ),
    );
    _persistByokConfig();
    notifyListeners();
  }

  void disableByok() {
    _byokConfig = _byokConfig.copyWith(enabled: false);
    _persistByokConfig();
    notifyListeners();
  }

  void clearByokCredentials() {
    _byokConfig = const ByokConfig.localFallback();
    _trackBackgroundWrite(_storage.remove(_byokKey(_fixture.id)));
    notifyListeners();
  }

  void toggleDarkMode([bool? enabled]) {
    final bool next = enabled ?? !_isDarkMode;
    if (_isDarkMode == next) {
      return;
    }
    _isDarkMode = next;
    notifyListeners();
    _trackBackgroundWrite(
      _storage.setBool(_darkModeKey(_fixture.id), _isDarkMode),
    );
  }

  void toggleRestSound([bool? enabled]) {
    final bool next = enabled ?? !_restSoundEnabled;
    if (_restSoundEnabled == next) {
      return;
    }
    _restSoundEnabled = next;
    notifyListeners();
    _trackBackgroundWrite(
      _storage.setBool(_restSoundKey(_fixture.id), _restSoundEnabled),
    );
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
    if (UserProfile.validateBodyMetrics(
          heightCm: updatedProfile.heightCm,
          weightKg: updatedProfile.weightKg,
          age: updatedProfile.age,
        ) !=
        null) {
      return;
    }
    final bool weightChanged = _applyWeightIfChanged(updatedProfile.weightKg);
    _profile = updatedProfile.copyWith(onboardingCompleted: true);
    _showOnboarding = false;
    _activeTab = AppTab.today;
    if (weightChanged) {
      _trackBackgroundWrite(_persistWeightBundle());
    } else {
      _persistProfile();
    }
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

  Future<bool> saveProfileCard({
    required String nickname,
    required String signature,
  }) async {
    final String trimmedName = nickname.trim();
    if (trimmedName.isEmpty) {
      return false;
    }
    final UserProfile previousProfile = _profile;
    _profile = _profile.copyWith(
      nickname: trimmedName.length > 12
          ? trimmedName.substring(0, 12)
          : trimmedName,
      signature: signature.trim().length > 30
          ? signature.trim().substring(0, 30)
          : signature.trim(),
    );
    final int rev = _nextRevision();
    final bool saved = await _storage.setJson(
      _profileKey(_fixture.id),
      _buildProfileJson(rev: rev),
    );
    if (!saved) {
      _profile = previousProfile;
      _lastStorageError = _storageFailureMessage;
      notifyListeners();
      return false;
    }
    _lastStorageError = null;
    notifyListeners();
    return true;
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
    if (UserProfile.validateBodyMetrics(
          heightCm: heightCm,
          weightKg: weightKg,
          age: age,
        ) !=
        null) {
      return;
    }
    final bool weightChanged = _applyWeightIfChanged(weightKg);
    _profile = _profile.copyWith(
      gender: gender,
      heightCm: heightCm,
      weightKg: double.parse(weightKg.toStringAsFixed(1)),
      age: age,
    );
    if (weightChanged) {
      _trackBackgroundWrite(_persistWeightBundle());
    } else {
      _persistProfile();
    }
    notifyListeners();
  }

  Future<bool> saveBodyMetrics({
    required BodyGender gender,
    required double heightCm,
    required double weightKg,
    required int age,
  }) async {
    if (UserProfile.validateBodyMetrics(
          heightCm: heightCm,
          weightKg: weightKg,
          age: age,
        ) !=
        null) {
      return false;
    }
    final UserProfile previousProfile = _profile;
    final List<WeightEntry> previousWeights = List<WeightEntry>.from(
      _weightHistory,
    );
    final bool previousWeightLogged = _weightLogged;

    final bool weightChanged = _applyWeightIfChanged(weightKg);
    _profile = _profile.copyWith(
      gender: gender,
      heightCm: heightCm,
      weightKg: double.parse(weightKg.toStringAsFixed(1)),
      age: age,
    );

    final bool saved = weightChanged
        ? await _persistWeightBundle()
        : await _storage.setJson(
            _profileKey(_fixture.id),
            _buildProfileJson(rev: _nextRevision()),
          );
    if (!saved) {
      _profile = previousProfile;
      _weightHistory
        ..clear()
        ..addAll(previousWeights);
      _weightLogged = previousWeightLogged;
      _lastStorageError = _storageFailureMessage;
      notifyListeners();
      return false;
    }
    _lastStorageError = null;
    notifyListeners();
    return true;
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

  bool addWeightEntry(double weightKg, {String? dateIso}) {
    if (!weightKg.isFinite || weightKg < 30 || weightKg > 250) {
      return false;
    }
    _applyWeightEntryInMemory(weightKg, dateIso: dateIso);
    _trackBackgroundWrite(_persistWeightBundle());
    notifyListeners();
    return true;
  }

  Future<bool> saveWeightEntry(double weightKg, {String? dateIso}) async {
    if (!weightKg.isFinite || weightKg < 30 || weightKg > 250) {
      return false;
    }
    final UserProfile previousProfile = _profile;
    final List<WeightEntry> previousWeights = List<WeightEntry>.from(
      _weightHistory,
    );
    final bool previousWeightLogged = _weightLogged;

    _applyWeightEntryInMemory(weightKg, dateIso: dateIso);
    final bool saved = await _persistWeightBundle();
    if (!saved) {
      _profile = previousProfile;
      _weightHistory
        ..clear()
        ..addAll(previousWeights);
      _weightLogged = previousWeightLogged;
      _lastStorageError = _storageFailureMessage;
      notifyListeners();
      return false;
    }
    _lastStorageError = null;
    notifyListeners();
    return true;
  }

  void _applyWeightEntryInMemory(double weightKg, {String? dateIso}) {
    final double rounded = double.parse(weightKg.toStringAsFixed(1));
    final String effectiveDate = (dateIso != null && dateIso.trim().isNotEmpty)
        ? dateIso.trim()
        : todayDateIso;
    final List<WeightEntry> updated = upsertWeightEntry(
      _weightHistory,
      WeightEntry(dateIso: effectiveDate, weightKg: rounded),
      maxDays: kWeightHistoryMaxDays,
    );
    _weightHistory
      ..clear()
      ..addAll(updated);
    _weightLogged = true;
    final double latestWeight = _weightHistory.isNotEmpty
        ? _weightHistory.last.weightKg
        : rounded;
    _profile = _profile.copyWith(weightKg: latestWeight);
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
    final int currentToday = todayDayIndex;
    final String currentIso = todayDateIso;
    final List<String> existingTrainedForDay = trainedExerciseIdsForDay(
      dayIndex,
    );
    final bool firstCompletionToday =
        dayIndex == currentToday &&
        !_weeklySchedule.isDayCompleted(currentToday);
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

    String nextLogId = 'log-$currentIso-$_nextWorkoutLogSeq';
    _nextWorkoutLogSeq += 1;
    while (_workoutLogs.any(
      (WorkoutLog existing) => existing.id == nextLogId,
    )) {
      nextLogId = 'log-$currentIso-$_nextWorkoutLogSeq';
      _nextWorkoutLogSeq += 1;
    }

    final WorkoutLog log = WorkoutLog(
      id: nextLogId,
      dateIso: currentIso,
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

    _selectedDayIndex = currentToday;
    _lastScheduleFeedback = '今天已完成「$sessionTitle」，连续轻打卡 $_streakDays 天';
    _trackBackgroundWrite(_persistWorkoutBundle());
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
    _trackBackgroundWrite(_persistWorkoutBundle());
    notifyListeners();
  }

  void recordRelaxCompleted({required String title, int minutes = 5}) {
    _relaxCount += 1;
    _monthMinutes += minutes.clamp(1, 60);
    _lastScheduleFeedback = '「$title」完成，身体会记得';
    _persistProgress();
    notifyListeners();
  }

  bool _applyWeightIfChanged(double weightKg) {
    if (!weightKg.isFinite ||
        weightKg < 30 ||
        weightKg > 250 ||
        (weightKg - _profile.weightKg).abs() < 0.05) {
      return false;
    }
    final double rounded = double.parse(weightKg.toStringAsFixed(1));
    final List<WeightEntry> updated = upsertWeightEntry(
      _weightHistory,
      WeightEntry(dateIso: todayDateIso, weightKg: rounded),
      maxDays: kWeightHistoryMaxDays,
    );
    _weightHistory
      ..clear()
      ..addAll(updated);
    _weightLogged = true;
    return true;
  }

  bool _isDisposed = false;

  @override
  void dispose() {
    _isDisposed = true;
    super.dispose();
  }

  int _nextRevision() {
    _storageRevision += 1;
    return _storageRevision;
  }

  void _trackBackgroundWrite(Future<bool> operation) {
    unawaited(
      operation.then((bool ok) {
        if (_isDisposed) {
          return;
        }
        if (!ok) {
          _lastStorageError = _storageFailureMessage;
          notifyListeners();
        } else if (_lastStorageError != null) {
          _lastStorageError = null;
          notifyListeners();
        }
      }),
    );
  }

  Map<String, dynamic> _buildProfileJson({required int rev}) =>
      <String, dynamic>{..._profile.toJson(), '_rev': rev};

  Map<String, dynamic> _buildWeeklyScheduleJson({required int rev}) =>
      <String, dynamic>{..._weeklySchedule.toJson(), '_rev': rev};

  Map<String, dynamic> _buildWeightHistoryJson({required int rev}) =>
      <String, dynamic>{
        '_rev': rev,
        'entries': _weightHistory.map((WeightEntry e) => e.toJson()).toList(),
      };

  Map<String, dynamic> _buildProgressJson({required int rev}) =>
      <String, dynamic>{
        '_rev': rev,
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
      };

  Future<bool> _persistCoupledBundle(
    String bundleKey,
    Map<String, dynamic> bundlePayload,
  ) {
    final Map<String, dynamic> existing = Map<String, dynamic>.from(
      _storage.getJson(_coupledSnapshotKey(_fixture.id)) ??
          const <String, dynamic>{},
    );
    existing[bundleKey] = bundlePayload;
    return _storage.setJson(_coupledSnapshotKey(_fixture.id), existing);
  }

  Future<bool> _persistWorkoutBundle() async {
    final int rev = _nextRevision();
    final Map<String, dynamic> planJson = _buildWeeklyScheduleJson(rev: rev);
    final Map<String, dynamic> progressJson = _buildProgressJson(rev: rev);
    final bool coupledSaved = await _persistCoupledBundle(
      'workoutBundle',
      <String, dynamic>{
        '_rev': rev,
        'plan': planJson,
        'progress': progressJson,
      },
    );
    final bool planSaved = await _storage.setJson(
      _weeklyScheduleKey(_fixture.id),
      planJson,
    );
    final bool progressSaved = await _storage.setJson(
      _progressKey(_fixture.id),
      progressJson,
    );
    return coupledSaved || (planSaved && progressSaved);
  }

  Future<bool> _persistWeightBundle() async {
    final int rev = _nextRevision();
    final Map<String, dynamic> profileJson = _buildProfileJson(rev: rev);
    final Map<String, dynamic> weightsJson = _buildWeightHistoryJson(rev: rev);
    final Map<String, dynamic> progressJson = _buildProgressJson(rev: rev);
    final bool coupledSaved = await _persistCoupledBundle(
      'weightBundle',
      <String, dynamic>{
        '_rev': rev,
        'profile': profileJson,
        'weights': weightsJson,
        'weightLogged': _weightLogged,
      },
    );
    final bool profileSaved = await _storage.setJson(
      _profileKey(_fixture.id),
      profileJson,
    );
    final bool weightsSaved = await _storage.setJson(
      _weightHistoryKey(_fixture.id),
      weightsJson,
    );
    final bool progressSaved = await _storage.setJson(
      _progressKey(_fixture.id),
      progressJson,
    );
    return coupledSaved || (profileSaved && weightsSaved && progressSaved);
  }

  void _persistProfile() {
    _trackBackgroundWrite(
      _storage.setJson(
        _profileKey(_fixture.id),
        _buildProfileJson(rev: _nextRevision()),
      ),
    );
  }

  void _persistWeeklySchedule() {
    _trackBackgroundWrite(
      _storage.setJson(
        _weeklyScheduleKey(_fixture.id),
        _buildWeeklyScheduleJson(rev: _nextRevision()),
      ),
    );
  }

  void _persistByokConfig() {
    _trackBackgroundWrite(
      _storage.setJson(_byokKey(_fixture.id), _byokConfig.toJson()),
    );
  }

  void _persistProgress() {
    _trackBackgroundWrite(
      _storage.setJson(
        _progressKey(_fixture.id),
        _buildProgressJson(rev: _nextRevision()),
      ),
    );
  }
}
