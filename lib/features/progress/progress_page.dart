import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../app/app_theme.dart';
import '../../app/shell_controller.dart';
import '../../shared/models/fitness_models.dart';
import '../../shared/widgets/muscle_map/muscle_map.dart';
import '../../shared/widgets/xz_option_widgets.dart';
import '../plan/weekly_plan_state.dart';
import 'progress_models.dart';
import 'weight_trend_chart.dart';

class ProgressPage extends StatelessWidget {
  const ProgressPage({super.key, required this.controller});

  final ShellController controller;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colors = theme.colorScheme;
    final XzColors xzColors = context.xzColors;
    final XzShadows xzShadows = context.xzShadows;
    final UserProfile profile = controller.profile;
    final WeeklyScheduleState schedule = controller.weeklySchedule;
    final MuscleHeatState heat = computeMuscleHeatState(controller);
    final List<MilestoneBadge> badges = computeMilestoneBadges(controller);
    final int unlockedCount = badges
        .where((MilestoneBadge b) => b.unlocked)
        .length;
    final WeightTrendSummary weightTrend = computeWeightTrend(
      controller.weightHistory,
    );
    final bool todayDone = schedule.isDayCompleted(kTodayDayIndex);

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(
        XzSpacing.sp5,
        XzSpacing.sp2,
        XzSpacing.sp5,
        120,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: <Widget>[
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      schedule.weekLabel,
                      style: theme.textTheme.bodySmall?.copyWith(fontSize: 13),
                    ),
                    Semantics(
                      identifier: 'page-title-progress',
                      header: true,
                      container: true,
                      child: Text('蜕变', style: theme.textTheme.headlineLarge),
                    ),
                  ],
                ),
              ),
              _GenderSegmentControl(
                gender: profile.gender,
                onChanged: controller.updateGender,
              ),
            ],
          ),
          const SizedBox(height: XzSpacing.sp4),
          Container(
            padding: const EdgeInsets.all(XzSpacing.sp4),
            decoration: BoxDecoration(
              color: xzColors.card,
              borderRadius: BorderRadius.circular(XzRadius.xl),
              boxShadow: xzShadows.level1,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Expanded(
                      child: Container(
                        padding: const EdgeInsets.fromLTRB(8, 10, 8, 8),
                        decoration: BoxDecoration(
                          color: colors.surfaceContainerLow.withValues(
                            alpha: theme.brightness == Brightness.dark
                                ? 0.6
                                : 0.85,
                          ),
                          borderRadius: BorderRadius.circular(XzRadius.lg),
                          border: Border.all(
                            color: colors.outlineVariant.withValues(
                              alpha: 0.55,
                            ),
                          ),
                        ),
                        child: Column(
                          children: <Widget>[
                            SizedBox(
                              height: 208,
                              child: MuscleMap(
                                gender: profile.gender,
                                side: MuscleMapSide.front,
                                hotParts: heat.hotParts,
                                recoverParts: heat.recoverParts,
                                semanticsId: 'progress-muscle-front',
                                semanticsLabel:
                                    '正面肌群热力图，已激活：${heat.hotSummary}，恢复中：${heat.recoverSummary}',
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text('正面', style: theme.textTheme.bodySmall),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: XzSpacing.sp3),
                    Expanded(
                      child: Container(
                        padding: const EdgeInsets.fromLTRB(8, 10, 8, 8),
                        decoration: BoxDecoration(
                          color: colors.surfaceContainerLow.withValues(
                            alpha: theme.brightness == Brightness.dark
                                ? 0.6
                                : 0.85,
                          ),
                          borderRadius: BorderRadius.circular(XzRadius.lg),
                          border: Border.all(
                            color: colors.outlineVariant.withValues(
                              alpha: 0.55,
                            ),
                          ),
                        ),
                        child: Column(
                          children: <Widget>[
                            SizedBox(
                              height: 208,
                              child: MuscleMap(
                                gender: profile.gender,
                                side: MuscleMapSide.back,
                                hotParts: heat.hotParts,
                                recoverParts: heat.recoverParts,
                                semanticsId: 'progress-muscle-back',
                                semanticsLabel:
                                    '背面肌群热力图，已激活：${heat.hotSummary}，恢复中：${heat.recoverSummary}',
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text('背面', style: theme.textTheme.bodySmall),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: XzSpacing.sp3),
                Wrap(
                  alignment: WrapAlignment.center,
                  spacing: 14,
                  runSpacing: 6,
                  children: <Widget>[
                    _LegendItem(color: xzColors.muscleHot, label: '已激活'),
                    _LegendItem(
                      color: xzColors.muscleRecover,
                      hatchColor: xzColors.muscleHatch,
                      label: '恢复中（斜纹）',
                    ),
                    _LegendItem(color: xzColors.muscleIdle, label: '待唤醒'),
                  ],
                ),
                const SizedBox(height: XzSpacing.sp2),
                Semantics(
                  identifier: 'progress-heat-summary',
                  container: true,
                  child: Text(
                    '已激活：${heat.hotSummary}　恢复中：${heat.recoverSummary}',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: colors.onSurfaceVariant,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const SizedBox(height: XzSpacing.sp3),
                Semantics(
                  identifier: 'progress-insight-bar',
                  container: true,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: XzSpacing.sp3,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: colors.surfaceContainer,
                      borderRadius: BorderRadius.circular(XzRadius.md),
                    ),
                    child: Row(
                      children: <Widget>[
                        Expanded(
                          child: Text(
                            todayDone
                                ? '今天练完啦，刚用过的肌群先休息一下。'
                                : '你的节奏很稳，今天这一课正好接上。',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: colors.onSurface,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        TextButton(
                          onPressed: () => controller.selectTab(AppTab.today),
                          style: TextButton.styleFrom(
                            minimumSize: const Size(0, 36),
                            padding: const EdgeInsets.symmetric(horizontal: 10),
                          ),
                          child: const Text('看今日'),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          const XzSectionHeader(title: '一点一点在积累'),
          Row(
            children: <Widget>[
              Expanded(
                child: Container(
                  padding: const EdgeInsets.all(XzSpacing.sp4),
                  decoration: BoxDecoration(
                    color: xzColors.card,
                    borderRadius: BorderRadius.circular(XzRadius.lg),
                    boxShadow: xzShadows.level1,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text('本周计划', style: theme.textTheme.bodySmall),
                      const SizedBox(height: 4),
                      Semantics(
                        identifier: 'progress-week-done',
                        container: true,
                        child: Text(
                          '${schedule.completedCount} / ${schedule.plannedCount} 次',
                          style: xzTabular(theme.textTheme.headlineSmall),
                        ),
                      ),
                      const SizedBox(height: XzSpacing.sp3),
                      Row(
                        children: List<Widget>.generate(
                          math.max(1, schedule.plannedCount),
                          (int idx) {
                            final bool filled = idx < schedule.completedCount;
                            return Expanded(
                              child: Container(
                                height: 6,
                                margin: EdgeInsets.only(
                                  right: idx < schedule.plannedCount - 1
                                      ? 4
                                      : 0,
                                ),
                                decoration: BoxDecoration(
                                  color: filled
                                      ? colors.primaryContainer
                                      : colors.surfaceContainerHighest,
                                  borderRadius: BorderRadius.circular(999),
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: XzSpacing.sp3),
              Expanded(
                child: Container(
                  padding: const EdgeInsets.all(XzSpacing.sp4),
                  decoration: BoxDecoration(
                    color: xzColors.card,
                    borderRadius: BorderRadius.circular(XzRadius.lg),
                    boxShadow: xzShadows.level1,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text('本月累计', style: theme.textTheme.bodySmall),
                      const SizedBox(height: 4),
                      Semantics(
                        identifier: 'progress-month-minutes',
                        container: true,
                        child: Text(
                          '${controller.monthMinutes} 分钟',
                          style: xzTabular(theme.textTheme.headlineSmall),
                        ),
                      ),
                      const SizedBox(height: XzSpacing.sp2),
                      Text(
                        '约 ${(controller.monthMinutes / 60.0).toStringAsFixed(1)} 小时',
                        style: theme.textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          XzSectionHeader(title: '体重趋势', trailing: weightTrend.label),
          Container(
            padding: const EdgeInsets.all(XzSpacing.sp4),
            decoration: BoxDecoration(
              color: xzColors.card,
              borderRadius: BorderRadius.circular(XzRadius.lg),
              boxShadow: xzShadows.level1,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Expanded(
                      child: Semantics(
                        identifier: 'progress-current-weight',
                        container: true,
                        child: Text(
                          '当前 ${profile.weightKg.toStringAsFixed(1)} kg · BMI ${profile.bmi.toStringAsFixed(1)}（${profile.bmiLabel}）',
                          style: xzTabular(theme.textTheme.bodySmall).copyWith(
                            color: colors.onSurfaceVariant,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                    Semantics(
                      identifier: 'progress-weight-trend-label',
                      container: true,
                      child: Text(
                        weightTrend.label,
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: colors.primary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: XzSpacing.sp2),
                WeightTrendChart(entries: controller.weightHistory),
                const SizedBox(height: XzSpacing.sp3),
                Semantics(
                  identifier: 'progress-add-weight-button',
                  button: true,
                  container: true,
                  child: FilledButton.tonalIcon(
                    onPressed: () => unawaited(
                      showWeightLogSheet(context, controller: controller),
                    ),
                    icon: const Icon(Icons.add_rounded, size: 18),
                    label: const Text('记录今天的体重'),
                  ),
                ),
              ],
            ),
          ),
          XzSectionHeader(
            title: '里程碑徽章',
            trailing: '已点亮 $unlockedCount / ${badges.length}',
          ),
          Semantics(
            identifier: 'progress-badge-wall',
            container: true,
            explicitChildNodes: true,
            child: Container(
              padding: const EdgeInsets.all(XzSpacing.sp4),
              decoration: BoxDecoration(
                color: xzColors.card,
                borderRadius: BorderRadius.circular(XzRadius.lg),
                boxShadow: xzShadows.level1,
              ),
              child: GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: badges.length,
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 3,
                  mainAxisSpacing: 14,
                  crossAxisSpacing: 8,
                  childAspectRatio: 0.84,
                ),
                itemBuilder: (BuildContext context, int index) {
                  return _BadgeWallTile(badge: badges[index]);
                },
              ),
            ),
          ),
          const XzSectionHeader(title: '最近训练记录', trailing: '含体感反馈'),
          Semantics(
            identifier: 'progress-history-list',
            container: true,
            explicitChildNodes: true,
            child: controller.workoutLogs.isEmpty
                ? Container(
                    padding: const EdgeInsets.all(XzSpacing.sp4),
                    decoration: BoxDecoration(
                      color: xzColors.card,
                      borderRadius: BorderRadius.circular(XzRadius.lg),
                    ),
                    child: Text(
                      '完成一次训练后，记录会稳稳留在时光轴里。',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                  )
                : XzGroupedCard(
                    children: controller.workoutLogs
                        .take(8)
                        .map((WorkoutLog log) => _WorkoutHistoryRow(log: log))
                        .toList(growable: false),
                  ),
          ),
        ],
      ),
    );
  }
}

class _GenderSegmentControl extends StatelessWidget {
  const _GenderSegmentControl({required this.gender, required this.onChanged});

  final BodyGender gender;
  final ValueChanged<BodyGender> onChanged;

  @override
  Widget build(BuildContext context) {
    final ColorScheme colors = Theme.of(context).colorScheme;
    final XzColors xzColors = context.xzColors;

    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: colors.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: BodyGender.values.map((BodyGender item) {
          final bool active = item == gender;
          return Semantics(
            identifier: 'progress-gender-${item.id}',
            button: true,
            selected: active,
            container: true,
            child: GestureDetector(
              onTap: () => onChanged(item),
              child: AnimatedContainer(
                duration: XzMotion.resolve(context, XzMotion.fast),
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: active ? xzColors.card : Colors.transparent,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  item.label,
                  style: Theme.of(context).textTheme.labelMedium?.copyWith(
                    color: active ? colors.primary : colors.onSurfaceVariant,
                    fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}

class _LegendItem extends StatelessWidget {
  const _LegendItem({
    required this.color,
    required this.label,
    this.hatchColor,
  });

  final Color color;
  final Color? hatchColor;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        SizedBox(
          width: 12,
          height: 12,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(3),
            child: CustomPaint(
              painter: _LegendSwatchPainter(
                fillColor: color,
                hatchColor: hatchColor,
              ),
            ),
          ),
        ),
        const SizedBox(width: 5),
        Text(label, style: Theme.of(context).textTheme.bodySmall),
      ],
    );
  }
}

class _LegendSwatchPainter extends CustomPainter {
  const _LegendSwatchPainter({required this.fillColor, this.hatchColor});

  final Color fillColor;
  final Color? hatchColor;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = fillColor);
    if (hatchColor != null) {
      final Paint p = Paint()
        ..color = hatchColor!
        ..strokeWidth = 1.6;
      canvas.drawLine(Offset(0, size.height), Offset(size.width, 0), p);
      canvas.drawLine(
        Offset(-size.width / 2, size.height),
        Offset(size.width / 2, 0),
        p,
      );
      canvas.drawLine(
        Offset(size.width / 2, size.height),
        Offset(size.width * 1.5, 0),
        p,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _LegendSwatchPainter oldDelegate) {
    return oldDelegate.fillColor != fillColor ||
        oldDelegate.hatchColor != hatchColor;
  }
}

class _BadgeWallTile extends StatelessWidget {
  const _BadgeWallTile({required this.badge});

  final MilestoneBadge badge;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colors = theme.colorScheme;

    return Semantics(
      identifier: 'progress-badge-${badge.id}',
      container: true,
      label:
          '${badge.name}，${badge.unlocked ? '已解锁' : '未解锁'}，${badge.conditionText}',
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: <Widget>[
          SizedBox(
            width: 52,
            height: 52,
            child: badge.unlocked
                ? Container(
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: colors.secondaryContainer,
                    ),
                    child: Icon(
                      badge.icon,
                      size: 24,
                      color: colors.onSecondaryContainer,
                    ),
                  )
                : CustomPaint(
                    painter: _DashedCirclePainter(color: colors.outline),
                    child: Center(
                      child: Icon(
                        badge.icon,
                        size: 22,
                        color: colors.onSurfaceVariant.withValues(alpha: 0.55),
                      ),
                    ),
                  ),
          ),
          const SizedBox(height: 6),
          Text(
            badge.name,
            style: theme.textTheme.labelMedium?.copyWith(
              color: badge.unlocked
                  ? colors.onSurface
                  : colors.onSurfaceVariant,
              fontWeight: badge.unlocked ? FontWeight.w700 : FontWeight.w500,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 2),
          Text(
            badge.conditionText,
            style: theme.textTheme.bodySmall?.copyWith(
              fontSize: 10.5,
              height: 1.25,
            ),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}

class _DashedCirclePainter extends CustomPainter {
  const _DashedCirclePainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final Offset center = Offset(size.width / 2, size.height / 2);
    final double radius = math.min(size.width, size.height) / 2 - 1.5;
    final Paint paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6
      ..color = color;

    const int dashes = 14;
    const double sweep = (math.pi * 2) / dashes;
    for (int i = 0; i < dashes; i += 1) {
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        i * sweep,
        sweep * 0.55,
        false,
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _DashedCirclePainter oldDelegate) =>
      oldDelegate.color != color;
}

class _WorkoutHistoryRow extends StatelessWidget {
  const _WorkoutHistoryRow({required this.log});

  final WorkoutLog log;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colors = theme.colorScheme;
    final XzColors xzColors = context.xzColors;
    final String? feelingText = feelingBadgeLabel(log.feeling);

    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: XzSpacing.sp4,
        vertical: 12,
      ),
      child: Row(
        children: <Widget>[
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: xzColors.primarySoft,
              borderRadius: BorderRadius.circular(XzRadius.sm),
            ),
            child: Icon(
              Icons.check_rounded,
              size: 20,
              color: xzColors.onPrimarySoft,
            ),
          ),
          const SizedBox(width: XzSpacing.sp3),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(log.sessionTitle, style: theme.textTheme.titleSmall),
                const SizedBox(height: 2),
                Text(
                  '${log.dateIso} · ${log.durationMinutes} 分钟 · ${log.completedSets} 组',
                  style: xzTabular(theme.textTheme.bodySmall),
                ),
              ],
            ),
          ),
          if (feelingText != null)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: xzColors.secondarySoft,
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                '体感 $feelingText',
                style: theme.textTheme.labelSmall?.copyWith(
                  color: xzColors.onSecondarySoft,
                  fontWeight: FontWeight.w700,
                ),
              ),
            )
          else
            Text(
              '已完成',
              style: theme.textTheme.labelSmall?.copyWith(
                color: colors.onSurfaceVariant,
              ),
            ),
        ],
      ),
    );
  }
}
