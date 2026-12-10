import 'package:flutter/foundation.dart';

import '../../shared/models/fitness_models.dart';
import '../exercises/exercise_catalog.dart';
import '../exercises/exercise_models.dart';
import 'weekly_plan_state.dart';

@immutable
class ManualTemplateDay {
  const ManualTemplateDay({
    required this.dayIndex,
    required this.title,
    required this.exerciseIds,
  });

  final int dayIndex;
  final String title;
  final List<String> exerciseIds;
}

@immutable
class ManualPlanTemplate {
  const ManualPlanTemplate({
    required this.id,
    required this.title,
    required this.tagline,
    required this.frequencyLabel,
    required this.days,
  });

  final String id;
  final String title;
  final String tagline;
  final String frequencyLabel;
  final List<ManualTemplateDay> days;

  Map<int, WorkoutSessionPlan> buildSessions({
    required TrainingIntensity intensity,
    String? recentFeeling,
  }) {
    final Map<int, WorkoutSessionPlan> result = <int, WorkoutSessionPlan>{};
    for (final ManualTemplateDay day in days) {
      final List<String> validIds = day.exerciseIds
          .where((String id) => ExerciseCatalog.byId(id) != null)
          .toList(growable: false);
      if (validIds.isEmpty) {
        continue;
      }
      final int sets = intensity.sets.clamp(1, 6);
      final int estimatedMins = estimateSessionMinutes(
        exerciseCount: validIds.length,
        setsPerExercise: sets,
        intensity: intensity,
        recentFeeling: recentFeeling,
      );
      result[day.dayIndex] = WorkoutSessionPlan(
        dayIndex: day.dayIndex,
        title: day.title,
        estimatedMinutes: estimatedMins,
        exerciseIds: List<String>.unmodifiable(validIds),
        setsPerExercise: sets,
      );
    }
    return result;
  }
}

@immutable
class TemplateFitSummary {
  const TemplateFitSummary({
    required this.missingEquipmentCount,
    required this.limitationConflictCount,
    required this.message,
  });

  final int missingEquipmentCount;
  final int limitationConflictCount;
  final String message;

  bool get isPerfectFit =>
      missingEquipmentCount == 0 && limitationConflictCount == 0;
}

const List<ManualPlanTemplate> kManualPlanTemplates = <ManualPlanTemplate>[
  ManualPlanTemplate(
    id: 'beginner-home-3d',
    title: '新手居家 3 天全身',
    tagline: '隔天轻练 · 徒手与基础居家器材，温和打底',
    frequencyLabel: '每周 3 练',
    days: <ManualTemplateDay>[
      ManualTemplateDay(
        dayIndex: 0,
        title: '全身轻启唤醒',
        exerciseIds: <String>[
          'glute-bridge',
          'box-squat',
          'db-row',
          'dead-bug',
        ],
      ),
      ManualTemplateDay(
        dayIndex: 2,
        title: '臀腿核心轻训',
        exerciseIds: <String>[
          'glute-bridge',
          'wall-sit',
          'standing-glute-kickback',
          'reverse-crunch',
        ],
      ),
      ManualTemplateDay(
        dayIndex: 4,
        title: '上肢舒展力量',
        exerciseIds: <String>[
          'db-floor-press',
          'band-seated-row',
          'band-face-pull',
          'db-curl',
        ],
      ),
    ],
  ),
  ManualPlanTemplate(
    id: 'sculpt-split-4d',
    title: '塑形 4 天上下肢分化',
    tagline: '上下肢交替恢复 · 雕琢肩背与臀腿线条',
    frequencyLabel: '每周 4 练',
    days: <ManualTemplateDay>[
      ManualTemplateDay(
        dayIndex: 0,
        title: '上肢推拉塑形',
        exerciseIds: <String>[
          'db-floor-press',
          'db-row',
          'band-lateral-raise',
          'db-curl',
        ],
      ),
      ManualTemplateDay(
        dayIndex: 2,
        title: '臀腿线条塑形',
        exerciseIds: <String>[
          'band-glute-bridge',
          'box-squat',
          'clamshell',
          'calf-raise',
        ],
      ),
      ManualTemplateDay(
        dayIndex: 3,
        title: '肩背体态紧致',
        exerciseIds: <String>[
          'band-seated-row',
          'band-face-pull',
          'prone-y-raise',
          'band-triceps-pushdown',
        ],
      ),
      ManualTemplateDay(
        dayIndex: 5,
        title: '核心与下肢循环',
        exerciseIds: <String>[
          'dead-bug',
          'hamstring-walkout',
          'single-leg-glute-bridge',
          'band-pallof-press',
        ],
      ),
    ],
  ),
  ManualPlanTemplate(
    id: 'desk-relief-3d',
    title: '久坐轻力量 3 天',
    tagline: '护肩颈护腰背 · 全程低冲击无跳跃',
    frequencyLabel: '每周 3 练',
    days: <ManualTemplateDay>[
      ManualTemplateDay(
        dayIndex: 0,
        title: '开肩挺背激活',
        exerciseIds: <String>[
          'wall-angel',
          'band-pull-apart',
          'band-face-pull',
          'prone-w-squeeze',
        ],
      ),
      ManualTemplateDay(
        dayIndex: 2,
        title: '髋臀核心唤醒',
        exerciseIds: <String>[
          'glute-bridge',
          'dead-bug',
          'clamshell',
          'calf-raise',
        ],
      ),
      ManualTemplateDay(
        dayIndex: 5,
        title: '全身柔和循环',
        exerciseIds: <String>[
          'box-squat',
          'bird-dog-row',
          'band-chest-press',
          'leg-raise-bent',
        ],
      ),
    ],
  ),
];

TemplateFitSummary evaluateTemplateFit(
  ManualPlanTemplate template,
  UserProfile profile,
) {
  final Set<String> seenIds = <String>{};
  int missingEquipment = 0;
  int limitationConflicts = 0;

  for (final ManualTemplateDay day in template.days) {
    for (final String id in day.exerciseIds) {
      if (!seenIds.add(id)) {
        continue;
      }
      final ExerciseEntry? entry = ExerciseCatalog.byId(id);
      if (entry == null) {
        continue;
      }
      if (!entry.isSupportedByEquipment(profile.equipmentIds)) {
        missingEquipment += 1;
      }
      if (entry.conflictingLimitations(profile.limitations).isNotEmpty) {
        limitationConflicts += 1;
      }
    }
  }

  if (missingEquipment == 0 && limitationConflicts == 0) {
    return const TemplateFitSummary(
      missingEquipmentCount: 0,
      limitationConflictCount: 0,
      message: '完全适配你当前的器材与护关节偏好',
    );
  }

  final List<String> hints = <String>[];
  if (missingEquipment > 0) {
    hints.add('$missingEquipment 个动作需额外器材');
  }
  if (limitationConflicts > 0) {
    hints.add('$limitationConflicts 个动作有伤病提醒');
  }
  return TemplateFitSummary(
    missingEquipmentCount: missingEquipment,
    limitationConflictCount: limitationConflicts,
    message: '${hints.join('、')}，套用后可随时微调替换',
  );
}
