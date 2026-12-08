import 'package:material_ui/material_ui.dart';

import '../fixtures/fitness_fixtures.dart';
import '../shared/storage/local_storage.dart';
import 'app_theme.dart';
import 'shell_controller.dart';

class XiaozhuFitnessApp extends StatefulWidget {
  const XiaozhuFitnessApp({
    super.key,
    required this.storage,
    this.fixtureId,
    this.usePersistedState = true,
  });

  final KeyValueStorage storage;
  final String? fixtureId;
  final bool usePersistedState;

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
    return MaterialApp(
      title: '小主轻健身',
      debugShowCheckedModeBanner: false,
      theme: buildXiaozhuTheme(),
      home: StarterShellPage(controller: _controller),
    );
  }
}

class StarterShellPage extends StatelessWidget {
  const StarterShellPage({super.key, required this.controller});

  final ShellController controller;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colors = theme.colorScheme;

    return Scaffold(
      body: SafeArea(
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 430),
            child: ListenableBuilder(
              listenable: controller,
              builder: (BuildContext context, Widget? child) {
                final FitnessShellFixture fixture = controller.fixture;
                final bool isReady = controller.isReady;

                return SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 20,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      Row(
                        children: <Widget>[
                          Container(
                            width: 40,
                            height: 40,
                            decoration: BoxDecoration(
                              color: colors.primaryContainer,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Icon(
                              Icons.self_improvement_rounded,
                              color: colors.primary,
                              size: 22,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Semantics(
                              identifier: 'app-title',
                              container: true,
                              child: Text(
                                '小主轻健身',
                                style: theme.textTheme.titleLarge?.copyWith(
                                  fontWeight: FontWeight.w700,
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
                                vertical: 5,
                              ),
                              decoration: BoxDecoration(
                                color: colors.surfaceContainerHighest,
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
                      const SizedBox(height: 20),
                      Semantics(
                        identifier: 'shell-welcome-card',
                        container: true,
                        child: Card(
                          child: Padding(
                            padding: const EdgeInsets.all(20),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: <Widget>[
                                Text(
                                  '你好，${fixture.nickname}',
                                  style: theme.textTheme.titleMedium?.copyWith(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  fixture.tagline,
                                  style: theme.textTheme.bodyMedium?.copyWith(
                                    color: colors.onSurfaceVariant,
                                  ),
                                ),
                                const SizedBox(height: 16),
                                Semantics(
                                  identifier: 'daily-goal-chip',
                                  container: true,
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 8,
                                    ),
                                    decoration: BoxDecoration(
                                      color: colors.primaryContainer.withValues(
                                        alpha: 0.45,
                                      ),
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: Text(
                                      '每日轻目标 ${fixture.dailyGoalMinutes} 分钟',
                                      style: theme.textTheme.labelLarge
                                          ?.copyWith(
                                            color: colors.onPrimaryContainer,
                                            fontWeight: FontWeight.w600,
                                          ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      Semantics(
                        identifier: 'shell-placeholder-card',
                        container: true,
                        child: Card(
                          child: Padding(
                            padding: const EdgeInsets.all(20),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: <Widget>[
                                Text(
                                  '基础启动壳已就绪',
                                  style: theme.textTheme.titleMedium?.copyWith(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  '当前为空白底座，待第一版需求共创确认后按执行单逐步接入业务模块。',
                                  style: theme.textTheme.bodyMedium?.copyWith(
                                    color: colors.onSurfaceVariant,
                                  ),
                                ),
                                const SizedBox(height: 16),
                                Semantics(
                                  identifier: 'readiness-status',
                                  container: true,
                                  child: Text(
                                    isReady ? '当前状态：今日已就绪' : '当前状态：待热身启动',
                                    style: theme.textTheme.bodyLarge?.copyWith(
                                      color: isReady
                                          ? colors.primary
                                          : colors.onSurface,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 16),
                                Semantics(
                                  identifier: 'readiness-toggle-button',
                                  container: true,
                                  child: FilledButton(
                                    onPressed: controller.toggleReadiness,
                                    child: Text(isReady ? '重置今日状态' : '标记今日已就绪'),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}
