import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';

import '../../app/shell_controller.dart';
import '../../fixtures/fitness_fixtures.dart';
import '../../shared/models/fitness_models.dart';
import '../coach/coach_plan_engine.dart';
import '../exercises/exercise_catalog.dart';
import '../exercises/exercise_models.dart';

@immutable
class WorkoutFeelingOption {
  const WorkoutFeelingOption({
    required this.id,
    required this.label,
    required this.reply,
  });

  final String id;
  final String label;
  final String reply;
}

const List<WorkoutFeelingOption> kWorkoutFeelingOptions =
    <WorkoutFeelingOption>[
      WorkoutFeelingOption(
        id: 'easy',
        label: '轻松',
        reply: '状态很好，下次可以按节奏稳稳保持，或小幅加 1–2 次。',
      ),
      WorkoutFeelingOption(
        id: 'right',
        label: '刚好',
        reply: '很理想的训练强度，下次继续保持这个节奏就好。',
      ),
      WorkoutFeelingOption(
        id: 'tired',
        label: '偏累',
        reply: '辛苦啦，下次私教会自动每个动作少排 1 组并多留休息时间。',
      ),
    ];

WorkoutFeelingOption? workoutFeelingById(String? id) {
  if (id == null) {
    return null;
  }
  for (final WorkoutFeelingOption option in kWorkoutFeelingOptions) {
    if (option.id == id) {
      return option;
    }
  }
  return null;
}

class WorkoutSetRow {
  WorkoutSetRow({
    required this.weightKg,
    required this.reps,
    this.done = false,
  });

  double weightKg;
  int reps;
  bool done;
}

class WorkoutExerciseItem {
  WorkoutExerciseItem({
    required this.exerciseId,
    required this.prevWeightKg,
    required this.prevReps,
    required this.sets,
  });

  final String exerciseId;
  final double prevWeightKg;
  final int prevReps;
  final List<WorkoutSetRow> sets;

  ExerciseEntry? get entry => ExerciseCatalog.byId(exerciseId);

  int get doneCount => sets.where((WorkoutSetRow s) => s.done).length;

  bool get allDone => sets.isNotEmpty && doneCount == sets.length;
}

class WorkoutSessionController extends ChangeNotifier {
  WorkoutSessionController({
    required ShellController shellController,
    required WorkoutSessionPlan session,
    this.autoStartTimers = true,
  }) : _shell = shellController,
       _dayIndex = session.dayIndex,
       _sessionTitle = session.title,
       _plannedMinutes = session.estimatedMinutes {
    final bool wasTired =
        shellController.weeklySchedule.recentFeeling == 'tired';
    final int initialSets = (session.setsPerExercise - (wasTired ? 1 : 0))
        .clamp(2, 4);
    _items = session.exerciseIds
        .where((String id) => ExerciseCatalog.byId(id) != null)
        .map((String id) => _buildItem(id, initialSets))
        .toList();
    if (_items.isEmpty) {
      _items = <WorkoutExerciseItem>[_buildItem('glute-bridge', initialSets)];
    }
    if (autoStartTimers) {
      _elapsedTimer = Timer.periodic(const Duration(seconds: 1), (_) {
        if (!_isFinished) {
          _elapsedSeconds += 1;
          notifyListeners();
        }
      });
    }
  }

  final ShellController _shell;
  final int _dayIndex;
  final String _sessionTitle;
  final int _plannedMinutes;
  final bool autoStartTimers;

  late List<WorkoutExerciseItem> _items;
  int _currentIndex = 0;
  int _elapsedSeconds = 0;
  bool _isFinished = false;
  bool _streakIncremented = false;
  int _summaryMinutes = 0;
  int _summaryCompletedSets = 0;
  int _summaryVolumeKg = 0;
  List<String> _summaryExerciseIds = const <String>[];
  String? _selectedFeeling;
  String? _notice;

  int _restRemainingSeconds = 0;
  int _restTotalSeconds = 0;
  int? _activeSetTimerIndex;
  int _setTimerRemainingSeconds = 0;

  Timer? _elapsedTimer;
  Timer? _restTimer;
  Timer? _setTimer;

  int get dayIndex => _dayIndex;
  String get sessionTitle => _sessionTitle;
  int get plannedMinutes => _plannedMinutes;
  List<WorkoutExerciseItem> get items =>
      List<WorkoutExerciseItem>.unmodifiable(_items);
  int get currentIndex => _currentIndex;
  WorkoutExerciseItem get currentItem => _items[_currentIndex];
  WorkoutExerciseItem? get nextItem =>
      _currentIndex + 1 < _items.length ? _items[_currentIndex + 1] : null;
  int get elapsedSeconds => _elapsedSeconds;
  bool get isFinished => _isFinished;
  bool get streakIncremented => _streakIncremented;
  int get summaryMinutes => _summaryMinutes;
  int get summaryCompletedSets => _summaryCompletedSets;
  int get summaryVolumeKg => _summaryVolumeKg;
  List<String> get summaryExerciseIds =>
      List<String>.unmodifiable(_summaryExerciseIds);
  String? get selectedFeeling => _selectedFeeling;
  String? get notice => _notice;

  bool get isResting => _restRemainingSeconds > 0;
  int get restRemainingSeconds => _restRemainingSeconds;
  int get restTotalSeconds => _restTotalSeconds;
  double get restProgress => _restTotalSeconds <= 0
      ? 0
      : (_restRemainingSeconds / _restTotalSeconds).clamp(0.0, 1.0);

  int? get activeSetTimerIndex => _activeSetTimerIndex;
  int get setTimerRemainingSeconds => _setTimerRemainingSeconds;

  int get defaultRestSeconds {
    final int base = _shell.profile.intensity.restSeconds;
    return _shell.weeklySchedule.recentFeeling == 'tired' ? base + 15 : base;
  }

  int get totalCompletedSets {
    int count = 0;
    for (final WorkoutExerciseItem item in _items) {
      count += item.doneCount;
    }
    return count;
  }

  bool get hasAnyCompletedSet => totalCompletedSets > 0;

  @override
  void dispose() {
    _elapsedTimer?.cancel();
    _restTimer?.cancel();
    _setTimer?.cancel();
    super.dispose();
  }

  void selectExercise(int index) {
    if (index < 0 || index >= _items.length || index == _currentIndex) {
      return;
    }
    stopSetTimer(notify: false);
    _currentIndex = index;
    _notice = null;
    notifyListeners();
  }

  void toggleSetDone(int setIndex) {
    final WorkoutExerciseItem item = currentItem;
    if (setIndex < 0 || setIndex >= item.sets.length) {
      return;
    }
    final WorkoutSetRow row = item.sets[setIndex];
    row.done = !row.done;

    if (_activeSetTimerIndex == setIndex) {
      stopSetTimer(notify: false);
    }

    if (row.done) {
      _startRest(defaultRestSeconds);
      if (_items.every((WorkoutExerciseItem it) => it.allDone)) {
        _notice = '全部打勾啦，点右上角「完成」结算';
      } else {
        _notice = null;
      }
    } else {
      _cancelRest();
      _notice = null;
    }
    notifyListeners();
  }

  void updateSetWeight(int setIndex, double weightKg) {
    final WorkoutExerciseItem item = currentItem;
    if (setIndex < 0 || setIndex >= item.sets.length) {
      return;
    }
    item.sets[setIndex].weightKg = weightKg.clamp(0, 300);
    notifyListeners();
  }

  void updateSetReps(int setIndex, int reps) {
    final WorkoutExerciseItem item = currentItem;
    if (setIndex < 0 || setIndex >= item.sets.length) {
      return;
    }
    item.sets[setIndex].reps = reps.clamp(1, 300);
    notifyListeners();
  }

  void addSet() {
    final WorkoutExerciseItem item = currentItem;
    if (item.sets.length >= 8) {
      _notice = '这个动作最多记 8 组';
      notifyListeners();
      return;
    }
    final WorkoutSetRow last = item.sets.last;
    item.sets.add(WorkoutSetRow(weightKg: last.weightKg, reps: last.reps));
    _notice = null;
    notifyListeners();
  }

  void shiftRest(int deltaSeconds) {
    if (!isResting) {
      return;
    }
    final int next = (_restRemainingSeconds + deltaSeconds).clamp(0, 600);
    if (next <= 0) {
      skipRest();
      return;
    }
    _restRemainingSeconds = next;
    _restTotalSeconds = math.max(_restTotalSeconds, next);
    notifyListeners();
  }

  void skipRest() {
    _endRest(byTimer: false);
  }

  void startSetTimer(int setIndex) {
    final WorkoutExerciseItem item = currentItem;
    if (setIndex < 0 || setIndex >= item.sets.length) {
      return;
    }
    if (_activeSetTimerIndex == setIndex) {
      stopSetTimer();
      return;
    }
    _setTimer?.cancel();
    _activeSetTimerIndex = setIndex;
    _setTimerRemainingSeconds = item.sets[setIndex].reps.clamp(5, 300);
    _notice = null;
    if (autoStartTimers) {
      _setTimer = Timer.periodic(const Duration(seconds: 1), (_) {
        tickSetTimer();
      });
    }
    notifyListeners();
  }

  void tickSetTimer() {
    final int? activeIdx = _activeSetTimerIndex;
    if (activeIdx == null) {
      return;
    }
    if (_setTimerRemainingSeconds > 1) {
      _setTimerRemainingSeconds -= 1;
      notifyListeners();
      return;
    }
    stopSetTimer(notify: false);
    final WorkoutExerciseItem item = currentItem;
    if (activeIdx >= 0 &&
        activeIdx < item.sets.length &&
        !item.sets[activeIdx].done) {
      toggleSetDone(activeIdx);
      _notice = '本组计时完成，已自动打勾';
      notifyListeners();
    }
  }

  void stopSetTimer({bool notify = true}) {
    _setTimer?.cancel();
    _setTimer = null;
    _activeSetTimerIndex = null;
    _setTimerRemainingSeconds = 0;
    if (notify) {
      notifyListeners();
    }
  }

  String swapCurrentExercise() {
    final WorkoutExerciseItem item = currentItem;
    final List<String> excludeIds = _items
        .map((WorkoutExerciseItem it) => it.exerciseId)
        .toList(growable: false);
    final ExerciseEntry? replacement = CoachPlanEngine.findCompliantSwap(
      currentExerciseId: item.exerciseId,
      excludeIds: excludeIds,
      profile: _shell.profile,
    );
    if (replacement == null) {
      _notice = '按当前器材与护关节限制，暂无其他替代动作';
      notifyListeners();
      return _notice!;
    }

    stopSetTimer(notify: false);
    _cancelRest();

    final String fromName = item.entry?.name ?? item.exerciseId;
    final List<WorkoutSetRow> doneRows = item.sets
        .where((WorkoutSetRow s) => s.done)
        .toList();

    if (doneRows.isEmpty) {
      _items[_currentIndex] = _buildItem(replacement.id, item.sets.length);
    } else {
      final int remainingCount = math.max(
        1,
        item.sets.length - doneRows.length,
      );
      _items[_currentIndex] = WorkoutExerciseItem(
        exerciseId: item.exerciseId,
        prevWeightKg: item.prevWeightKg,
        prevReps: item.prevReps,
        sets: doneRows,
      );
      _items.insert(
        _currentIndex + 1,
        _buildItem(replacement.id, remainingCount),
      );
      _currentIndex += 1;
    }

    _notice = '「$fromName」已换为「${replacement.name}」';
    notifyListeners();
    return _notice!;
  }

  bool finishWorkout() {
    if (!hasAnyCompletedSet) {
      _notice = '先打勾完成至少一组，再来结算';
      notifyListeners();
      return false;
    }
    _cancelRest();
    stopSetTimer(notify: false);
    _elapsedTimer?.cancel();

    int totalPlannedSets = 0;
    int completedSets = 0;
    double volume = 0;
    final List<String> litIds = <String>[];
    final Map<String, ExerciseLastRecord> records =
        <String, ExerciseLastRecord>{};

    for (final WorkoutExerciseItem item in _items) {
      totalPlannedSets += item.sets.length;
      final ExerciseEntry? entry = item.entry;
      final bool isCountBased = entry == null || entry.unit == '次';
      for (final WorkoutSetRow row in item.sets) {
        if (!row.done) {
          continue;
        }
        completedSets += 1;
        if (!litIds.contains(item.exerciseId)) {
          litIds.add(item.exerciseId);
        }
        if (isCountBased) {
          volume += row.weightKg * row.reps;
        }
        records[item.exerciseId] = ExerciseLastRecord(
          weightKg: row.weightKg,
          reps: row.reps,
        );
      }
    }

    final int proportionalMins = totalPlannedSets > 0
        ? (_plannedMinutes * completedSets / totalPlannedSets).round()
        : _plannedMinutes;
    final int elapsedMins = (_elapsedSeconds / 60.0).round();
    final int countedMins = math.max(
      1,
      math.max(elapsedMins, proportionalMins),
    );

    final int beforeStreak = _shell.streakDays;
    _shell.completeWorkout(
      dayIndex: _dayIndex,
      sessionTitle: _sessionTitle,
      durationMinutes: countedMins,
      completedSets: completedSets,
      exerciseIds: litIds,
      records: records,
      feeling: _selectedFeeling,
    );

    _streakIncremented = _shell.streakDays > beforeStreak;
    _summaryMinutes = countedMins;
    _summaryCompletedSets = completedSets;
    _summaryVolumeKg = volume.round();
    _summaryExerciseIds = List<String>.unmodifiable(litIds);
    _isFinished = true;
    _notice = null;
    notifyListeners();
    return true;
  }

  void selectFeeling(String feelingId) {
    if (workoutFeelingById(feelingId) == null) {
      return;
    }
    _selectedFeeling = feelingId;
    _shell.updateLatestWorkoutFeeling(feelingId);
    notifyListeners();
  }

  void _startRest(int seconds) {
    _restTimer?.cancel();
    _restRemainingSeconds = seconds;
    _restTotalSeconds = seconds;
    if (autoStartTimers) {
      _restTimer = Timer.periodic(const Duration(seconds: 1), (_) {
        if (_restRemainingSeconds > 1) {
          _restRemainingSeconds -= 1;
          notifyListeners();
        } else {
          _endRest(byTimer: true);
        }
      });
    }
  }

  void _cancelRest() {
    _restTimer?.cancel();
    _restTimer = null;
    _restRemainingSeconds = 0;
    _restTotalSeconds = 0;
  }

  void _endRest({required bool byTimer}) {
    _cancelRest();
    if (currentItem.allDone) {
      final int nextIncomplete = _items.indexWhere(
        (WorkoutExerciseItem item) => !item.allDone,
        _currentIndex + 1,
      );
      if (nextIncomplete >= 0) {
        _currentIndex = nextIncomplete;
      }
    }
    if (byTimer) {
      _notice = '休息结束，准备下一组';
    }
    notifyListeners();
  }

  WorkoutExerciseItem _buildItem(String exerciseId, int setCount) {
    final ExerciseEntry? entry = ExerciseCatalog.byId(exerciseId);
    final ExerciseLastRecord? last = _shell.lastRecordForExercise(exerciseId);
    final double refWeight =
        last?.weightKg ?? _defaultWeightFor(exerciseId, entry);
    final int refReps = last?.reps ?? (entry?.defaultReps ?? 12);
    return WorkoutExerciseItem(
      exerciseId: exerciseId,
      prevWeightKg: refWeight,
      prevReps: refReps,
      sets: List<WorkoutSetRow>.generate(
        setCount,
        (_) => WorkoutSetRow(weightKg: refWeight, reps: refReps),
      ),
    );
  }

  double _defaultWeightFor(String exerciseId, ExerciseEntry? entry) {
    for (final ExerciseItem sample in kSampleExercises) {
      if (sample.id == exerciseId) {
        return sample.referenceWeightKg;
      }
    }
    if (entry != null && entry.exerciseType == ExerciseCategoryType.strength) {
      if (entry.requiredEquipmentIds.contains('barbell')) {
        return 20;
      }
      if (entry.requiredEquipmentIds.contains('machine') ||
          entry.requiredEquipmentIds.contains('cable')) {
        return 20;
      }
      if (entry.requiredEquipmentIds.contains('dumbbell')) {
        return 6;
      }
    }
    return 0;
  }
}

String formatMmSs(int totalSeconds) {
  final int safe = math.max(0, totalSeconds);
  final int minutes = safe ~/ 60;
  final int seconds = safe % 60;
  return '${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';
}
