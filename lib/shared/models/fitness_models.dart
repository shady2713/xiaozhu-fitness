import 'package:flutter/foundation.dart';

enum BodyGender {
  female(id: 'female', label: '女'),
  male(id: 'male', label: '男');

  const BodyGender({required this.id, required this.label});

  final String id;
  final String label;

  static BodyGender fromId(String? id) {
    return BodyGender.values.firstWhere(
      (BodyGender value) => value.id == id,
      orElse: () => BodyGender.female,
    );
  }
}

enum FitnessGoal {
  tone(id: 'tone', label: '塑形紧致', description: '力量为主，穿插轻有氧'),
  fatloss(id: 'fatloss', label: '轻松减脂', description: '循环训练，节奏紧凑一些'),
  strength(id: 'strength', label: '增肌增力', description: '渐进加重，组间休息稍长'),
  health(id: 'health', label: '舒缓健康', description: '体态与活动度优先');

  const FitnessGoal({
    required this.id,
    required this.label,
    required this.description,
  });

  final String id;
  final String label;
  final String description;

  static FitnessGoal fromId(String? id) {
    return FitnessGoal.values.firstWhere(
      (FitnessGoal value) => value.id == id,
      orElse: () => FitnessGoal.tone,
    );
  }
}

enum TrainingIntensity {
  gentle(
    id: 'gentle',
    label: '温和',
    description: '全程能完整说话',
    sets: 2,
    restSeconds: 60,
  ),
  moderate(
    id: 'moderate',
    label: '适中',
    description: '微喘，仍能说短句',
    sets: 3,
    restSeconds: 75,
  ),
  push(
    id: 'push',
    label: '挑战',
    description: '每组末尾接近吃力',
    sets: 4,
    restSeconds: 105,
  );

  const TrainingIntensity({
    required this.id,
    required this.label,
    required this.description,
    required this.sets,
    required this.restSeconds,
  });

  final String id;
  final String label;
  final String description;
  final int sets;
  final int restSeconds;

  static TrainingIntensity fromId(String? id) {
    return TrainingIntensity.values.firstWhere(
      (TrainingIntensity value) => value.id == id,
      orElse: () => TrainingIntensity.moderate,
    );
  }
}

enum BodyLimitation {
  knee(id: 'knee', label: '膝关节', guardTip: '避开跳跃与深屈膝'),
  lowback(id: 'lowback', label: '下背部', guardTip: '避开俯身大负重'),
  shoulder(id: 'shoulder', label: '肩部', guardTip: '避开过顶推举与大幅外展'),
  neck(id: 'neck', label: '颈椎', guardTip: '避免耸肩与仰头代偿'),
  wrist(id: 'wrist', label: '手腕', guardTip: '减少直腕撑地');

  const BodyLimitation({
    required this.id,
    required this.label,
    required this.guardTip,
  });

  final String id;
  final String label;
  final String guardTip;

  static BodyLimitation? tryFromId(String? id) {
    for (final BodyLimitation item in BodyLimitation.values) {
      if (item.id == id) {
        return item;
      }
    }
    return null;
  }
}

enum TrainingScene {
  home(
    id: 'home',
    label: '居家角落',
    defaultEquipmentIds: <String>['mat', 'dumbbell', 'band'],
  ),
  gym(
    id: 'gym',
    label: '健身房',
    defaultEquipmentIds: <String>[
      'mat',
      'dumbbell',
      'band',
      'bench',
      'barbell',
      'cable',
      'machine',
      'pullup',
    ],
  ),
  travel(
    id: 'travel',
    label: '办公室 / 出差',
    defaultEquipmentIds: <String>['band'],
  ),
  body(id: 'body', label: '纯徒手', defaultEquipmentIds: <String>[]),
  custom(id: 'custom', label: '自定义', defaultEquipmentIds: <String>[]);

  const TrainingScene({
    required this.id,
    required this.label,
    required this.defaultEquipmentIds,
  });

  final String id;
  final String label;
  final List<String> defaultEquipmentIds;

  static List<TrainingScene> get presetOptions => const <TrainingScene>[
    TrainingScene.home,
    TrainingScene.gym,
    TrainingScene.travel,
    TrainingScene.body,
  ];

  static TrainingScene fromId(String? id) {
    return TrainingScene.values.firstWhere(
      (TrainingScene value) => value.id == id,
      orElse: () => TrainingScene.home,
    );
  }

  static TrainingScene inferFromEquipment(List<String> equipmentIds) {
    final Set<String> owned = equipmentIds.toSet();
    for (final TrainingScene preset in presetOptions) {
      final Set<String> target = preset.defaultEquipmentIds.toSet();
      if (target.length == owned.length && target.containsAll(owned)) {
        return preset;
      }
    }
    return TrainingScene.custom;
  }
}

@immutable
class AvatarConfig {
  const AvatarConfig.preset(this.presetId)
    : type = 'preset',
      customBase64 = null;

  const AvatarConfig.custom(this.customBase64, {this.presetId = 'dawn'})
    : type = 'custom';

  const AvatarConfig({
    required this.type,
    required this.presetId,
    this.customBase64,
  });

  final String type;
  final String presetId;
  final String? customBase64;

  bool get isCustom =>
      type == 'custom' && customBase64 != null && customBase64!.isNotEmpty;

  Map<String, dynamic> toJson() => <String, dynamic>{
    'type': type,
    'presetId': presetId,
    'customBase64': customBase64,
  };

  factory AvatarConfig.fromJson(Map<String, dynamic>? json) {
    if (json == null) {
      return const AvatarConfig.preset('dawn');
    }
    final String type = json['type'] is String
        ? json['type'] as String
        : 'preset';
    final String presetId = json['presetId'] is String
        ? json['presetId'] as String
        : 'dawn';
    final String? customBase64 = json['customBase64'] is String
        ? json['customBase64'] as String
        : null;
    if (type == 'custom' && customBase64 != null && customBase64.isNotEmpty) {
      return AvatarConfig.custom(customBase64, presetId: presetId);
    }
    return AvatarConfig.preset(presetId);
  }
}

@immutable
class UserProfile {
  const UserProfile({
    required this.nickname,
    required this.signature,
    required this.gender,
    required this.age,
    required this.heightCm,
    required this.weightKg,
    required this.goal,
    required this.intensity,
    required this.limitations,
    required this.limitationNote,
    required this.scene,
    required this.equipmentIds,
    required this.avatar,
    required this.onboardingCompleted,
  });

  final String nickname;
  final String signature;
  final BodyGender gender;
  final int age;
  final double heightCm;
  final double weightKg;
  final FitnessGoal goal;
  final TrainingIntensity intensity;
  final List<BodyLimitation> limitations;
  final String limitationNote;
  final TrainingScene scene;
  final List<String> equipmentIds;
  final AvatarConfig avatar;
  final bool onboardingCompleted;

  double get bmi => calculateBmi(heightCm: heightCm, weightKg: weightKg);

  String get bmiLabel => classifyBmi(bmi);

  String get limitationSummary {
    if (limitations.isEmpty) {
      return '无特别限制';
    }
    return limitations.map((BodyLimitation item) => item.label).join('、');
  }

  String get guardSummary {
    if (limitations.isEmpty) {
      return '全程以关节舒适为先';
    }
    return limitations.map((BodyLimitation item) => item.guardTip).join('；');
  }

  String get equipmentCountLabel {
    if (equipmentIds.isEmpty) {
      return '仅徒手';
    }
    return '${equipmentIds.length} 件';
  }

  static double calculateBmi({
    required double heightCm,
    required double weightKg,
  }) {
    if (!heightCm.isFinite ||
        !weightKg.isFinite ||
        heightCm <= 0 ||
        weightKg <= 0) {
      return 0;
    }
    final double meters = heightCm / 100.0;
    return weightKg / (meters * meters);
  }

  static String classifyBmi(double bmi) {
    if (bmi <= 0 || !bmi.isFinite) {
      return '待填写';
    }
    if (bmi < 18.5) {
      return '偏轻';
    }
    if (bmi < 24.0) {
      return '健康范围';
    }
    if (bmi < 28.0) {
      return '略高';
    }
    return '偏高';
  }

  static String? validateBodyMetrics({
    required double? heightCm,
    required double? weightKg,
    required int? age,
  }) {
    if (heightCm == null ||
        !heightCm.isFinite ||
        heightCm < 100 ||
        heightCm > 230) {
      return '身高请填 100–230 cm';
    }
    if (weightKg == null ||
        !weightKg.isFinite ||
        weightKg < 30 ||
        weightKg > 250) {
      return '体重请填 30–250 kg';
    }
    if (age == null || age < 12 || age > 100) {
      return '年龄请填 12–100 岁';
    }
    return null;
  }

  UserProfile copyWith({
    String? nickname,
    String? signature,
    BodyGender? gender,
    int? age,
    double? heightCm,
    double? weightKg,
    FitnessGoal? goal,
    TrainingIntensity? intensity,
    List<BodyLimitation>? limitations,
    String? limitationNote,
    TrainingScene? scene,
    List<String>? equipmentIds,
    AvatarConfig? avatar,
    bool? onboardingCompleted,
  }) {
    return UserProfile(
      nickname: nickname ?? this.nickname,
      signature: signature ?? this.signature,
      gender: gender ?? this.gender,
      age: age ?? this.age,
      heightCm: heightCm ?? this.heightCm,
      weightKg: weightKg ?? this.weightKg,
      goal: goal ?? this.goal,
      intensity: intensity ?? this.intensity,
      limitations: limitations != null
          ? List<BodyLimitation>.unmodifiable(limitations)
          : this.limitations,
      limitationNote: limitationNote ?? this.limitationNote,
      scene: scene ?? this.scene,
      equipmentIds: equipmentIds != null
          ? List<String>.unmodifiable(equipmentIds)
          : this.equipmentIds,
      avatar: avatar ?? this.avatar,
      onboardingCompleted: onboardingCompleted ?? this.onboardingCompleted,
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
    'nickname': nickname,
    'signature': signature,
    'gender': gender.id,
    'age': age,
    'heightCm': heightCm,
    'weightKg': weightKg,
    'goal': goal.id,
    'intensity': intensity.id,
    'limitations': limitations.map((BodyLimitation e) => e.id).toList(),
    'limitationNote': limitationNote,
    'scene': scene.id,
    'equipmentIds': equipmentIds,
    'avatar': avatar.toJson(),
    'onboardingCompleted': onboardingCompleted,
  };

  factory UserProfile.fromJson(
    Map<String, dynamic> json, {
    required UserProfile fallback,
  }) {
    final List<BodyLimitation> parsedLimitations =
        json['limitations'] is List<dynamic>
        ? (json['limitations'] as List<dynamic>)
              .map((dynamic e) => BodyLimitation.tryFromId(e?.toString()))
              .whereType<BodyLimitation>()
              .toList()
        : fallback.limitations;

    final List<String> parsedEquipment = json['equipmentIds'] is List<dynamic>
        ? (json['equipmentIds'] as List<dynamic>)
              .map((dynamic e) => e.toString())
              .where((String e) => e.isNotEmpty)
              .toList()
        : fallback.equipmentIds;

    return UserProfile(
      nickname: _readNonEmptyString(json['nickname'], fallback.nickname),
      signature: json['signature'] is String
          ? json['signature'] as String
          : fallback.signature,
      gender: json['gender'] is String
          ? BodyGender.fromId(json['gender'] as String)
          : fallback.gender,
      age: json['age'] is num && (json['age'] as num).isFinite
          ? (json['age'] as num).round()
          : fallback.age,
      heightCm: json['heightCm'] is num && (json['heightCm'] as num).isFinite
          ? (json['heightCm'] as num).toDouble()
          : fallback.heightCm,
      weightKg: json['weightKg'] is num && (json['weightKg'] as num).isFinite
          ? (json['weightKg'] as num).toDouble()
          : fallback.weightKg,
      goal: json['goal'] is String
          ? FitnessGoal.fromId(json['goal'] as String)
          : fallback.goal,
      intensity: json['intensity'] is String
          ? TrainingIntensity.fromId(json['intensity'] as String)
          : fallback.intensity,
      limitations: List<BodyLimitation>.unmodifiable(parsedLimitations),
      limitationNote: json['limitationNote'] is String
          ? json['limitationNote'] as String
          : fallback.limitationNote,
      scene: json['scene'] is String
          ? TrainingScene.fromId(json['scene'] as String)
          : TrainingScene.inferFromEquipment(parsedEquipment),
      equipmentIds: List<String>.unmodifiable(parsedEquipment),
      avatar: json['avatar'] is Map<String, dynamic>
          ? AvatarConfig.fromJson(json['avatar'] as Map<String, dynamic>)
          : fallback.avatar,
      onboardingCompleted: json['onboardingCompleted'] is bool
          ? json['onboardingCompleted'] as bool
          : fallback.onboardingCompleted,
    );
  }
}

@immutable
class EquipmentItem {
  const EquipmentItem({
    required this.id,
    required this.label,
    required this.category,
  });

  final String id;
  final String label;
  final String category;
}

@immutable
class MuscleGroup {
  const MuscleGroup({
    required this.id,
    required this.label,
    required this.anatomyParts,
    required this.defaultSide,
  });

  final String id;
  final String label;
  final List<String> anatomyParts;
  final String defaultSide;
}

@immutable
class ExerciseItem {
  const ExerciseItem({
    required this.id,
    required this.name,
    required this.muscleGroupId,
    required this.anatomyParts,
    required this.defaultSide,
    required this.requiredEquipmentIds,
    required this.difficulty,
    required this.defaultReps,
    required this.unit,
    required this.referenceWeightKg,
    required this.avoidLimitations,
    required this.cues,
    required this.tip,
  });

  final String id;
  final String name;
  final String muscleGroupId;
  final List<String> anatomyParts;
  final String defaultSide;
  final List<String> requiredEquipmentIds;
  final String difficulty;
  final int defaultReps;
  final String unit;
  final double referenceWeightKg;
  final List<BodyLimitation> avoidLimitations;
  final List<String> cues;
  final String tip;

  bool isSupportedByEquipment(List<String> ownedEquipmentIds) {
    return requiredEquipmentIds.every(ownedEquipmentIds.contains);
  }
}

@immutable
class WorkoutSessionPlan {
  const WorkoutSessionPlan({
    required this.dayIndex,
    required this.title,
    required this.estimatedMinutes,
    required this.exerciseIds,
    this.setsPerExercise = 3,
  });

  final int dayIndex;
  final String title;
  final int estimatedMinutes;
  final List<String> exerciseIds;
  final int setsPerExercise;
}

@immutable
class WorkoutPlan {
  const WorkoutPlan({
    required this.id,
    required this.weekLabel,
    required this.sessions,
    required this.source,
  });

  final String id;
  final String weekLabel;
  final List<WorkoutSessionPlan> sessions;
  final String source;

  WorkoutSessionPlan? sessionForDay(int dayIndex) {
    for (final WorkoutSessionPlan session in sessions) {
      if (session.dayIndex == dayIndex) {
        return session;
      }
    }
    return null;
  }
}

@immutable
class WorkoutLog {
  const WorkoutLog({
    required this.id,
    required this.dateIso,
    required this.sessionTitle,
    required this.durationMinutes,
    required this.completedSets,
    required this.exerciseIds,
    this.feeling,
  });

  final String id;
  final String dateIso;
  final String sessionTitle;
  final int durationMinutes;
  final int completedSets;
  final List<String> exerciseIds;
  final String? feeling;
}

@immutable
class WeightEntry {
  const WeightEntry({required this.dateIso, required this.weightKg});

  final String dateIso;
  final double weightKg;

  Map<String, dynamic> toJson() => <String, dynamic>{
    'dateIso': dateIso,
    'weightKg': weightKg,
  };

  factory WeightEntry.fromJson(Map<String, dynamic> json) {
    final double? parsedWeight = json['weightKg'] is num
        ? (json['weightKg'] as num).toDouble()
        : null;
    return WeightEntry(
      dateIso: json['dateIso'] is String ? json['dateIso'] as String : '',
      weightKg:
          parsedWeight != null &&
              parsedWeight.isFinite &&
              parsedWeight >= 30 &&
              parsedWeight <= 250
          ? parsedWeight
          : 54.0,
    );
  }
}

String _readNonEmptyString(Object? value, String fallback) {
  if (value is String && value.trim().isNotEmpty) {
    return value.trim();
  }
  return fallback;
}
