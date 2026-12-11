import 'package:flutter/foundation.dart';

import '../../shared/models/fitness_models.dart';
import '../exercises/exercise_catalog.dart';
import '../exercises/exercise_models.dart';
import '../plan/weekly_plan_state.dart';

@immutable
class DraftExerciseSlot {
  const DraftExerciseSlot({required this.exerciseId, required this.reps});

  final String exerciseId;
  final int reps;

  ExerciseEntry? get entry => ExerciseCatalog.byId(exerciseId);

  DraftExerciseSlot copyWith({String? exerciseId, int? reps}) {
    return DraftExerciseSlot(
      exerciseId: exerciseId ?? this.exerciseId,
      reps: reps ?? this.reps,
    );
  }
}

@immutable
class DraftDayPlan {
  const DraftDayPlan({
    required this.dayIndex,
    required this.title,
    required this.exercises,
  });

  final int dayIndex;
  final String title;
  final List<DraftExerciseSlot> exercises;

  List<String> get exerciseIds =>
      exercises.map((DraftExerciseSlot s) => s.exerciseId).toList();

  DraftDayPlan copyWith({
    int? dayIndex,
    String? title,
    List<DraftExerciseSlot>? exercises,
  }) {
    return DraftDayPlan(
      dayIndex: dayIndex ?? this.dayIndex,
      title: title ?? this.title,
      exercises: exercises != null
          ? List<DraftExerciseSlot>.unmodifiable(exercises)
          : this.exercises,
    );
  }
}

@immutable
class PlanDraft {
  const PlanDraft({
    required this.days,
    required this.setsPerExercise,
    required this.sourceLabel,
    this.applied = false,
    this.sanitizedNote,
  });

  final List<DraftDayPlan> days;
  final int setsPerExercise;
  final String sourceLabel;
  final bool applied;
  final String? sanitizedNote;

  PlanDraft copyWith({
    List<DraftDayPlan>? days,
    int? setsPerExercise,
    String? sourceLabel,
    bool? applied,
    String? sanitizedNote,
  }) {
    return PlanDraft(
      days: days != null ? List<DraftDayPlan>.unmodifiable(days) : this.days,
      setsPerExercise: setsPerExercise ?? this.setsPerExercise,
      sourceLabel: sourceLabel ?? this.sourceLabel,
      applied: applied ?? this.applied,
      sanitizedNote: sanitizedNote ?? this.sanitizedNote,
    );
  }
}

@immutable
class ValidatedDraftResult {
  const ValidatedDraftResult({
    required this.draft,
    required this.replacedCount,
    required this.usedLocalFallback,
    this.truncatedCount = 0,
  });

  final PlanDraft draft;
  final int replacedCount;
  final bool usedLocalFallback;
  final int truncatedCount;
}

class _PlanSlotTemplate {
  const _PlanSlotTemplate({
    required this.dayIndex,
    required this.title,
    required this.muscleGroups,
  });

  final int dayIndex;
  final String title;
  final List<String> muscleGroups;
}

abstract final class CoachPlanEngine {
  static const int maxExercisesPerDay = 6;

  static const List<_PlanSlotTemplate> _defaultTemplates = <_PlanSlotTemplate>[
    _PlanSlotTemplate(
      dayIndex: 2,
      title: '臀腿与核心',
      muscleGroups: <String>['glutes', 'legs', 'core', 'glutes'],
    ),
    _PlanSlotTemplate(
      dayIndex: 4,
      title: '肩背与手臂',
      muscleGroups: <String>['back', 'shoulders', 'chest', 'arms'],
    ),
    _PlanSlotTemplate(
      dayIndex: 5,
      title: '全身轻循环',
      muscleGroups: <String>['legs', 'back', 'chest', 'core'],
    ),
  ];

  static const List<_PlanSlotTemplate> _upperFirstTemplates =
      <_PlanSlotTemplate>[
        _PlanSlotTemplate(
          dayIndex: 2,
          title: '上肢舒展力量',
          muscleGroups: <String>['back', 'chest', 'shoulders', 'arms'],
        ),
        _PlanSlotTemplate(
          dayIndex: 4,
          title: '臀腿与核心',
          muscleGroups: <String>['glutes', 'legs', 'core', 'glutes'],
        ),
        _PlanSlotTemplate(
          dayIndex: 5,
          title: '全身轻循环',
          muscleGroups: <String>['legs', 'back', 'chest', 'core'],
        ),
      ];

  static bool isCompliant(ExerciseEntry entry, UserProfile profile) {
    return entry.isSupportedByEquipment(profile.equipmentIds) &&
        entry.conflictingLimitations(profile.limitations).isEmpty;
  }

  static List<ExerciseEntry> compliantExercisesFor(
    UserProfile profile, {
    String? muscleGroupId,
  }) {
    return ExerciseCatalog.all
        .where((ExerciseEntry item) {
          if (muscleGroupId != null && item.muscleGroupId != muscleGroupId) {
            return false;
          }
          return isCompliant(item, profile);
        })
        .toList(growable: false);
  }

  static List<String> buildWhitelistSpecs(
    UserProfile profile, {
    int maxPerGroup = 6,
  }) {
    final Map<String, int> perGroup = <String, int>{};
    final List<String> specs = <String>[];
    for (final ExerciseEntry item in ExerciseCatalog.all) {
      if (!isCompliant(item, profile)) {
        continue;
      }
      final int count = perGroup[item.muscleGroupId] ?? 0;
      if (count >= maxPerGroup) {
        continue;
      }
      perGroup[item.muscleGroupId] = count + 1;
      specs.add('${item.id}(${item.name}/${item.muscleGroupLabel})');
    }
    return specs;
  }

  static PlanDraft buildLocalDraft({
    required String request,
    required UserProfile profile,
    required Set<int> completedDays,
    String? recentFeeling,
  }) {
    int sets = profile.intensity.sets;
    if (recentFeeling == 'tired') {
      sets -= 1;
    }
    if (RegExp(r'轻松|轻一点|少一点|温和|好累|太累|减量').hasMatch(request)) {
      sets = 2;
    } else if (RegExp(r'加量|挑战|进阶|强化').hasMatch(request)) {
      sets = 4;
    }
    sets = sets.clamp(2, 4);

    final ExerciseDifficulty? preferredDifficulty =
        profile.goal == FitnessGoal.health ||
            profile.intensity == TrainingIntensity.gentle
        ? ExerciseDifficulty.beginner
        : profile.goal == FitnessGoal.strength ||
              profile.intensity == TrainingIntensity.push
        ? ExerciseDifficulty.intermediate
        : null;

    final bool upperFocus = RegExp(r'上肢|肩背|手臂|胸|圆肩').hasMatch(request);
    final List<_PlanSlotTemplate> baseTemplates = upperFocus
        ? _upperFirstTemplates
        : _defaultTemplates;

    final List<_PlanSlotTemplate> activeTemplates = baseTemplates
        .where(
          (_PlanSlotTemplate slot) => !completedDays.contains(slot.dayIndex),
        )
        .toList();
    if (activeTemplates.isEmpty) {
      activeTemplates.add(
        const _PlanSlotTemplate(
          dayIndex: 6,
          title: '全身轻盈维持',
          muscleGroups: <String>['glutes', 'back', 'core', 'legs'],
        ),
      );
    }

    final Set<String> usedAcrossWeek = <String>{};
    final List<DraftDayPlan> days = <DraftDayPlan>[];

    for (final _PlanSlotTemplate template in activeTemplates) {
      final List<DraftExerciseSlot> slots = <DraftExerciseSlot>[];
      final Set<String> usedInDay = <String>{};

      for (final String groupId in template.muscleGroups) {
        final ExerciseEntry? pick = _pickExercise(
          muscleGroupId: groupId,
          profile: profile,
          preferredDifficulty: preferredDifficulty,
          usedInDay: usedInDay,
          usedAcrossWeek: usedAcrossWeek,
        );
        if (pick != null) {
          usedInDay.add(pick.id);
          usedAcrossWeek.add(pick.id);
          slots.add(
            DraftExerciseSlot(
              exerciseId: pick.id,
              reps: _recommendedReps(pick, profile),
            ),
          );
        }
      }

      if (slots.length < 3) {
        for (final ExerciseEntry fallback in ExerciseCatalog.all) {
          if (slots.length >= 3) {
            break;
          }
          if (isCompliant(fallback, profile) &&
              !usedInDay.contains(fallback.id)) {
            usedInDay.add(fallback.id);
            slots.add(
              DraftExerciseSlot(
                exerciseId: fallback.id,
                reps: _recommendedReps(fallback, profile),
              ),
            );
          }
        }
      }

      if (slots.isNotEmpty) {
        days.add(
          DraftDayPlan(
            dayIndex: template.dayIndex,
            title: template.title,
            exercises: List<DraftExerciseSlot>.unmodifiable(slots),
          ),
        );
      }
    }

    return PlanDraft(
      days: List<DraftDayPlan>.unmodifiable(days),
      setsPerExercise: sets,
      sourceLabel: '本地规则编排 · 依据器材、护关节限制与体感',
    );
  }

  static ExerciseEntry? findCompliantSwap({
    required String currentExerciseId,
    required List<String> excludeIds,
    required UserProfile profile,
  }) {
    final ExerciseEntry? current = ExerciseCatalog.byId(currentExerciseId);
    if (current == null) {
      return null;
    }

    final Set<String> excluded = <String>{...excludeIds, current.id};
    final List<ExerciseEntry> all = ExerciseCatalog.all;
    final int currentIndex = all.indexWhere(
      (ExerciseEntry e) => e.id == current.id,
    );

    final List<ExerciseEntry> sameGroupCompliant = all
        .where(
          (ExerciseEntry e) =>
              e.muscleGroupId == current.muscleGroupId &&
              !excluded.contains(e.id) &&
              isCompliant(e, profile),
        )
        .toList(growable: false);

    if (sameGroupCompliant.isEmpty) {
      return null;
    }

    if (currentIndex >= 0) {
      for (final ExerciseEntry candidate in sameGroupCompliant) {
        if (all.indexOf(candidate) > currentIndex) {
          return candidate;
        }
      }
    }
    return sameGroupCompliant.first;
  }

  static ValidatedDraftResult validateAndSanitizeRemoteDraft({
    required Map<String, dynamic> payload,
    required UserProfile profile,
    required Set<int> completedDays,
    required String request,
    String? recentFeeling,
    required String remoteSourceLabel,
  }) {
    final Object? rawDays = payload['days'];
    if (rawDays is! List<dynamic> || rawDays.isEmpty) {
      return ValidatedDraftResult(
        draft: buildLocalDraft(
          request: request,
          profile: profile,
          completedDays: completedDays,
          recentFeeling: recentFeeling,
        ),
        replacedCount: 0,
        usedLocalFallback: true,
      );
    }

    final int sets = payload['sets'] is num
        ? (payload['sets'] as num).round().clamp(2, 5)
        : profile.intensity.sets.clamp(2, 4);

    int replacedCount = 0;
    int truncatedCount = 0;
    final Set<int> seenDayIndices = <int>{};
    final List<DraftDayPlan> validatedDays = <DraftDayPlan>[];

    for (final Object? rawDay in rawDays) {
      if (rawDay is! Map<String, dynamic>) {
        continue;
      }
      final int dayIndex = rawDay['dayIndex'] is num
          ? (rawDay['dayIndex'] as num).round()
          : -1;
      if (dayIndex < kTodayDayIndex ||
          dayIndex > 6 ||
          completedDays.contains(dayIndex) ||
          seenDayIndices.contains(dayIndex)) {
        continue;
      }

      final String title =
          rawDay['title'] is String &&
              (rawDay['title'] as String).trim().isNotEmpty
          ? (rawDay['title'] as String).trim()
          : '个性化训练';
      final Object? rawExercises = rawDay['exercises'];
      if (rawExercises is! List<dynamic> || rawExercises.isEmpty) {
        continue;
      }

      final Set<String> usedInDay = <String>{};
      final List<DraftExerciseSlot> safeSlots = <DraftExerciseSlot>[];

      for (final Object? rawEx in rawExercises) {
        String? rawId;
        int? rawReps;
        if (rawEx is String) {
          rawId = rawEx.trim();
        } else if (rawEx is Map<String, dynamic>) {
          rawId = (rawEx['id'] ?? rawEx['exerciseId'])?.toString().trim();
          if (rawEx['reps'] is num) {
            rawReps = (rawEx['reps'] as num).round();
          }
        }
        if (rawId == null || rawId.isEmpty) {
          continue;
        }

        if (safeSlots.length >= maxExercisesPerDay) {
          truncatedCount += 1;
          continue;
        }

        final ExerciseEntry? catalogEntry = ExerciseCatalog.byId(rawId);
        if (catalogEntry != null &&
            isCompliant(catalogEntry, profile) &&
            !usedInDay.contains(catalogEntry.id)) {
          usedInDay.add(catalogEntry.id);
          safeSlots.add(
            DraftExerciseSlot(
              exerciseId: catalogEntry.id,
              reps: (rawReps ?? _recommendedReps(catalogEntry, profile)).clamp(
                4,
                60,
              ),
            ),
          );
          continue;
        }

        // Hallucinated ID or unsafe/unsupported exercise -> deterministically sanitize.
        replacedCount += 1;
        final ExerciseEntry? replacement = _pickReplacementForInvalid(
          knownEntry: catalogEntry,
          usedInDay: usedInDay,
          profile: profile,
        );
        if (replacement != null) {
          usedInDay.add(replacement.id);
          safeSlots.add(
            DraftExerciseSlot(
              exerciseId: replacement.id,
              reps: _recommendedReps(replacement, profile),
            ),
          );
        }
      }

      if (safeSlots.isNotEmpty) {
        seenDayIndices.add(dayIndex);
        validatedDays.add(
          DraftDayPlan(
            dayIndex: dayIndex,
            title: title,
            exercises: List<DraftExerciseSlot>.unmodifiable(safeSlots),
          ),
        );
      }
    }

    if (validatedDays.isEmpty) {
      return ValidatedDraftResult(
        draft: buildLocalDraft(
          request: request,
          profile: profile,
          completedDays: completedDays,
          recentFeeling: recentFeeling,
        ),
        replacedCount: replacedCount,
        usedLocalFallback: true,
        truncatedCount: truncatedCount,
      );
    }

    validatedDays.sort(
      (DraftDayPlan a, DraftDayPlan b) => a.dayIndex.compareTo(b.dayIndex),
    );

    final List<String> notes = <String>[];
    if (replacedCount > 0) {
      notes.add('防幻觉与护关节校验已自动替换 $replacedCount 个不合规动作');
    }
    if (truncatedCount > 0) {
      notes.add(
        '已按单次轻训练上限（每日最多 $maxExercisesPerDay 个动作）精简超出动作 $truncatedCount 个',
      );
    }
    final String? sanitizedNote = notes.isEmpty ? null : notes.join('；');

    return ValidatedDraftResult(
      draft: PlanDraft(
        days: List<DraftDayPlan>.unmodifiable(validatedDays),
        setsPerExercise: sets,
        sourceLabel: remoteSourceLabel,
        sanitizedNote: sanitizedNote,
      ),
      replacedCount: replacedCount,
      usedLocalFallback: false,
      truncatedCount: truncatedCount,
    );
  }

  static Map<int, WorkoutSessionPlan> toUpcomingSessions({
    required PlanDraft draft,
    required UserProfile profile,
    String? recentFeeling,
  }) {
    final Map<int, WorkoutSessionPlan> map = <int, WorkoutSessionPlan>{};
    for (final DraftDayPlan day in draft.days) {
      final List<String> verifiedIds = <String>[];
      for (final DraftExerciseSlot slot in day.exercises) {
        if (verifiedIds.length >= maxExercisesPerDay) {
          break;
        }
        final ExerciseEntry? entry = ExerciseCatalog.byId(slot.exerciseId);
        if (entry != null &&
            entry.conflictingLimitations(profile.limitations).isEmpty) {
          verifiedIds.add(entry.id);
        }
      }
      if (verifiedIds.isEmpty) {
        continue;
      }
      map[day.dayIndex] = WorkoutSessionPlan(
        dayIndex: day.dayIndex,
        title: day.title,
        estimatedMinutes: estimateSessionMinutes(
          exerciseCount: verifiedIds.length,
          setsPerExercise: draft.setsPerExercise,
          intensity: profile.intensity,
          recentFeeling: recentFeeling,
        ),
        exerciseIds: List<String>.unmodifiable(verifiedIds),
        setsPerExercise: draft.setsPerExercise,
      );
    }
    return map;
  }

  static ExerciseEntry? _pickExercise({
    required String muscleGroupId,
    required UserProfile profile,
    required ExerciseDifficulty? preferredDifficulty,
    required Set<String> usedInDay,
    required Set<String> usedAcrossWeek,
  }) {
    final List<ExerciseEntry> pool = ExerciseCatalog.all
        .where(
          (ExerciseEntry e) =>
              e.muscleGroupId == muscleGroupId &&
              isCompliant(e, profile) &&
              !usedInDay.contains(e.id),
        )
        .toList();
    if (pool.isEmpty) {
      return null;
    }

    if (preferredDifficulty != null) {
      pool.sort((ExerciseEntry a, ExerciseEntry b) {
        final int scoreA = a.difficulty == preferredDifficulty ? 1 : 0;
        final int scoreB = b.difficulty == preferredDifficulty ? 1 : 0;
        return scoreB.compareTo(scoreA);
      });
    }

    for (final ExerciseEntry candidate in pool) {
      if (!usedAcrossWeek.contains(candidate.id)) {
        return candidate;
      }
    }
    return pool.first;
  }

  static ExerciseEntry? _pickReplacementForInvalid({
    required ExerciseEntry? knownEntry,
    required Set<String> usedInDay,
    required UserProfile profile,
  }) {
    if (knownEntry != null) {
      final List<ExerciseEntry> sameGroup = ExerciseCatalog.all
          .where(
            (ExerciseEntry e) =>
                e.muscleGroupId == knownEntry.muscleGroupId &&
                !usedInDay.contains(e.id) &&
                isCompliant(e, profile),
          )
          .toList(growable: false);
      if (sameGroup.isNotEmpty) {
        return sameGroup.first;
      }
    }

    for (final ExerciseEntry fallback in ExerciseCatalog.all) {
      if (!usedInDay.contains(fallback.id) && isCompliant(fallback, profile)) {
        return fallback;
      }
    }
    return null;
  }

  static int _recommendedReps(ExerciseEntry entry, UserProfile profile) {
    if (entry.exerciseType == ExerciseCategoryType.timed) {
      return entry.defaultReps;
    }
    if (profile.goal == FitnessGoal.strength) {
      return (entry.defaultReps - 2).clamp(6, 20);
    }
    if (profile.goal == FitnessGoal.fatloss) {
      return (entry.defaultReps + 2).clamp(8, 25);
    }
    return entry.defaultReps;
  }
}
