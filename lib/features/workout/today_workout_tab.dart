import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../app/app_theme.dart';
import '../../app/shell_controller.dart';
import '../../fixtures/fitness_fixtures.dart';
import '../../shared/models/fitness_models.dart';
import '../../shared/widgets/muscle_map/muscle_map.dart';
import '../../shared/widgets/xz_option_widgets.dart';
import '../exercises/exercise_models.dart';
import '../plan/day_plan_editor_page.dart';
import '../plan/plan_manager_page.dart';
import '../plan/weekly_plan_state.dart';
import 'relax_player_sheet.dart';
import 'workout_player_page.dart';

class TodayWorkoutTab extends StatelessWidget {
  const TodayWorkoutTab({super.key, required this.controller});

  final ShellController controller;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colors = theme.colorScheme;
    final XzColors xzColors = context.xzColors;
    final XzShadows xzShadows = context.xzShadows;
    final FitnessShellFixture fixture = controller.fixture;
    final UserProfile profile = controller.profile;
    final WeeklyScheduleState schedule = controller.weeklySchedule;
    final int selectedDay = controller.selectedDayIndex;
    final WorkoutSessionPlan? selectedSession = schedule.sessionForDay(
      selectedDay,
    );
    final bool selectedDone =
        selectedSession != null && schedule.isDayCompleted(selectedDay);
    final bool isReady = controller.isReady;
    final String? feedback = controller.lastScheduleFeedback;
    final int todayIndex = controller.todayDayIndex;
    final List<int> weekDayDates = controller.currentWeekDayDates;

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(
        XzSpacing.sp5,
        XzSpacing.sp2,
        XzSpacing.sp5,
        118,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            children: <Widget>[
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: colors.primaryContainer,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  Icons.wb_twilight_rounded,
                  color: colors.onPrimaryContainer,
                  size: 20,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Semantics(
                  identifier: 'app-title',
                  header: true,
                  container: true,
                  child: Text(
                    '小主轻健身',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
              Semantics(
                identifier: 'fixture-badge',
                container: true,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: colors.surfaceContainerHigh,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    fixture.id,
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: XzSpacing.sp3),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: <Widget>[
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Semantics(
                      identifier: 'today-date-heading',
                      container: true,
                      child: Text(
                        controller.todayHeadingLabel,
                        style: theme.textTheme.bodySmall?.copyWith(
                          fontSize: 13,
                        ),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '你好，${profile.nickname}',
                      style: theme.textTheme.headlineSmall,
                    ),
                  ],
                ),
              ),
              Semantics(
                identifier: 'today-streak-badge',
                container: true,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: xzColors.secondarySoft,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Icon(
                        Icons.local_fire_department_rounded,
                        size: 16,
                        color: xzColors.onSecondarySoft,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        '${controller.streakDays} 天',
                        style: xzTabular(theme.textTheme.labelMedium).copyWith(
                          color: xzColors.onSecondarySoft,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: XzSpacing.sp3),
          Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  '${controller.currentWeekLabel} · 每周 ${schedule.plannedCount} 练',
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: XzSpacing.sp2),
              Semantics(
                identifier: 'today-manage-plan-button',
                button: true,
                container: true,
                child: TextButton.icon(
                  onPressed: () => unawaited(
                    openPlanManagerPage(context, controller: controller),
                  ),
                  style: TextButton.styleFrom(
                    backgroundColor: xzColors.primarySoft,
                    foregroundColor: xzColors.onPrimarySoft,
                    minimumSize: const Size(0, 34),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    textStyle: theme.textTheme.labelSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  icon: const Icon(Icons.edit_calendar_rounded, size: 15),
                  label: const Text('排课 / 建计划'),
                ),
              ),
            ],
          ),
          const SizedBox(height: XzSpacing.sp2),
          Semantics(
            identifier: 'today-week-strip',
            container: true,
            explicitChildNodes: true,
            child: Row(
              children: List<Widget>.generate(7, (int index) {
                final bool selected = selectedDay == index;
                final WorkoutSessionPlan? daySession = schedule.sessionForDay(
                  index,
                );
                final bool planned = daySession != null;
                final bool done = planned && schedule.isDayCompleted(index);
                final String statusLabel = done
                    ? '已完成'
                    : !planned
                    ? '休息日'
                    : index == todayIndex
                    ? '今天待练'
                    : daySession.title;
                return Expanded(
                  child: Semantics(
                    identifier: 'today-week-day-$index',
                    button: true,
                    selected: selected,
                    label:
                        '周${kWeekDayLabels[index]}，${weekDayDates[index]} 日，$statusLabel',
                    container: true,
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () => controller.selectWeekDay(index),
                      child: AnimatedContainer(
                        duration: XzMotion.resolve(context, XzMotion.medium),
                        curve: XzMotion.curve,
                        height: 66,
                        margin: const EdgeInsets.symmetric(horizontal: 2),
                        decoration: BoxDecoration(
                          color: selected ? xzColors.card : Colors.transparent,
                          borderRadius: BorderRadius.circular(XzRadius.md),
                          border: selected
                              ? Border.all(color: colors.primary, width: 1.5)
                              : null,
                          boxShadow: selected ? xzShadows.level1 : null,
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: <Widget>[
                            Text(
                              index == todayIndex
                                  ? '今天'
                                  : '周${kWeekDayLabels[index]}',
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: selected
                                    ? colors.primary
                                    : colors.onSurfaceVariant,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '${weekDayDates[index]}',
                              style: xzTabular(theme.textTheme.titleSmall)
                                  .copyWith(
                                    color: selected
                                        ? colors.primary
                                        : colors.onSurface,
                                    fontWeight: FontWeight.w700,
                                  ),
                            ),
                            const SizedBox(height: 3),
                            _WeekDayMark(
                              done: done,
                              isToday: index == todayIndex,
                              planned: planned,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              }),
            ),
          ),
          const SizedBox(height: XzSpacing.sp3),
          _TodayHeroCard(
            controller: controller,
            selectedDayIndex: selectedDay,
            session: selectedSession,
            isDone: selectedDone,
            isReady: isReady,
          ),
          if (feedback != null && feedback.isNotEmpty) ...<Widget>[
            const SizedBox(height: XzSpacing.sp3),
            Semantics(
              identifier: 'today-schedule-feedback',
              container: true,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: XzSpacing.sp3,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: colors.inverseSurface,
                  borderRadius: BorderRadius.circular(XzRadius.md),
                ),
                child: Row(
                  children: <Widget>[
                    Icon(
                      Icons.check_circle_outline_rounded,
                      size: 16,
                      color: colors.onInverseSurface,
                    ),
                    const SizedBox(width: XzSpacing.sp2),
                    Expanded(
                      child: Text(
                        feedback,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colors.onInverseSurface,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
          const XzSectionHeader(title: '5 分钟随手轻舒缓', trailing: '不计压力，做了就好'),
          XzGroupedCard(
            children: <Widget>[
              _RelaxEntryRow(
                semanticsId: 'today-relax-neck',
                icon: Icons.spa_outlined,
                title: kNeckRelaxRoutine.title,
                subtitle: kNeckRelaxRoutine.subtitle,
                onTap: () => unawaited(
                  showRelaxPlayerSheet(
                    context,
                    routine: kNeckRelaxRoutine,
                    controller: controller,
                  ),
                ),
              ),
              _RelaxEntryRow(
                semanticsId: 'today-relax-sleep',
                icon: Icons.bedtime_outlined,
                title: kSleepRelaxRoutine.title,
                subtitle: kSleepRelaxRoutine.subtitle,
                onTap: () => unawaited(
                  showRelaxPlayerSheet(
                    context,
                    routine: kSleepRelaxRoutine,
                    controller: controller,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _TodayHeroCard extends StatelessWidget {
  const _TodayHeroCard({
    required this.controller,
    required this.selectedDayIndex,
    required this.session,
    required this.isDone,
    required this.isReady,
  });

  final ShellController controller;
  final int selectedDayIndex;
  final WorkoutSessionPlan? session;
  final bool isDone;
  final bool isReady;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final XzColors xzColors = context.xzColors;
    final XzShadows xzShadows = context.xzShadows;
    final FitnessShellFixture fixture = controller.fixture;
    final UserProfile profile = controller.profile;
    final bool isDark = theme.brightness == Brightness.dark;
    final int todayIndex = controller.todayDayIndex;
    final List<int> weekDayDates = controller.currentWeekDayDates;
    final bool isToday = selectedDayIndex == todayIndex;
    final bool isMissed = selectedDayIndex < todayIndex && !isDone;
    final WorkoutSessionPlan? activeSession = session;

    final String dayHeading = isToday
        ? '今日训练${isDone ? ' · 已完成' : ''}'
        : '周${kWeekDayLabels[selectedDayIndex]} · ${weekDayDates[selectedDayIndex]} 日${isDone
              ? ' · 已完成'
              : isMissed && activeSession != null
              ? ' · 待补练'
              : ''}';

    final List<ExerciseEntry> exercises = activeSession == null
        ? const <ExerciseEntry>[]
        : resolveSessionExercises(activeSession);
    final Set<String> hotParts = activeSession == null
        ? const <String>{}
        : heroHotPartsForSession(activeSession);
    final MuscleMapSide mapSide = activeSession == null
        ? MuscleMapSide.front
        : heroSideForSession(activeSession);
    final int conflictCount = activeSession == null
        ? 0
        : countSessionProfileConflicts(activeSession, profile);

    final String primaryCtaLabel = activeSession == null
        ? '做 5 分钟舒缓'
        : isDone
        ? '再练一次'
        : isToday
        ? '开始训练'
        : isMissed
        ? '今天补练'
        : '提前开练';

    return Semantics(
      identifier: 'shell-welcome-card',
      container: true,
      explicitChildNodes: true,
      child: Container(
        decoration: BoxDecoration(
          gradient: xzColors.heroGradient,
          borderRadius: BorderRadius.circular(XzRadius.xl),
          boxShadow: xzShadows.level2,
        ),
        clipBehavior: Clip.antiAlias,
        child: Stack(
          children: <Widget>[
            Positioned(
              right: -54,
              top: -36,
              child: IgnorePointer(
                child: ExcludeSemantics(
                  child: Opacity(
                    opacity: isDark ? 0.14 : 0.45,
                    child: SizedBox(
                      width: 240,
                      height: 240,
                      child: CustomPaint(painter: _HeroSunPainter()),
                    ),
                  ),
                ),
              ),
            ),
            Positioned(
              right: 8,
              top: 50,
              width: 114,
              height: 184,
              child: IgnorePointer(
                child: Align(
                  alignment: Alignment.topCenter,
                  child: MuscleMap(
                    gender: profile.gender,
                    side: mapSide,
                    mode: MuscleMapMode.hero,
                    hotParts: hotParts,
                    semanticsId: 'today-hero-muscle-map',
                    semanticsLabel: activeSession == null
                        ? '休息日人体示意图'
                        : '目标肌群预览：${heroMuscleGroupSummary(activeSession)}',
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(XzSpacing.sp5),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: Semantics(
                          identifier: 'today-hero-heading',
                          container: true,
                          child: Text(
                            activeSession == null
                                ? '$dayHeading · 休息日'
                                : '$dayHeading · ${heroMuscleGroupSummary(activeSession)}',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: xzColors.onHeroVariant,
                              fontWeight: FontWeight.w700,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ),
                      const SizedBox(width: XzSpacing.sp2),
                      Semantics(
                        identifier: 'daily-goal-chip',
                        container: true,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: xzColors.card.withValues(alpha: 0.68),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            '每日轻目标 ${fixture.dailyGoalMinutes} 分钟',
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: xzColors.onHero,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: XzSpacing.sp3),
                  Padding(
                    padding: const EdgeInsets.only(right: 116),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Semantics(
                          identifier: 'today-hero-title',
                          container: true,
                          child: Text(
                            activeSession?.title ?? '让身体慢慢充电',
                            style: theme.textTheme.headlineMedium?.copyWith(
                              color: xzColors.onHero,
                            ),
                          ),
                        ),
                        const SizedBox(height: XzSpacing.sp2),
                        if (activeSession != null) ...<Widget>[
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.baseline,
                            textBaseline: TextBaseline.alphabetic,
                            children: <Widget>[
                              Text(
                                '${activeSession.estimatedMinutes}',
                                style: xzTabular(
                                  theme.textTheme.displayMedium,
                                ).copyWith(color: xzColors.onHero, height: 1.0),
                              ),
                              const SizedBox(width: 6),
                              Expanded(
                                child: Text(
                                  '分钟 · ${activeSession.exerciseIds.length} 动作 · ${activeSession.setsPerExercise} 组',
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    color: xzColors.onHero,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: XzSpacing.sp2),
                          Semantics(
                            identifier: 'today-hero-exercises',
                            container: true,
                            child: Text(
                              exercises
                                  .map((ExerciseEntry e) => e.name)
                                  .join(' · '),
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: xzColors.onHero,
                                fontWeight: FontWeight.w600,
                              ),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          const SizedBox(height: XzSpacing.sp2),
                          _HeroFactLine(
                            icon: Icons.shield_outlined,
                            text: profile.guardSummary,
                            color: xzColors.onHeroVariant,
                          ),
                          const SizedBox(height: 4),
                          _HeroFactLine(
                            icon: Icons.fitness_center_rounded,
                            text: heroEquipmentSummary(activeSession),
                            color: xzColors.onHeroVariant,
                          ),
                          if (conflictCount > 0) ...<Widget>[
                            const SizedBox(height: 4),
                            _HeroFactLine(
                              icon: Icons.info_outline_rounded,
                              text: '$conflictCount 个动作与档案不匹配，跟练时可一键替换',
                              color: xzColors.onHero,
                            ),
                          ],
                        ] else ...<Widget>[
                          _HeroFactLine(
                            icon: Icons.spa_outlined,
                            text: '散步、拉伸，或什么都不做，都很好',
                            color: xzColors.onHeroVariant,
                          ),
                          const SizedBox(height: 6),
                          _HeroFactLine(
                            icon: Icons.shield_outlined,
                            text: profile.guardSummary,
                            color: xzColors.onHeroVariant,
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: XzSpacing.sp3),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: XzSpacing.sp3,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: isDark
                          ? const Color(0x24FFE8DA)
                          : const Color(0x78FFFAF4),
                      borderRadius: BorderRadius.circular(XzRadius.md),
                    ),
                    child: Row(
                      children: <Widget>[
                        Expanded(
                          child: Semantics(
                            identifier: 'readiness-status',
                            container: true,
                            child: Text(
                              isReady ? '当前状态：今日已就绪' : '当前状态：待热身启动',
                              style: theme.textTheme.labelMedium?.copyWith(
                                color: xzColors.onHero,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: XzSpacing.sp2),
                        Semantics(
                          identifier: 'readiness-toggle-button',
                          button: true,
                          container: true,
                          child: TextButton(
                            onPressed: controller.toggleReadiness,
                            style: TextButton.styleFrom(
                              backgroundColor: xzColors.card.withValues(
                                alpha: 0.76,
                              ),
                              foregroundColor: xzColors.onHero,
                              minimumSize: const Size(0, 36),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                              ),
                            ),
                            child: Text(isReady ? '重置今日状态' : '标记今日已就绪'),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: XzSpacing.sp3),
                  if (activeSession == null) ...<Widget>[
                    Row(
                      children: <Widget>[
                        Expanded(
                          flex: 3,
                          child: Semantics(
                            identifier: 'today-rest-add-plan-button',
                            button: true,
                            container: true,
                            child: FilledButton.icon(
                              onPressed: () => unawaited(
                                openDayPlanEditor(
                                  context,
                                  controller: controller,
                                  initialDayIndex: selectedDayIndex,
                                ),
                              ),
                              style: FilledButton.styleFrom(
                                backgroundColor: xzColors.heroCta,
                                foregroundColor: xzColors.onHeroCta,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                ),
                              ),
                              icon: const Icon(Icons.add_rounded, size: 18),
                              label: const Text('手动添加训练'),
                            ),
                          ),
                        ),
                        const SizedBox(width: XzSpacing.sp2),
                        Expanded(
                          flex: 2,
                          child: Semantics(
                            identifier: 'today-ai-adjust-button',
                            button: true,
                            container: true,
                            child: FilledButton.tonalIcon(
                              onPressed: () =>
                                  controller.openCoachWithPrompt('帮我排一版本周计划'),
                              style: FilledButton.styleFrom(
                                backgroundColor: isDark
                                    ? const Color(0x29FFE8DA)
                                    : const Color(0x9EFFFAF4),
                                foregroundColor: xzColors.onHero,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                ),
                              ),
                              icon: const Icon(
                                Icons.auto_awesome_rounded,
                                size: 16,
                              ),
                              label: const Text('让 AI 安排'),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: XzSpacing.sp1),
                    Center(
                      child: Semantics(
                        identifier: 'today-start-workout-button',
                        button: true,
                        container: true,
                        child: TextButton.icon(
                          onPressed: () => _handlePrimaryAction(
                            context,
                            activeSession: null,
                            isToday: isToday,
                          ),
                          style: TextButton.styleFrom(
                            foregroundColor: xzColors.onHero,
                            minimumSize: const Size(44, 38),
                          ),
                          icon: const Icon(Icons.spa_outlined, size: 16),
                          label: Text(primaryCtaLabel),
                        ),
                      ),
                    ),
                  ] else ...<Widget>[
                    Row(
                      children: <Widget>[
                        Expanded(
                          flex: 3,
                          child: Semantics(
                            identifier: 'today-start-workout-button',
                            button: true,
                            container: true,
                            child: FilledButton.icon(
                              onPressed: () => _handlePrimaryAction(
                                context,
                                activeSession: activeSession,
                                isToday: isToday,
                              ),
                              style: FilledButton.styleFrom(
                                backgroundColor: xzColors.heroCta,
                                foregroundColor: xzColors.onHeroCta,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                ),
                              ),
                              icon: const Icon(
                                Icons.play_arrow_rounded,
                                size: 18,
                              ),
                              label: Text(primaryCtaLabel),
                            ),
                          ),
                        ),
                        const SizedBox(width: XzSpacing.sp2),
                        Expanded(
                          flex: 2,
                          child: Semantics(
                            identifier: 'today-ai-adjust-button',
                            button: true,
                            container: true,
                            child: FilledButton.tonalIcon(
                              onPressed: () {
                                controller.openCoachWithPrompt(
                                  '帮我调整本周计划，参考「${activeSession.title}」',
                                );
                              },
                              style: FilledButton.styleFrom(
                                backgroundColor: isDark
                                    ? const Color(0x29FFE8DA)
                                    : const Color(0x9EFFFAF4),
                                foregroundColor: xzColors.onHero,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                ),
                              ),
                              icon: const Icon(
                                Icons.auto_awesome_rounded,
                                size: 16,
                              ),
                              label: const Text('AI 调课'),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: XzSpacing.sp1),
                    Wrap(
                      alignment: WrapAlignment.center,
                      spacing: XzSpacing.sp2,
                      children: <Widget>[
                        if (!isDone)
                          isToday
                              ? Semantics(
                                  identifier: 'today-postpone-button',
                                  button: true,
                                  container: true,
                                  child: TextButton(
                                    onPressed: controller.postponeTodaySession,
                                    style: TextButton.styleFrom(
                                      foregroundColor: xzColors.onHero,
                                      minimumSize: const Size(44, 40),
                                    ),
                                    child: const Text(
                                      '顺延到明天',
                                      style: TextStyle(
                                        decoration: TextDecoration.underline,
                                      ),
                                    ),
                                  ),
                                )
                              : Semantics(
                                  identifier: 'today-move-to-today-button',
                                  button: true,
                                  container: true,
                                  child: TextButton(
                                    onPressed: () => controller.moveDayToToday(
                                      selectedDayIndex,
                                    ),
                                    style: TextButton.styleFrom(
                                      foregroundColor: xzColors.onHero,
                                      minimumSize: const Size(44, 40),
                                    ),
                                    child: const Text(
                                      '移到今天开练',
                                      style: TextStyle(
                                        decoration: TextDecoration.underline,
                                      ),
                                    ),
                                  ),
                                ),
                        Semantics(
                          identifier: 'today-edit-day-button',
                          button: true,
                          container: true,
                          child: TextButton(
                            onPressed: () => unawaited(
                              openDayPlanEditor(
                                context,
                                controller: controller,
                                initialDayIndex: selectedDayIndex,
                              ),
                            ),
                            style: TextButton.styleFrom(
                              foregroundColor: xzColors.onHero,
                              minimumSize: const Size(44, 40),
                            ),
                            child: const Text(
                              '编辑本日',
                              style: TextStyle(
                                decoration: TextDecoration.underline,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _handlePrimaryAction(
    BuildContext context, {
    required WorkoutSessionPlan? activeSession,
    required bool isToday,
  }) {
    if (activeSession == null) {
      unawaited(
        showRelaxPlayerSheet(
          context,
          routine: kSleepRelaxRoutine,
          controller: controller,
        ),
      );
      return;
    }

    WorkoutSessionPlan targetSession = activeSession;
    if (!isToday && !isDone) {
      final WeeklyScheduleActionResult moved = controller.moveDayToToday(
        selectedDayIndex,
      );
      if (moved.changed) {
        targetSession =
            controller.weeklySchedule.sessionForDay(controller.todayDayIndex) ??
            activeSession;
      }
    }

    if (!controller.isReady) {
      controller.toggleReadiness();
    }

    unawaited(
      Navigator.of(context).push<void>(
        MaterialPageRoute<void>(
          builder: (BuildContext routeContext) => WorkoutPlayerPage(
            shellController: controller,
            session: targetSession,
          ),
        ),
      ),
    );
  }
}

class _HeroFactLine extends StatelessWidget {
  const _HeroFactLine({
    required this.icon,
    required this.text,
    required this.color,
  });

  final IconData icon;
  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.only(top: 1),
          child: Icon(icon, size: 15, color: color),
        ),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            text,
            style: theme.textTheme.bodySmall?.copyWith(
              color: color,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }
}

class _HeroSunPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final Offset center = Offset(size.width / 2, size.height / 2);
    final Paint glow = Paint()
      ..color = const Color(0xB3FFF3DF)
      ..style = PaintingStyle.fill;
    canvas.drawCircle(center, size.width * 0.22, glow);

    final Paint ring = Paint()
      ..color = const Color(0xFFFFF8EF)
      ..style = PaintingStyle.stroke;
    ring.strokeWidth = 1.4;
    canvas.drawCircle(center, size.width * 0.32, ring);
    ring.strokeWidth = 1.0;
    canvas.drawCircle(center, size.width * 0.42, ring);
    ring.strokeWidth = 0.7;
    canvas.drawCircle(center, size.width * 0.50, ring);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _WeekDayMark extends StatelessWidget {
  const _WeekDayMark({
    required this.done,
    required this.isToday,
    required this.planned,
  });

  final bool done;
  final bool isToday;
  final bool planned;

  @override
  Widget build(BuildContext context) {
    final ColorScheme colors = Theme.of(context).colorScheme;
    if (done) {
      return Icon(Icons.check_rounded, size: 13, color: colors.secondary);
    }
    if (!planned) {
      return Container(
        width: 10,
        height: 2,
        decoration: BoxDecoration(
          color: colors.outline,
          borderRadius: BorderRadius.circular(2),
        ),
      );
    }
    if (isToday) {
      return Container(
        width: 8,
        height: 8,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: colors.primaryContainer,
          border: Border.all(color: colors.primary, width: 1.5),
        ),
      );
    }
    return Container(
      width: 6,
      height: 6,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: colors.outline, width: 1.5),
      ),
    );
  }
}

class _RelaxEntryRow extends StatelessWidget {
  const _RelaxEntryRow({
    required this.semanticsId,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final String semanticsId;
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final XzColors xzColors = context.xzColors;

    return Semantics(
      identifier: semanticsId,
      button: true,
      container: true,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: XzSpacing.sp4,
            vertical: 12,
          ),
          child: Row(
            children: <Widget>[
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: xzColors.secondarySoft,
                ),
                child: Icon(icon, size: 20, color: xzColors.onSecondarySoft),
              ),
              const SizedBox(width: XzSpacing.sp3),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(title, style: theme.textTheme.titleSmall),
                    Text(subtitle, style: theme.textTheme.bodySmall),
                  ],
                ),
              ),
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: xzColors.primarySoft,
                ),
                child: Icon(
                  Icons.play_arrow_rounded,
                  size: 18,
                  color: xzColors.onPrimarySoft,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
