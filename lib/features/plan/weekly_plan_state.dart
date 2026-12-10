import 'package:flutter/foundation.dart';

import '../../fixtures/fitness_fixtures.dart';
import '../../shared/models/fitness_models.dart';
import '../../shared/widgets/muscle_map/muscle_map_geometry.dart';
import '../exercises/exercise_catalog.dart';
import '../exercises/exercise_models.dart';

const int kTodayDayIndex = 2;
const List<String> kWeekDayLabels = <String>['一', '二', '三', '四', '五', '六', '日'];
const List<int> kWeekDayDates = <int>[7, 8, 9, 10, 11, 12, 13];

@immutable
class WeeklyScheduleActionResult {
  const WeeklyScheduleActionResult({
    required this.schedule,
    required this.message,
    required this.changed,
    this.nextSelectedDayIndex,
  });

  final WeeklyScheduleState schedule;
  final String message;
  final bool changed;
  final int? nextSelectedDayIndex;
}

@immutable
class WeeklyScheduleState {
  const WeeklyScheduleState({
    required this.weekLabel,
    required this.source,
    required this.days,
    required this.completedDays,
    this.planApplied = false,
    this.recentFeeling,
  });

  factory WeeklyScheduleState.fromFixture(FitnessShellFixture fixture) {
    final List<WorkoutSessionPlan?> slots = List<WorkoutSessionPlan?>.filled(
      7,
      null,
    );
    for (final WorkoutSessionPlan session in fixture.sampleWeekPlan.sessions) {
      if (session.dayIndex >= 0 && session.dayIndex < 7) {
        slots[session.dayIndex] = session;
      }
    }
    final String? latestFeeling = fixture.sampleLogs.isNotEmpty
        ? fixture.sampleLogs.last.feeling
        : null;
    return WeeklyScheduleState(
      weekLabel: fixture.sampleWeekPlan.weekLabel,
      source: fixture.sampleWeekPlan.source,
      days: List<WorkoutSessionPlan?>.unmodifiable(slots),
      completedDays: Set<int>.unmodifiable(fixture.completedDayIndices),
      recentFeeling: latestFeeling,
    );
  }

  factory WeeklyScheduleState.fromJson(
    Map<String, dynamic> json, {
    required WeeklyScheduleState fallback,
  }) {
    final Object? rawDays = json['days'];
    if (rawDays is! List<dynamic> || rawDays.length != 7) {
      return fallback;
    }

    final List<WorkoutSessionPlan?> parsedDays = <WorkoutSessionPlan?>[];
    for (int i = 0; i < 7; i += 1) {
      final Object? item = rawDays[i];
      if (item == null) {
        parsedDays.add(null);
      } else if (item is Map<String, dynamic>) {
        final List<String> exerciseIds =
            (item['exerciseIds'] is List<dynamic>
                    ? (item['exerciseIds'] as List<dynamic>)
                          .map((dynamic e) => e.toString())
                          .where(
                            (String id) => ExerciseCatalog.byId(id) != null,
                          )
                          .toList()
                    : <String>[])
                .toList(growable: false);
        if (exerciseIds.isEmpty) {
          parsedDays.add(null);
        } else {
          final String title =
              item['title'] is String &&
                  (item['title'] as String).trim().isNotEmpty
              ? (item['title'] as String).trim()
              : '轻盈力量训练';
          final int mins = item['estimatedMinutes'] is num
              ? (item['estimatedMinutes'] as num).round().clamp(10, 90)
              : 24;
          final int sets = item['setsPerExercise'] is num
              ? (item['setsPerExercise'] as num).round().clamp(1, 6)
              : 3;
          parsedDays.add(
            WorkoutSessionPlan(
              dayIndex: i,
              title: title,
              estimatedMinutes: mins,
              exerciseIds: List<String>.unmodifiable(exerciseIds),
              setsPerExercise: sets,
            ),
          );
        }
      } else {
        parsedDays.add(null);
      }
    }

    final Set<int> parsedCompleted = json['completedDays'] is List<dynamic>
        ? (json['completedDays'] as List<dynamic>)
              .whereType<num>()
              .map((num n) => n.round())
              .where((int d) => d >= 0 && d < 7)
              .toSet()
        : fallback.completedDays;

    return WeeklyScheduleState(
      weekLabel: json['weekLabel'] is String
          ? json['weekLabel'] as String
          : fallback.weekLabel,
      source: json['source'] is String
          ? json['source'] as String
          : fallback.source,
      days: List<WorkoutSessionPlan?>.unmodifiable(parsedDays),
      completedDays: Set<int>.unmodifiable(parsedCompleted),
      planApplied: json['planApplied'] is bool
          ? json['planApplied'] as bool
          : fallback.planApplied,
      recentFeeling: json['recentFeeling'] is String
          ? json['recentFeeling'] as String
          : fallback.recentFeeling,
    );
  }

  final String weekLabel;
  final String source;
  final List<WorkoutSessionPlan?> days;
  final Set<int> completedDays;
  final bool planApplied;
  final String? recentFeeling;

  WorkoutSessionPlan? sessionForDay(int dayIndex) {
    if (dayIndex < 0 || dayIndex >= days.length) {
      return null;
    }
    return days[dayIndex];
  }

  bool isDayCompleted(int dayIndex) => completedDays.contains(dayIndex);

  int get plannedCount =>
      days.where((WorkoutSessionPlan? session) => session != null).length;

  int get completedCount {
    int count = 0;
    for (int i = 0; i < days.length; i += 1) {
      if (days[i] != null && completedDays.contains(i)) {
        count += 1;
      }
    }
    return count;
  }

  WeeklyScheduleActionResult postponeToday() {
    final WorkoutSessionPlan? todaySession = sessionForDay(kTodayDayIndex);
    if (todaySession == null) {
      return WeeklyScheduleActionResult(
        schedule: this,
        message: '今天原本就是休息日，安心放松就好',
        changed: false,
      );
    }
    if (isDayCompleted(kTodayDayIndex)) {
      return WeeklyScheduleActionResult(
        schedule: this,
        message: '今日训练已完成，无需顺延',
        changed: false,
      );
    }
    const int targetDay = kTodayDayIndex + 1;
    if (targetDay >= 7 || isDayCompleted(targetDay)) {
      return WeeklyScheduleActionResult(
        schedule: this,
        message: '明天暂不可顺延，可在周排期选择其他日期',
        changed: false,
      );
    }

    final List<WorkoutSessionPlan?> updated = List<WorkoutSessionPlan?>.from(
      days,
    );
    final WorkoutSessionPlan? tomorrowSession = updated[targetDay];
    updated[kTodayDayIndex] = tomorrowSession == null
        ? null
        : _withDayIndex(tomorrowSession, kTodayDayIndex);
    updated[targetDay] = _withDayIndex(todaySession, targetDay);

    return WeeklyScheduleActionResult(
      schedule: copyWith(days: updated),
      message: '「${todaySession.title}」已顺延到周${kWeekDayLabels[targetDay]}',
      changed: true,
      nextSelectedDayIndex: kTodayDayIndex,
    );
  }

  WeeklyScheduleActionResult moveDayToToday(int sourceDayIndex) {
    if (sourceDayIndex < 0 ||
        sourceDayIndex >= 7 ||
        sourceDayIndex == kTodayDayIndex) {
      return WeeklyScheduleActionResult(
        schedule: this,
        message: '当前已在今日训练视图',
        changed: false,
      );
    }
    if (isDayCompleted(kTodayDayIndex)) {
      return WeeklyScheduleActionResult(
        schedule: this,
        message: '今天已经练过啦，这一课留在原处',
        changed: false,
      );
    }
    if (isDayCompleted(sourceDayIndex)) {
      return WeeklyScheduleActionResult(
        schedule: this,
        message: '该日训练已完成，无需移到今天',
        changed: false,
      );
    }
    final WorkoutSessionPlan? sourceSession = sessionForDay(sourceDayIndex);
    if (sourceSession == null) {
      return WeeklyScheduleActionResult(
        schedule: this,
        message: '选中日期为休息日，没有待移动课程',
        changed: false,
      );
    }

    final List<WorkoutSessionPlan?> updated = List<WorkoutSessionPlan?>.from(
      days,
    );
    final WorkoutSessionPlan? todaySession = updated[kTodayDayIndex];
    updated[kTodayDayIndex] = _withDayIndex(sourceSession, kTodayDayIndex);
    updated[sourceDayIndex] = todaySession == null
        ? null
        : _withDayIndex(todaySession, sourceDayIndex);

    return WeeklyScheduleActionResult(
      schedule: copyWith(days: updated),
      message: '「${sourceSession.title}」已移到今天',
      changed: true,
      nextSelectedDayIndex: kTodayDayIndex,
    );
  }

  String get summaryLabel => '每周 $plannedCount 练 · $source';

  WeeklyScheduleActionResult upsertSessionForDays({
    required Set<int> dayIndices,
    required String title,
    required List<String> exerciseIds,
    required int setsPerExercise,
    required TrainingIntensity intensity,
    int? primaryDayIndex,
    String source = '自定义计划',
  }) {
    final List<int> validDays =
        dayIndices.where((int d) => d >= 0 && d < 7).toSet().toList()..sort();
    if (validDays.isEmpty) {
      return WeeklyScheduleActionResult(
        schedule: this,
        message: '请至少选择一天训练日',
        changed: false,
      );
    }

    final List<String> validExercises = <String>[];
    for (final String id in exerciseIds) {
      if (ExerciseCatalog.byId(id) != null && !validExercises.contains(id)) {
        validExercises.add(id);
      }
    }
    if (validExercises.isEmpty) {
      return WeeklyScheduleActionResult(
        schedule: this,
        message: '请至少从动作库选择 1 个动作',
        changed: false,
      );
    }

    final int clampedSets = setsPerExercise.clamp(1, 6);
    final int estimatedMins = estimateSessionMinutes(
      exerciseCount: validExercises.length,
      setsPerExercise: clampedSets,
      intensity: intensity,
      recentFeeling: recentFeeling,
    );
    final int targetPrimary =
        primaryDayIndex != null && validDays.contains(primaryDayIndex)
        ? primaryDayIndex
        : validDays.first;
    final String cleanTitle = title.trim().isEmpty
        ? '周${kWeekDayLabels[targetPrimary]}自定义训练'
        : title.trim();

    final List<WorkoutSessionPlan?> updated = List<WorkoutSessionPlan?>.from(
      days,
    );
    for (final int day in validDays) {
      updated[day] = WorkoutSessionPlan(
        dayIndex: day,
        title: cleanTitle,
        estimatedMinutes: estimatedMins,
        exerciseIds: List<String>.unmodifiable(validExercises),
        setsPerExercise: clampedSets,
      );
    }

    final String dayText = validDays.length == 1
        ? '周${kWeekDayLabels[validDays.first]}'
        : '${validDays.length} 个训练日';

    return WeeklyScheduleActionResult(
      schedule: copyWith(days: updated, source: source, planApplied: true),
      message: '已保存「$cleanTitle」至$dayText',
      changed: true,
      nextSelectedDayIndex: targetPrimary,
    );
  }

  WeeklyScheduleActionResult setDayAsRest(
    int dayIndex, {
    String source = '自定义计划',
  }) {
    if (dayIndex < 0 || dayIndex >= 7) {
      return WeeklyScheduleActionResult(
        schedule: this,
        message: '日期无效',
        changed: false,
      );
    }
    if (days[dayIndex] == null) {
      return WeeklyScheduleActionResult(
        schedule: this,
        message: '周${kWeekDayLabels[dayIndex]}本来就是休息日',
        changed: false,
      );
    }

    final List<WorkoutSessionPlan?> updated = List<WorkoutSessionPlan?>.from(
      days,
    );
    updated[dayIndex] = null;

    return WeeklyScheduleActionResult(
      schedule: copyWith(days: updated, source: source, planApplied: true),
      message: '周${kWeekDayLabels[dayIndex]}已设为休息日',
      changed: true,
      nextSelectedDayIndex: dayIndex,
    );
  }

  WeeklyScheduleActionResult applyTemplateSchedule({
    required Map<int, WorkoutSessionPlan> sessionsByDay,
    required String templateTitle,
    String source = '自定义计划',
  }) {
    if (sessionsByDay.isEmpty) {
      return WeeklyScheduleActionResult(
        schedule: this,
        message: '模板内容为空，未应用',
        changed: false,
      );
    }

    final List<WorkoutSessionPlan?> updated = List<WorkoutSessionPlan?>.filled(
      7,
      null,
    );
    sessionsByDay.forEach((int dayIndex, WorkoutSessionPlan session) {
      if (dayIndex >= 0 && dayIndex < 7 && session.exerciseIds.isNotEmpty) {
        updated[dayIndex] = _withDayIndex(session, dayIndex);
      }
    });

    final int focusDay = updated[kTodayDayIndex] != null
        ? kTodayDayIndex
        : updated.indexWhere((WorkoutSessionPlan? s) => s != null);

    return WeeklyScheduleActionResult(
      schedule: copyWith(days: updated, source: source, planApplied: true),
      message: '已套用「$templateTitle」，可随时继续微调',
      changed: true,
      nextSelectedDayIndex: focusDay >= 0 ? focusDay : kTodayDayIndex,
    );
  }

  WeeklyScheduleState replaceUpcomingSessions({
    required Map<int, WorkoutSessionPlan> upcomingByDay,
    required String source,
  }) {
    final List<WorkoutSessionPlan?> updated = List<WorkoutSessionPlan?>.from(
      days,
    );
    for (int i = kTodayDayIndex; i < 7; i += 1) {
      if (completedDays.contains(i)) {
        continue;
      }
      final WorkoutSessionPlan? incoming = upcomingByDay[i];
      updated[i] = incoming == null ? null : _withDayIndex(incoming, i);
    }
    return copyWith(days: updated, source: source, planApplied: true);
  }

  WeeklyScheduleState copyWith({
    String? weekLabel,
    String? source,
    List<WorkoutSessionPlan?>? days,
    Set<int>? completedDays,
    bool? planApplied,
    String? recentFeeling,
  }) {
    return WeeklyScheduleState(
      weekLabel: weekLabel ?? this.weekLabel,
      source: source ?? this.source,
      days: days != null
          ? List<WorkoutSessionPlan?>.unmodifiable(days)
          : this.days,
      completedDays: completedDays != null
          ? Set<int>.unmodifiable(completedDays)
          : this.completedDays,
      planApplied: planApplied ?? this.planApplied,
      recentFeeling: recentFeeling ?? this.recentFeeling,
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
    'weekLabel': weekLabel,
    'source': source,
    'planApplied': planApplied,
    'recentFeeling': recentFeeling,
    'completedDays': completedDays.toList(),
    'days': days
        .map(
          (WorkoutSessionPlan? session) => session == null
              ? null
              : <String, dynamic>{
                  'dayIndex': session.dayIndex,
                  'title': session.title,
                  'estimatedMinutes': session.estimatedMinutes,
                  'exerciseIds': session.exerciseIds,
                  'setsPerExercise': session.setsPerExercise,
                },
        )
        .toList(),
  };

  static WorkoutSessionPlan _withDayIndex(
    WorkoutSessionPlan session,
    int dayIndex,
  ) {
    return WorkoutSessionPlan(
      dayIndex: dayIndex,
      title: session.title,
      estimatedMinutes: session.estimatedMinutes,
      exerciseIds: session.exerciseIds,
      setsPerExercise: session.setsPerExercise,
    );
  }
}

int estimateSessionMinutes({
  required int exerciseCount,
  required int setsPerExercise,
  required TrainingIntensity intensity,
  String? recentFeeling,
}) {
  final int restSeconds =
      intensity.restSeconds + (recentFeeling == 'tired' ? 15 : 0);
  final double rawMinutes =
      5 + (exerciseCount * setsPerExercise * (45 + restSeconds)) / 60.0;
  return rawMinutes.round().clamp(10, 75);
}

List<ExerciseEntry> resolveSessionExercises(WorkoutSessionPlan session) {
  return session.exerciseIds
      .map(ExerciseCatalog.byId)
      .whereType<ExerciseEntry>()
      .toList(growable: false);
}

Set<String> heroHotPartsForSession(WorkoutSessionPlan session) {
  final Set<String> parts = <String>{};
  for (final ExerciseEntry item in resolveSessionExercises(session)) {
    parts.addAll(item.primaryParts);
  }
  return parts;
}

MuscleMapSide heroSideForSession(WorkoutSessionPlan session) {
  final List<ExerciseEntry> items = resolveSessionExercises(session);
  if (items.isEmpty) {
    return MuscleMapSide.front;
  }
  final int backCount = items
      .where((ExerciseEntry item) => item.defaultSide == MuscleMapSide.back)
      .length;
  return backCount > items.length / 2
      ? MuscleMapSide.back
      : MuscleMapSide.front;
}

String heroMuscleGroupSummary(WorkoutSessionPlan session) {
  final List<String> labels = <String>[];
  for (final ExerciseEntry item in resolveSessionExercises(session)) {
    if (!labels.contains(item.muscleGroupLabel)) {
      labels.add(item.muscleGroupLabel);
    }
  }
  return labels.isEmpty ? '全身' : labels.take(3).join(' · ');
}

String heroEquipmentSummary(WorkoutSessionPlan session) {
  final List<String> equipmentIds = <String>[];
  for (final ExerciseEntry item in resolveSessionExercises(session)) {
    for (final String id in item.requiredEquipmentIds) {
      if (!equipmentIds.contains(id)) {
        equipmentIds.add(id);
      }
    }
  }
  if (equipmentIds.isEmpty) {
    return '徒手即可';
  }
  return equipmentIds.map(equipmentLabelById).join('、');
}

int countSessionProfileConflicts(
  WorkoutSessionPlan session,
  UserProfile profile,
) {
  int issues = 0;
  for (final ExerciseEntry item in resolveSessionExercises(session)) {
    final bool missingGear = !item.isSupportedByEquipment(profile.equipmentIds);
    final bool hasLimitationConflict = item
        .conflictingLimitations(profile.limitations)
        .isNotEmpty;
    if (missingGear || hasLimitationConflict) {
      issues += 1;
    }
  }
  return issues;
}
