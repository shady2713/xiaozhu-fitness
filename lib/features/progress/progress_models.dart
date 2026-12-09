import 'package:material_ui/material_ui.dart';

import '../../app/shell_controller.dart';
import '../../shared/models/fitness_models.dart';
import '../../shared/widgets/muscle_map/muscle_map_geometry.dart';
import '../exercises/exercise_catalog.dart';
import '../exercises/exercise_models.dart';
import '../plan/weekly_plan_state.dart';

@immutable
class MuscleHeatState {
  const MuscleHeatState({
    required this.hotParts,
    required this.recoverParts,
    required this.hotGroups,
    required this.recoverGroups,
  });

  final Set<String> hotParts;
  final Set<String> recoverParts;
  final List<String> hotGroups;
  final List<String> recoverGroups;

  String get hotSummary => hotGroups.isEmpty ? '暂无' : hotGroups.join('、');

  String get recoverSummary =>
      recoverGroups.isEmpty ? '暂无' : recoverGroups.join('、');
}

@immutable
class MilestoneBadge {
  const MilestoneBadge({
    required this.id,
    required this.name,
    required this.conditionText,
    required this.icon,
    required this.unlocked,
  });

  final String id;
  final String name;
  final String conditionText;
  final IconData icon;
  final bool unlocked;
}

@immutable
class WeightTrendSummary {
  const WeightTrendSummary({
    required this.latestWeightKg,
    required this.deltaKg,
    required this.label,
  });

  final double latestWeightKg;
  final double deltaKg;
  final String label;
}

MuscleHeatState computeMuscleHeatState(ShellController controller) {
  Set<String> partsForDay(int dayIndex) {
    final Set<String> result = <String>{};
    for (final String exId in controller.trainedExerciseIdsForDay(dayIndex)) {
      final ExerciseEntry? entry = ExerciseCatalog.byId(exId);
      if (entry != null) {
        result.addAll(entry.primaryParts);
      }
    }
    return result;
  }

  final Set<String> recover = <String>{
    ...partsForDay(kTodayDayIndex - 1),
    ...partsForDay(kTodayDayIndex),
  };

  final Set<String> allWeek = <String>{};
  for (int i = 0; i < 7; i += 1) {
    allWeek.addAll(partsForDay(i));
  }
  final Set<String> hot = allWeek.difference(recover);

  List<String> groupLabels(Set<String> parts) {
    final List<String> labels = <String>[];
    for (final String part in parts) {
      final String? groupId = kAnatomyPartToGroupId[part];
      if (groupId == null) {
        continue;
      }
      final String label = kMuscleGroupLabels[groupId] ?? groupId;
      if (!labels.contains(label)) {
        labels.add(label);
      }
    }
    return List<String>.unmodifiable(labels);
  }

  return MuscleHeatState(
    hotParts: Set<String>.unmodifiable(hot),
    recoverParts: Set<String>.unmodifiable(recover),
    hotGroups: groupLabels(hot),
    recoverGroups: groupLabels(recover),
  );
}

List<MilestoneBadge> computeMilestoneBadges(ShellController controller) {
  final bool hasFeeling =
      controller.weeklySchedule.recentFeeling != null &&
      controller.weeklySchedule.recentFeeling!.isNotEmpty;
  final bool hasWorkout = controller.workoutLogs.isNotEmpty;

  return <MilestoneBadge>[
    MilestoneBadge(
      id: 'first-workout',
      name: '初次开练',
      conditionText: '完成第一次训练',
      icon: Icons.play_arrow_rounded,
      unlocked: hasWorkout,
    ),
    MilestoneBadge(
      id: 'streak-7',
      name: '七日火花',
      conditionText: '连续打卡 7 天',
      icon: Icons.local_fire_department_rounded,
      unlocked: controller.streakDays >= 7,
    ),
    MilestoneBadge(
      id: 'month-300',
      name: '月练五时',
      conditionText: '本月累计 300 分钟',
      icon: Icons.schedule_rounded,
      unlocked: controller.monthMinutes >= 300,
    ),
    MilestoneBadge(
      id: 'relax-1',
      name: '懂得放松',
      conditionText: '完成一次轻舒缓',
      icon: Icons.spa_outlined,
      unlocked: controller.relaxCount > 0,
    ),
    MilestoneBadge(
      id: 'feeling-1',
      name: '倾听身体',
      conditionText: '记录一次训练体感',
      icon: Icons.favorite_outline_rounded,
      unlocked: hasFeeling,
    ),
    MilestoneBadge(
      id: 'plan-applied',
      name: '同心计划',
      conditionText: '应用一次私教草案',
      icon: Icons.auto_awesome_rounded,
      unlocked: controller.weeklySchedule.planApplied,
    ),
    MilestoneBadge(
      id: 'streak-21',
      name: '二十一日',
      conditionText: '连续打卡 21 天',
      icon: Icons.calendar_today_rounded,
      unlocked: controller.streakDays >= 21,
    ),
    MilestoneBadge(
      id: 'month-600',
      name: '月练十时',
      conditionText: '本月累计 600 分钟',
      icon: Icons.emoji_events_outlined,
      unlocked: controller.monthMinutes >= 600,
    ),
    MilestoneBadge(
      id: 'weight-log',
      name: '稳稳记录',
      conditionText: '新增一次体重记录',
      icon: Icons.trending_down_rounded,
      unlocked: controller.weightLogged,
    ),
  ];
}

WeightTrendSummary computeWeightTrend(List<WeightEntry> entries) {
  if (entries.isEmpty) {
    return const WeightTrendSummary(
      latestWeightKg: 54.0,
      deltaKg: 0,
      label: '近期很平稳',
    );
  }
  final List<WeightEntry> recent = entries.length > 8
      ? entries.sublist(entries.length - 8)
      : entries;
  final double first = recent.first.weightKg;
  final double last = recent.last.weightKg;
  final double delta = last - first;
  final String label = delta.abs() < 0.5
      ? '近期很平稳'
      : '缓缓${delta < 0 ? '下降' : '上升'} ${delta.abs().toStringAsFixed(1)} kg';
  return WeightTrendSummary(latestWeightKg: last, deltaKg: delta, label: label);
}

String? feelingBadgeLabel(String? feeling) {
  return switch (feeling) {
    'easy' => '轻松',
    'right' => '刚好',
    'tired' => '偏累',
    _ => null,
  };
}
