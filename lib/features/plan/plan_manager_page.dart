import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../app/app_theme.dart';
import '../../app/shell_controller.dart';
import '../../shared/models/fitness_models.dart';
import '../../shared/widgets/xz_option_widgets.dart';
import 'day_plan_editor_page.dart';
import 'plan_templates.dart';
import 'weekly_plan_state.dart';

Future<void> openPlanManagerPage(
  BuildContext context, {
  required ShellController controller,
  bool initialShowTemplates = false,
}) {
  return Navigator.of(context).push<void>(
    MaterialPageRoute<void>(
      builder: (BuildContext routeContext) => PlanManagerPage(
        controller: controller,
        initialShowTemplates: initialShowTemplates,
      ),
    ),
  );
}

class PlanManagerPage extends StatefulWidget {
  const PlanManagerPage({
    super.key,
    required this.controller,
    this.initialShowTemplates = false,
  });

  final ShellController controller;
  final bool initialShowTemplates;

  @override
  State<PlanManagerPage> createState() => _PlanManagerPageState();
}

class _PlanManagerPageState extends State<PlanManagerPage> {
  late bool _showTemplates;
  String? _localFeedback;

  @override
  void initState() {
    super.initState();
    _showTemplates = widget.initialShowTemplates;
  }

  Future<void> _openCreatePlan() async {
    final int initialDay =
        widget.controller.weeklySchedule.firstRestDayIndex ??
        widget.controller.selectedDayIndex;
    final bool? saved = await openDayPlanEditor(
      context,
      controller: widget.controller,
      initialDayIndex: initialDay,
      mode: PlanEditorMode.create,
    );
    if (saved == true && mounted) {
      setState(() {
        _localFeedback = widget.controller.lastScheduleFeedback;
        _showTemplates = false;
      });
    }
  }

  Future<void> _openEditorForDay(int dayIndex) async {
    final bool hasSession =
        widget.controller.weeklySchedule.sessionForDay(dayIndex) != null;
    final bool? saved = await openDayPlanEditor(
      context,
      controller: widget.controller,
      initialDayIndex: dayIndex,
      mode: hasSession ? PlanEditorMode.edit : null,
    );
    if (saved == true && mounted) {
      setState(() {
        _localFeedback = widget.controller.lastScheduleFeedback;
        _showTemplates = false;
      });
    }
  }

  void _applyTemplate(ManualPlanTemplate template) {
    final WeeklyScheduleActionResult result = widget.controller
        .applyManualPlanTemplate(template);
    setState(() {
      _localFeedback = result.message;
      _showTemplates = false;
    });
  }

  void _setDayRest(int dayIndex) {
    final WeeklyScheduleActionResult result = widget.controller.setDayAsRest(
      dayIndex,
    );
    setState(() {
      _localFeedback = result.message;
    });
  }

  void _goToToday() {
    widget.controller.selectTab(AppTab.today);
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.controller,
      builder: (BuildContext context, Widget? child) {
        final ThemeData theme = Theme.of(context);
        final ColorScheme colors = theme.colorScheme;
        final XzColors xzColors = context.xzColors;
        final XzShadows xzShadows = context.xzShadows;
        final WeeklyScheduleState schedule = widget.controller.weeklySchedule;
        final UserProfile profile = widget.controller.profile;
        final int todayIndex = widget.controller.todayDayIndex;
        final List<int> weekDayDates = widget.controller.currentWeekDayDates;

        return Scaffold(
          appBar: AppBar(
            leading: Semantics(
              identifier: 'plan-manager-back-button',
              button: true,
              label: '返回',
              container: true,
              child: IconButton(
                onPressed: () => Navigator.of(context).pop(),
                icon: const Icon(Icons.arrow_back_rounded),
              ),
            ),
            title: Semantics(
              identifier: 'plan-manager-title',
              header: true,
              container: true,
              child: const Text('我的训练计划'),
            ),
            actions: <Widget>[
              Semantics(
                identifier: 'plan-go-today-button',
                button: true,
                container: true,
                child: TextButton(
                  onPressed: _goToToday,
                  child: const Text('回今日'),
                ),
              ),
            ],
          ),
          body: SafeArea(
            child: Align(
              alignment: Alignment.topCenter,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 430),
                child: Semantics(
                  identifier: 'plan-manager-page',
                  container: true,
                  explicitChildNodes: true,
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(
                      XzSpacing.sp5,
                      XzSpacing.sp3,
                      XzSpacing.sp5,
                      XzSpacing.sp8,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: <Widget>[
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
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: <Widget>[
                                        Text(
                                          widget.controller.currentWeekLabel,
                                          style: theme.textTheme.bodySmall,
                                        ),
                                        const SizedBox(height: 2),
                                        Semantics(
                                          identifier: 'plan-manager-summary',
                                          container: true,
                                          child: Text(
                                            '每周 ${schedule.plannedCount} 练 · 已完成 ${schedule.completedCount} 练',
                                            style: theme.textTheme.titleMedium
                                                ?.copyWith(
                                                  fontWeight: FontWeight.w800,
                                                ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  Semantics(
                                    identifier: 'plan-manager-source-badge',
                                    container: true,
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 10,
                                        vertical: 5,
                                      ),
                                      decoration: BoxDecoration(
                                        color: xzColors.primarySoft,
                                        borderRadius: BorderRadius.circular(
                                          999,
                                        ),
                                      ),
                                      child: Text(
                                        schedule.source,
                                        style: theme.textTheme.labelSmall
                                            ?.copyWith(
                                              color: xzColors.onPrimarySoft,
                                              fontWeight: FontWeight.w700,
                                            ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: XzSpacing.sp3),
                              Semantics(
                                identifier: 'plan-create-new-button',
                                button: true,
                                container: true,
                                child: FilledButton.icon(
                                  onPressed: () => unawaited(_openCreatePlan()),
                                  icon: const Icon(Icons.add_rounded, size: 18),
                                  label: const Text('新建计划'),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: XzSpacing.sp3),
                        Row(
                          children: <Widget>[
                            XzFilterPill(
                              semanticsId: 'plan-tab-schedule',
                              label: '本周 7 天',
                              selected: !_showTemplates,
                              onTap: () =>
                                  setState(() => _showTemplates = false),
                            ),
                            const SizedBox(width: XzSpacing.sp2),
                            XzFilterPill(
                              semanticsId: 'plan-tab-templates',
                              label: '预设模板（${kManualPlanTemplates.length}）',
                              selected: _showTemplates,
                              onTap: () =>
                                  setState(() => _showTemplates = true),
                            ),
                          ],
                        ),
                        if (_localFeedback != null &&
                            _localFeedback!.isNotEmpty) ...<Widget>[
                          const SizedBox(height: XzSpacing.sp3),
                          Semantics(
                            identifier: 'plan-manager-feedback',
                            container: true,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: XzSpacing.sp3,
                                vertical: 10,
                              ),
                              decoration: BoxDecoration(
                                color: colors.inverseSurface,
                                borderRadius: BorderRadius.circular(
                                  XzRadius.md,
                                ),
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
                                      _localFeedback!,
                                      style: theme.textTheme.bodySmall
                                          ?.copyWith(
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
                        const SizedBox(height: XzSpacing.sp3),
                        if (_showTemplates)
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: kManualPlanTemplates
                                .map(
                                  (ManualPlanTemplate template) => Padding(
                                    padding: const EdgeInsets.only(
                                      bottom: XzSpacing.sp3,
                                    ),
                                    child: _TemplateCard(
                                      template: template,
                                      fitSummary: evaluateTemplateFit(
                                        template,
                                        profile,
                                      ),
                                      onApply: () => _applyTemplate(template),
                                    ),
                                  ),
                                )
                                .toList(growable: false),
                          )
                        else
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: List<Widget>.generate(7, (int dayIndex) {
                              return Padding(
                                padding: const EdgeInsets.only(
                                  bottom: XzSpacing.sp2,
                                ),
                                child: _WeekDayPlanCard(
                                  dayIndex: dayIndex,
                                  todayDayIndex: todayIndex,
                                  dayOfMonth: weekDayDates[dayIndex],
                                  session: schedule.sessionForDay(dayIndex),
                                  isCompleted: schedule.isDayCompleted(
                                    dayIndex,
                                  ),
                                  onEdit: () =>
                                      unawaited(_openEditorForDay(dayIndex)),
                                  onSetRest: () => _setDayRest(dayIndex),
                                ),
                              );
                            }),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _WeekDayPlanCard extends StatelessWidget {
  const _WeekDayPlanCard({
    required this.dayIndex,
    required this.todayDayIndex,
    required this.dayOfMonth,
    required this.session,
    required this.isCompleted,
    required this.onEdit,
    required this.onSetRest,
  });

  final int dayIndex;
  final int todayDayIndex;
  final int dayOfMonth;
  final WorkoutSessionPlan? session;
  final bool isCompleted;
  final VoidCallback onEdit;
  final VoidCallback onSetRest;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colors = theme.colorScheme;
    final XzColors xzColors = context.xzColors;
    final bool isToday = dayIndex == todayDayIndex;
    final WorkoutSessionPlan? activeSession = session;

    return Semantics(
      identifier: 'plan-day-card-$dayIndex',
      container: true,
      explicitChildNodes: true,
      child: Material(
        color: xzColors.card,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(XzRadius.lg),
          side: BorderSide(
            color: isToday ? colors.primary : colors.outlineVariant,
            width: isToday ? 1.5 : 1,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onEdit,
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: XzSpacing.sp4,
              vertical: 12,
            ),
            child: Row(
              children: <Widget>[
                Container(
                  width: 50,
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  decoration: BoxDecoration(
                    color: isToday
                        ? xzColors.primarySoft
                        : colors.surfaceContainer,
                    borderRadius: BorderRadius.circular(XzRadius.sm),
                  ),
                  child: Column(
                    children: <Widget>[
                      Text(
                        isToday ? '今天' : '周${kWeekDayLabels[dayIndex]}',
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: isToday
                              ? xzColors.onPrimarySoft
                              : colors.onSurfaceVariant,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        '$dayOfMonth日',
                        style: xzTabular(theme.textTheme.labelMedium).copyWith(
                          color: isToday
                              ? xzColors.onPrimarySoft
                              : colors.onSurface,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: XzSpacing.sp3),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Row(
                        children: <Widget>[
                          Flexible(
                            child: Semantics(
                              identifier: 'plan-day-title-$dayIndex',
                              container: true,
                              child: Text(
                                activeSession?.title ?? '休息日',
                                style: theme.textTheme.titleSmall,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ),
                          if (activeSession != null && isCompleted) ...<Widget>[
                            const SizedBox(width: 6),
                            Semantics(
                              identifier: 'plan-day-completed-$dayIndex',
                              container: true,
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 6,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: xzColors.secondarySoft,
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: Text(
                                  '已完成',
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    color: xzColors.onSecondarySoft,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: 2),
                      Text(
                        activeSession == null
                            ? '主动恢复 · 点右侧可手动添加训练'
                            : '${activeSession.exerciseIds.length} 动作 · ${activeSession.setsPerExercise} 组 · 约 ${activeSession.estimatedMinutes} 分钟',
                        style: theme.textTheme.bodySmall,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                if (activeSession != null)
                  Semantics(
                    identifier: 'plan-day-rest-$dayIndex',
                    button: true,
                    container: true,
                    child: TextButton(
                      onPressed: onSetRest,
                      style: TextButton.styleFrom(
                        minimumSize: const Size(44, 36),
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                      ),
                      child: const Text('休息'),
                    ),
                  ),
                Semantics(
                  identifier: 'plan-day-edit-$dayIndex',
                  button: true,
                  container: true,
                  child: FilledButton.tonal(
                    onPressed: onEdit,
                    style: FilledButton.styleFrom(
                      minimumSize: const Size(52, 36),
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                    ),
                    child: Text(activeSession == null ? '添加' : '编辑'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _TemplateCard extends StatelessWidget {
  const _TemplateCard({
    required this.template,
    required this.fitSummary,
    required this.onApply,
  });

  final ManualPlanTemplate template;
  final TemplateFitSummary fitSummary;
  final VoidCallback onApply;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colors = theme.colorScheme;
    final XzColors xzColors = context.xzColors;
    final XzShadows xzShadows = context.xzShadows;

    return Semantics(
      identifier: 'plan-template-card-${template.id}',
      container: true,
      explicitChildNodes: true,
      child: Container(
        padding: const EdgeInsets.all(XzSpacing.sp4),
        decoration: BoxDecoration(
          color: xzColors.card,
          borderRadius: BorderRadius.circular(XzRadius.lg),
          boxShadow: xzShadows.level1,
          border: Border.all(color: colors.outlineVariant),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Row(
              children: <Widget>[
                Expanded(
                  child: Text(
                    template.title,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: xzColors.secondarySoft,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    template.frequencyLabel,
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: xzColors.onSecondarySoft,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(template.tagline, style: theme.textTheme.bodySmall),
            const SizedBox(height: XzSpacing.sp2),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: template.days
                  .map(
                    (ManualTemplateDay d) => Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: colors.surfaceContainer,
                        borderRadius: BorderRadius.circular(XzRadius.xs),
                      ),
                      child: Text(
                        '周${kWeekDayLabels[d.dayIndex]} ${d.title}',
                        style: theme.textTheme.labelSmall,
                      ),
                    ),
                  )
                  .toList(growable: false),
            ),
            const SizedBox(height: XzSpacing.sp2),
            Row(
              children: <Widget>[
                Icon(
                  fitSummary.isPerfectFit
                      ? Icons.verified_outlined
                      : Icons.info_outline_rounded,
                  size: 15,
                  color: fitSummary.isPerfectFit
                      ? colors.secondary
                      : xzColors.onSecondarySoft,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    fitSummary.message,
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: XzSpacing.sp3),
            Semantics(
              identifier: 'plan-template-apply-${template.id}',
              button: true,
              container: true,
              child: FilledButton.tonal(
                onPressed: onApply,
                child: const Text('一键套用模板'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
