import 'package:material_ui/material_ui.dart';

import '../features/coach/byok_client.dart';
import '../features/coach/coach_controller.dart';
import '../features/coach/coach_page.dart';
import '../features/exercises/exercises_page.dart';
import '../features/plan/today_page.dart';
import '../features/profile/onboarding_page.dart';
import '../features/profile/profile_page.dart';
import '../features/profile/profile_sheets.dart';
import '../fixtures/fitness_fixtures.dart';
import '../shared/models/fitness_models.dart';
import '../shared/storage/local_storage.dart';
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
    this.byokClient,
  });

  final KeyValueStorage storage;
  final String? fixtureId;
  final bool usePersistedState;
  final AvatarImageBytesPicker? pickAvatarBytes;
  final ByokLlmClient? byokClient;

  @override
  State<XiaozhuFitnessApp> createState() => _XiaozhuFitnessAppState();
}

class _XiaozhuFitnessAppState extends State<XiaozhuFitnessApp> {
  late final ShellController _controller;
  late final CoachController _coachController;

  @override
  void initState() {
    super.initState();
    _controller = ShellController(
      fixture: resolveFitnessFixture(widget.fixtureId),
      storage: widget.storage,
      usePersistedState: widget.usePersistedState,
    );
    _coachController = CoachController(
      shellController: _controller,
      byokClient: widget.byokClient,
    );
  }

  @override
  void dispose() {
    _coachController.dispose();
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
                  coachController: _coachController,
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
    this.coachController,
    this.pickAvatarBytes,
  });

  final ShellController controller;
  final CoachController? coachController;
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
        return TodayPage(controller: controller);
      case AppTab.progress:
        return _ProgressShellTab(controller: controller);
      case AppTab.coach:
        return _CoachTabHost(
          shellController: controller,
          coachController: coachController,
        );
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

class _CoachTabHost extends StatefulWidget {
  const _CoachTabHost({
    required this.shellController,
    required this.coachController,
  });

  final ShellController shellController;
  final CoachController? coachController;

  @override
  State<_CoachTabHost> createState() => _CoachTabHostState();
}

class _CoachTabHostState extends State<_CoachTabHost> {
  CoachController? _ownedController;

  CoachController get _effectiveController =>
      widget.coachController ??
      (_ownedController ??= CoachController(
        shellController: widget.shellController,
      ));

  @override
  void dispose() {
    _ownedController?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return CoachPage(
      shellController: widget.shellController,
      coachController: _effectiveController,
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
            controller.weeklySchedule.weekLabel,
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
                            '${controller.weeklySchedule.completedCount} / ${controller.weeklySchedule.plannedCount} 次',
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
