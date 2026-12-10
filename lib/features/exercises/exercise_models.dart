import 'package:flutter/foundation.dart';

import '../../fixtures/fitness_fixtures.dart';
import '../../shared/models/fitness_models.dart';
import '../../shared/widgets/muscle_map/muscle_map_geometry.dart';

enum ExerciseCategoryType {
  strength(id: 'strength', label: '力量'),
  bodyweight(id: 'bodyweight', label: '自重'),
  timed(id: 'timed', label: '计时');

  const ExerciseCategoryType({required this.id, required this.label});

  final String id;
  final String label;
}

enum ExerciseDifficulty {
  beginner(id: 'beginner', label: '入门'),
  intermediate(id: 'intermediate', label: '进阶'),
  advanced(id: 'advanced', label: '挑战');

  const ExerciseDifficulty({required this.id, required this.label});

  final String id;
  final String label;
}

@immutable
class ExerciseEntry {
  const ExerciseEntry({
    required this.id,
    required this.name,
    required this.muscleGroupId,
    required this.primaryParts,
    this.secondaryParts = const <String>[],
    required this.defaultSide,
    required this.requiredEquipmentIds,
    required this.difficulty,
    required this.exerciseType,
    required this.defaultReps,
    required this.unit,
    this.avoidLimitations = const <BodyLimitation>[],
    this.jointCautionTags = const <String>[],
    required this.steps,
    required this.commonMistakes,
    required this.tip,
    required this.alternativeIds,
  });

  final String id;
  final String name;
  final String muscleGroupId;
  final List<String> primaryParts;
  final List<String> secondaryParts;
  final MuscleMapSide defaultSide;
  final List<String> requiredEquipmentIds;
  final ExerciseDifficulty difficulty;
  final ExerciseCategoryType exerciseType;
  final int defaultReps;
  final String unit;
  final List<BodyLimitation> avoidLimitations;
  final List<String> jointCautionTags;
  final List<String> steps;
  final List<String> commonMistakes;
  final String tip;
  final List<String> alternativeIds;

  Set<String> get primaryPartSet => primaryParts.toSet();

  Set<String> get secondaryPartSet => secondaryParts.toSet();

  List<String> get allAnatomyParts => <String>[
    ...primaryParts,
    ...secondaryParts,
  ];

  String get muscleGroupLabel =>
      kMuscleGroupLabels[muscleGroupId] ?? muscleGroupId;

  String get equipmentSummary {
    if (requiredEquipmentIds.isEmpty) {
      return '徒手';
    }
    return requiredEquipmentIds.map(equipmentLabelById).join(' + ');
  }

  String get repsSummary => '$defaultReps $unit';

  bool isSupportedByEquipment(List<String> ownedEquipmentIds) {
    return requiredEquipmentIds.every(ownedEquipmentIds.contains);
  }

  List<BodyLimitation> conflictingLimitations(
    List<BodyLimitation> userLimitations,
  ) {
    if (avoidLimitations.isEmpty || userLimitations.isEmpty) {
      return const <BodyLimitation>[];
    }
    return avoidLimitations
        .where(userLimitations.contains)
        .toList(growable: false);
  }

  static final RegExp _querySeparatorPattern = RegExp(r'[\s\u3000、，,;；·/+|｜]+');

  bool matchesQuery(String rawQuery) {
    final List<String> tokens = rawQuery
        .trim()
        .toLowerCase()
        .split(_querySeparatorPattern)
        .where((String token) => token.isNotEmpty)
        .toList(growable: false);
    if (tokens.isEmpty) {
      return true;
    }
    final String searchable = <String>[
      name,
      muscleGroupLabel,
      equipmentSummary,
      difficulty.label,
      exerciseType.label,
      ...jointCautionTags,
    ].join(' ').toLowerCase();
    return tokens.every(searchable.contains);
  }
}
