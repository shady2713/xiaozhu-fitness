import '../../fixtures/fitness_fixtures.dart';
import '../../shared/models/fitness_models.dart';
import 'catalog/chest_back_exercises.dart';
import 'catalog/core_glutes_legs_exercises.dart';
import 'catalog/shoulders_arms_exercises.dart';
import 'exercise_models.dart';

abstract final class ExerciseCatalog {
  static const List<ExerciseEntry> all = <ExerciseEntry>[
    ...kChestExercises,
    ...kBackExercises,
    ...kShoulderExercises,
    ...kArmExercises,
    ...kCoreExercises,
    ...kGluteExercises,
    ...kLegExercises,
  ];

  static final Map<String, ExerciseEntry> _byId = <String, ExerciseEntry>{
    for (final ExerciseEntry item in all) item.id: item,
  };

  static ExerciseEntry? byId(String id) => _byId[id];

  static int supportedCount(List<String> ownedEquipmentIds) {
    int count = 0;
    for (final ExerciseEntry item in all) {
      if (item.isSupportedByEquipment(ownedEquipmentIds)) {
        count += 1;
      }
    }
    return count;
  }

  static List<ExerciseEntry> filter({
    String muscleGroupId = 'all',
    required bool ownedEquipmentOnly,
    required List<String> ownedEquipmentIds,
    String query = '',
  }) {
    final String normalizedQuery = query.trim();
    return all
        .where((ExerciseEntry item) {
          if (muscleGroupId != 'all' && item.muscleGroupId != muscleGroupId) {
            return false;
          }
          if (ownedEquipmentOnly &&
              !item.isSupportedByEquipment(ownedEquipmentIds)) {
            return false;
          }
          if (normalizedQuery.isNotEmpty &&
              !item.matchesQuery(normalizedQuery)) {
            return false;
          }
          return true;
        })
        .toList(growable: false);
  }

  static Map<String, List<ExerciseEntry>> groupByMuscle(
    List<ExerciseEntry> items,
  ) {
    final Map<String, List<ExerciseEntry>> grouped =
        <String, List<ExerciseEntry>>{};
    for (final MuscleGroup group in kMuscleGroups) {
      final List<ExerciseEntry> groupItems = items
          .where((ExerciseEntry e) => e.muscleGroupId == group.id)
          .toList(growable: false);
      if (groupItems.isNotEmpty) {
        grouped[group.id] = groupItems;
      }
    }
    return grouped;
  }

  static List<ExerciseEntry> alternativesFor(
    ExerciseEntry exercise, {
    List<String>? ownedEquipmentIds,
    List<BodyLimitation> limitations = const <BodyLimitation>[],
  }) {
    final bool hasLimitations = limitations.isNotEmpty;
    bool isSafe(ExerciseEntry item) =>
        item.conflictingLimitations(limitations).isEmpty;
    bool isOwned(ExerciseEntry item) =>
        ownedEquipmentIds != null &&
        item.isSupportedByEquipment(ownedEquipmentIds);

    final List<ExerciseEntry> candidates = <ExerciseEntry>[];
    final Set<String> seenIds = <String>{exercise.id};
    for (final String altId in exercise.alternativeIds) {
      final ExerciseEntry? entry = _byId[altId];
      if (entry == null || !seenIds.add(entry.id)) {
        continue;
      }
      if (!hasLimitations || isSafe(entry)) {
        candidates.add(entry);
      }
    }

    if (ownedEquipmentIds != null && candidates.length > 1) {
      candidates.sort(
        (ExerciseEntry a, ExerciseEntry b) =>
            (isOwned(b) ? 1 : 0) - (isOwned(a) ? 1 : 0),
      );
    }

    final int targetCount = hasLimitations ? 3 : 2;
    if (candidates.length < targetCount) {
      final List<ExerciseEntry> fallbackPool = <ExerciseEntry>[];
      for (final ExerciseEntry item in all) {
        if (item.muscleGroupId != exercise.muscleGroupId ||
            seenIds.contains(item.id)) {
          continue;
        }
        if (hasLimitations && !isSafe(item)) {
          continue;
        }
        fallbackPool.add(item);
      }

      if (ownedEquipmentIds != null && fallbackPool.length > 1) {
        fallbackPool.sort(
          (ExerciseEntry a, ExerciseEntry b) =>
              (isOwned(b) ? 1 : 0) - (isOwned(a) ? 1 : 0),
        );
      }

      for (final ExerciseEntry fallback in fallbackPool) {
        candidates.add(fallback);
        seenIds.add(fallback.id);
        if (candidates.length >= 3) {
          break;
        }
      }
    }

    return List<ExerciseEntry>.unmodifiable(candidates);
  }
}
