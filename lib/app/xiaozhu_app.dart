import 'package:material_ui/material_ui.dart';

import '../features/exercises/exercises_page.dart';
import '../features/profile/onboarding_page.dart';
import '../features/profile/profile_page.dart';
import '../features/profile/profile_sheets.dart';
import '../fixtures/fitness_fixtures.dart';
import '../shared/models/fitness_models.dart';
import '../shared/storage/local_storage.dart';
import '../shared/widgets/xz_option_widgets.dart';
import 'app_theme.dart';
import 'shell_controller.dart';
import 'xz_dock.dart';

class XiaozhuFitnessApp extends StatefulWidget {
  const XiaozhuFitnessApp({
    super.key,
    required this.storage,
    this.fixtureId,
    this.usePersistedState = true,
    this.pickAvatarBytes,
  });

  final KeyValueStorage storage;
  final String? fixtureId;
  final bool usePersistedState;
  final AvatarImageBytesPicker? pickAvatarBytes;

  @override
  State<XiaozhuFitnessApp> createState() => _XiaozhuFitnessAppState();
}

class _XiaozhuFitnessAppState extends State<XiaozhuFitnessApp> {
  late final ShellController _controller;

  @override
  void initState() {
    super.initState();
    _controller = ShellController(
      fixture: resolveFitnessFixture(widget.fixtureId),
      storage: widget.storage,
      usePersistedState: widget.usePersistedState,
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _controller,
      builder: (BuildContext context, Widget? child) {
        return MaterialApp(
          title: '小主轻健身',
          debugShowCheckedModeBanner: false,
          theme: buildXiaozhuTheme(),
          darkTheme: buildXiaozhuDarkTheme(),
          themeMode: _controller.isDarkMode ? ThemeMode.dark : ThemeMode.light,
          home: _controller.showOnboarding
              ? OnboardingPage(controller: _controller)
              : StarterShellPage(
                  controller: _controller,
                  pickAvatarBytes: widget.pickAvatarBytes,
                ),
        );
      },
    );
  }
}

class StarterShellPage extends StatelessWidget {
  const StarterShellPage({
    super.key,
    required this.controller,
    this.pickAvatarBytes,
  });

  final ShellController controller;
  final AvatarImageBytesPicker? pickAvatarBytes;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 430),
            child: ListenableBuilder(
              listenable: controller,
              builder: (BuildContext context, Widget? child) {
                return Stack(
                  children: <Widget>[
                    Positioned.fill(
                      child: AnimatedSwitcher(
                        duration: XzMotion.resolve(context, XzMotion.medium),
                        switchInCurve: XzMotion.curve,
                        switchOutCurve: XzMotion.curve,
                        child: KeyedSubtree(
                          key: ValueKey<AppTab>(controller.activeTab),
                          child: _buildActiveTab(context),
                        ),
                      ),
                    ),
                    Positioned(
                      left: 0,
                      right: 0,
                      bottom: 0,
                      child: XzDock(
                        activeTab: controller.activeTab,
                        onSelectTab: controller.selectTab,
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildActiveTab(BuildContext context) {
    switch (controller.activeTab) {
      case AppTab.today:
        return _TodayTabView(controller: controller);
      case AppTab.progress:
        return _ProgressShellTab(controller: controller);
      case AppTab.coach:
        return _CoachShellTab(controller: controller);
      case AppTab.exercises:
        return ExercisesPage(controller: controller);
      case AppTab.profile:
        return ProfilePage(
          controller: controller,
          pickImageBytes: pickAvatarBytes,
        );
    }
  }
}

class _TodayTabView extends StatelessWidget {
  const _TodayTabView({required this.controller});

  static const List<String> _weekdays = <String>[
    '一',
    '二',
    '三',
    '四',
    '五',
    '六',
    '日',
  ];
  static const List<int> _dates = <int>[7, 8, 9, 10, 11, 12, 13];
  static const int _todayIndex = 2;

  final ShellController controller;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colors = theme.colorScheme;
    final XzColors xzColors = context.xzColors;
    final XzShadows xzShadows = context.xzShadows;
    final FitnessShellFixture fixture = controller.fixture;
    final UserProfile profile = controller.profile;
    final bool isReady = controller.isReady;
    final WorkoutSessionPlan? selectedSession = fixture.sampleWeekPlan
        .sessionForDay(controller.selectedDayIndex);

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(
        XzSpacing.sp5,
        XzSpacing.sp2,
        XzSpacing.sp5,
        112,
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
                    Text(
                      '12 月 9 日 · 周三',
                      style: theme.textTheme.bodySmall?.copyWith(fontSize: 13),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '你好，${profile.nickname}',
                      style: theme.textTheme.headlineSmall,
                    ),
                  ],
                ),
              ),
              Container(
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
                      '${fixture.streakDays} 天',
                      style: xzTabular(theme.textTheme.labelMedium).copyWith(
                        color: xzColors.onSecondarySoft,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: XzSpacing.sp3),
          Row(
            children: List<Widget>.generate(7, (int index) {
              final bool selected = controller.selectedDayIndex == index;
              final bool done = fixture.completedDayIndices.contains(index);
              final bool planned =
                  fixture.sampleWeekPlan.sessionForDay(index) != null;
              return Expanded(
                child: GestureDetector(
                  onTap: () => controller.selectWeekDay(index),
                  child: Container(
                    height: 62,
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
                          index == _todayIndex ? '今天' : '周${_weekdays[index]}',
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: selected
                                ? colors.primary
                                : colors.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${_dates[index]}',
                          style: xzTabular(theme.textTheme.titleSmall).copyWith(
                            color: selected ? colors.primary : colors.onSurface,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 2),
                        _WeekDayMark(
                          done: done,
                          isToday: index == _todayIndex,
                          planned: planned,
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }),
          ),
          const SizedBox(height: XzSpacing.sp3),
          Semantics(
            identifier: 'shell-welcome-card',
            container: true,
            child: Container(
              padding: const EdgeInsets.all(XzSpacing.sp5),
              decoration: BoxDecoration(
                gradient: xzColors.heroGradient,
                borderRadius: BorderRadius.circular(XzRadius.xl),
                boxShadow: xzShadows.level2,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: <Widget>[
                      Text(
                        controller.selectedDayIndex == _todayIndex
                            ? '今日训练'
                            : '周${_weekdays[controller.selectedDayIndex]} · ${_dates[controller.selectedDayIndex]} 日',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: xzColors.onHeroVariant,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Semantics(
                        identifier: 'daily-goal-chip',
                        container: true,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: xzColors.card.withValues(alpha: 0.65),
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
                  const SizedBox(height: XzSpacing.sp2),
                  Text(
                    selectedSession?.title ?? '轻盈恢复日',
                    style: theme.textTheme.headlineMedium?.copyWith(
                      color: xzColors.onHero,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    fixture.tagline,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: xzColors.onHeroVariant,
                    ),
                  ),
                  const SizedBox(height: XzSpacing.sp3),
                  Row(
                    children: <Widget>[
                      Icon(
                        Icons.shield_outlined,
                        size: 16,
                        color: xzColors.onHeroVariant,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          profile.guardSummary,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: xzColors.onHeroVariant,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: <Widget>[
                      Icon(
                        Icons.fitness_center_rounded,
                        size: 16,
                        color: xzColors.onHeroVariant,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          formatEquipmentSummary(profile.equipmentIds),
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: xzColors.onHeroVariant,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: XzSpacing.sp3),
                  Semantics(
                    identifier: 'readiness-status',
                    container: true,
                    child: Text(
                      isReady ? '当前状态：今日已就绪' : '当前状态：待热身启动',
                      style: theme.textTheme.titleSmall?.copyWith(
                        color: xzColors.onHero,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const SizedBox(height: XzSpacing.sp3),
                  SizedBox(
                    width: double.infinity,
                    child: Semantics(
                      identifier: 'readiness-toggle-button',
                      button: true,
                      container: true,
                      child: FilledButton(
                        onPressed: controller.toggleReadiness,
                        style: FilledButton.styleFrom(
                          backgroundColor: xzColors.heroCta,
                          foregroundColor: xzColors.onHeroCta,
                        ),
                        child: Text(isReady ? '重置今日状态' : '标记今日已就绪'),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const XzSectionHeader(title: '5 分钟随手轻舒缓', trailing: '不计压力，做了就好'),
          XzGroupedCard(
            children: const <Widget>[
              _RelaxPreviewRow(
                icon: Icons.spa_outlined,
                title: '久坐肩颈舒缓',
                subtitle: '坐着就能做 · 5 分钟',
              ),
              _RelaxPreviewRow(
                icon: Icons.bedtime_outlined,
                title: '睡前放松拉伸',
                subtitle: '垫上或床上 · 5 分钟',
              ),
            ],
          ),
        ],
      ),
    );
  }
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

class _RelaxPreviewRow extends StatelessWidget {
  const _RelaxPreviewRow({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  final IconData icon;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final XzColors xzColors = context.xzColors;

    return Padding(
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
    );
  }
}

class _ProgressShellTab extends StatelessWidget {
  const _ProgressShellTab({required this.controller});

  final ShellController controller;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colors = theme.colorScheme;
    final XzColors xzColors = context.xzColors;
    final XzShadows xzShadows = context.xzShadows;
    final FitnessShellFixture fixture = controller.fixture;
    final UserProfile profile = controller.profile;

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
          Text(
            fixture.sampleWeekPlan.weekLabel,
            style: theme.textTheme.bodySmall?.copyWith(fontSize: 13),
          ),
          Semantics(
            identifier: 'page-title-progress',
            header: true,
            container: true,
            child: Text('蜕变', style: theme.textTheme.headlineLarge),
          ),
          const SizedBox(height: XzSpacing.sp4),
          Container(
            padding: const EdgeInsets.all(XzSpacing.sp5),
            decoration: BoxDecoration(
              color: xzColors.card,
              borderRadius: BorderRadius.circular(XzRadius.lg),
              boxShadow: xzShadows.level1,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text('本周计划', style: theme.textTheme.bodySmall),
                          Text(
                            '${fixture.completedDayIndices.length} / ${fixture.sampleWeekPlan.sessions.length} 次',
                            style: xzTabular(theme.textTheme.headlineSmall),
                          ),
                        ],
                      ),
                    ),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text('本月累计', style: theme.textTheme.bodySmall),
                          Text(
                            '${fixture.monthMinutes} 分钟',
                            style: xzTabular(theme.textTheme.headlineSmall),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: XzSpacing.sp4),
                Text(
                  '当前体重 ${profile.weightKg.toStringAsFixed(1)} kg · BMI ${profile.bmi.toStringAsFixed(1)}（${profile.bmiLabel}）',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: XzSpacing.sp4),
          _ShellModulePlaceholder(
            icon: Icons.accessibility_new_rounded,
            title: '肌群热力图与体重曲线即将接入',
            description: '本页已同步你的身体档案与训练记录，后续执行单将接入正背面肌群热力图、体重曲线与里程碑徽章。',
          ),
        ],
      ),
    );
  }
}

class _CoachShellTab extends StatelessWidget {
  const _CoachShellTab({required this.controller});

  final ShellController controller;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colors = theme.colorScheme;
    final XzColors xzColors = context.xzColors;
    final UserProfile profile = controller.profile;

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
            children: <Widget>[
              Expanded(
                child: Semantics(
                  identifier: 'page-title-coach',
                  header: true,
                  container: true,
                  child: Text('AI 私教', style: theme.textTheme.headlineLarge),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: colors.surfaceContainerHigh,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  '本地兜底',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: colors.onSurfaceVariant,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: XzSpacing.sp3),
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: XzSpacing.sp3,
              vertical: 10,
            ),
            decoration: BoxDecoration(
              color: colors.surfaceContainer,
              borderRadius: BorderRadius.circular(XzRadius.sm),
            ),
            child: Row(
              children: <Widget>[
                Icon(Icons.shield_outlined, size: 18, color: colors.tertiary),
                const SizedBox(width: XzSpacing.sp2),
                Expanded(
                  child: Text(
                    '${profile.weightKg.toStringAsFixed(1)} kg · ${profile.limitationSummary} · 器材：${formatEquipmentSummary(profile.equipmentIds)}',
                    style: theme.textTheme.bodySmall,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: XzSpacing.sp4),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Container(
                width: 30,
                height: 30,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: colors.primaryContainer,
                ),
                child: Icon(
                  Icons.auto_awesome_rounded,
                  size: 16,
                  color: colors.onPrimaryContainer,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Container(
                  padding: const EdgeInsets.all(XzSpacing.sp4),
                  decoration: BoxDecoration(
                    color: xzColors.card,
                    borderRadius: BorderRadius.circular(XzRadius.lg),
                    boxShadow: context.xzShadows.level1,
                  ),
                  child: Text(
                    '早安，${profile.nickname}。你的档案与护关节偏好我记着了，后续执行单接入完整对话后，可以为你一键排课与替换动作。',
                    style: theme.textTheme.bodyMedium,
                  ),
                ),
              ),
            ],
          ),
          if (controller.coachExerciseContext != null) ...<Widget>[
            const SizedBox(height: XzSpacing.sp4),
            _CoachExerciseContextCard(
              contextItem: controller.coachExerciseContext!,
              onClear: controller.clearCoachExerciseContext,
            ),
          ],
          const SizedBox(height: XzSpacing.sp4),
          _ShellModulePlaceholder(
            icon: Icons.chat_bubble_outline_rounded,
            title: 'AI 对话与周计划草案即将接入',
            description: '支持本地安全知识库与 BYOK 大模型配置，按你的器材与身体限制生成可确认的本周排期。',
          ),
        ],
      ),
    );
  }
}

class _CoachExerciseContextCard extends StatelessWidget {
  const _CoachExerciseContextCard({
    required this.contextItem,
    required this.onClear,
  });

  final CoachExerciseContext contextItem;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colors = theme.colorScheme;
    final XzColors xzColors = context.xzColors;

    return Semantics(
      identifier: 'coach-context-banner',
      container: true,
      explicitChildNodes: true,
      child: Container(
        padding: const EdgeInsets.all(XzSpacing.sp4),
        decoration: BoxDecoration(
          color: colors.tertiaryContainer,
          borderRadius: BorderRadius.circular(XzRadius.lg),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              children: <Widget>[
                Icon(
                  Icons.info_outline_rounded,
                  size: 18,
                  color: colors.onTertiaryContainer,
                ),
                const SizedBox(width: XzSpacing.sp2),
                Expanded(
                  child: Semantics(
                    identifier: 'coach-context-title',
                    container: true,
                    child: Text(
                      '正在问：${contextItem.exerciseName}',
                      style: theme.textTheme.titleSmall?.copyWith(
                        color: colors.onTertiaryContainer,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
                Semantics(
                  identifier: 'coach-context-clear',
                  button: true,
                  label: '移除动作上下文',
                  container: true,
                  child: IconButton(
                    onPressed: onClear,
                    visualDensity: VisualDensity.compact,
                    icon: Icon(
                      Icons.close_rounded,
                      size: 18,
                      color: colors.onTertiaryContainer,
                    ),
                  ),
                ),
              ],
            ),
            Text(
              '主练${contextItem.muscleGroupLabel} · ${contextItem.equipmentSummary}',
              style: theme.textTheme.bodySmall?.copyWith(
                color: colors.onTertiaryContainer.withValues(alpha: 0.85),
              ),
            ),
            const SizedBox(height: XzSpacing.sp2),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(
                horizontal: XzSpacing.sp3,
                vertical: 10,
              ),
              decoration: BoxDecoration(
                color: xzColors.card,
                borderRadius: BorderRadius.circular(XzRadius.sm),
              ),
              child: Text(
                '预设提问：${contextItem.draftPrompt}',
                style: theme.textTheme.bodyMedium,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ShellModulePlaceholder extends StatelessWidget {
  const _ShellModulePlaceholder({
    required this.icon,
    required this.title,
    required this.description,
  });

  final IconData icon;
  final String title;
  final String description;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colors = theme.colorScheme;

    return Container(
      padding: const EdgeInsets.all(XzSpacing.sp5),
      decoration: BoxDecoration(
        color: colors.surfaceContainer,
        borderRadius: BorderRadius.circular(XzRadius.lg),
        border: Border.all(color: colors.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Icon(icon, size: 24, color: colors.primary),
          const SizedBox(height: XzSpacing.sp2),
          Text(title, style: theme.textTheme.titleMedium),
          const SizedBox(height: 6),
          Text(
            description,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: colors.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}
