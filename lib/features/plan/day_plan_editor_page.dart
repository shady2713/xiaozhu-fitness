import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../app/app_theme.dart';
import '../../app/shell_controller.dart';
import '../../shared/models/fitness_models.dart';
import '../exercises/exercise_catalog.dart';
import '../exercises/exercise_models.dart';
import 'exercise_picker_sheet.dart';
import 'weekly_plan_state.dart';

enum PlanEditorMode { create, edit }

Future<bool?> openDayPlanEditor(
  BuildContext context, {
  required ShellController controller,
  required int initialDayIndex,
  PlanEditorMode? mode,
}) {
  return Navigator.of(context).push<bool>(
    MaterialPageRoute<bool>(
      builder: (BuildContext routeContext) => DayPlanEditorPage(
        controller: controller,
        initialDayIndex: initialDayIndex,
        mode: mode,
      ),
    ),
  );
}

class DayPlanEditorPage extends StatefulWidget {
  const DayPlanEditorPage({
    super.key,
    required this.controller,
    required this.initialDayIndex,
    this.mode,
  });

  final ShellController controller;
  final int initialDayIndex;
  final PlanEditorMode? mode;

  @override
  State<DayPlanEditorPage> createState() => _DayPlanEditorPageState();
}

class _DayPlanEditorPageState extends State<DayPlanEditorPage> {
  late final TextEditingController _titleController;
  late final Set<int> _selectedDays;
  late final List<String> _exerciseIds;
  late int _setsPerExercise;
  late final bool _isCreateMode;
  String? _validationError;

  @override
  void initState() {
    super.initState();
    final int day = widget.initialDayIndex.clamp(0, 6);
    final WorkoutSessionPlan? existingForDay = widget.controller.weeklySchedule
        .sessionForDay(day);
    _isCreateMode = widget.mode != null
        ? widget.mode == PlanEditorMode.create
        : existingForDay == null;
    final WorkoutSessionPlan? existing = _isCreateMode ? null : existingForDay;
    _selectedDays = <int>{day};
    _titleController = TextEditingController(text: existing?.title ?? '');
    _exerciseIds = existing != null
        ? List<String>.from(existing.exerciseIds)
        : <String>[];
    _setsPerExercise =
        (existing?.setsPerExercise ?? widget.controller.profile.intensity.sets)
            .clamp(1, 6);
  }

  @override
  void dispose() {
    _titleController.dispose();
    super.dispose();
  }

  void _toggleDay(int dayIndex) {
    setState(() {
      if (_selectedDays.contains(dayIndex)) {
        if (_selectedDays.length > 1) {
          _selectedDays.remove(dayIndex);
        }
      } else {
        _selectedDays.add(dayIndex);
      }
      _validationError = null;
    });
  }

  Future<void> _openExercisePicker() async {
    final List<String>? picked = await showExercisePickerSheet(
      context,
      profile: widget.controller.profile,
      initialSelectedIds: _exerciseIds,
    );
    if (picked == null || !mounted) {
      return;
    }
    setState(() {
      _exerciseIds
        ..clear()
        ..addAll(picked);
      _validationError = null;
    });
  }

  void _moveExercise(int index, int delta) {
    final int target = index + delta;
    if (target < 0 || target >= _exerciseIds.length) {
      return;
    }
    setState(() {
      final String moved = _exerciseIds.removeAt(index);
      _exerciseIds.insert(target, moved);
    });
  }

  void _removeExercise(int index) {
    if (index < 0 || index >= _exerciseIds.length) {
      return;
    }
    setState(() {
      _exerciseIds.removeAt(index);
    });
  }

  void _savePlan() {
    if (_exerciseIds.isEmpty) {
      setState(() {
        _validationError = '请先从 168 动作库至少选择 1 个动作';
      });
      return;
    }

    final WeeklyScheduleActionResult result = widget.controller
        .saveManualDayPlan(
          dayIndices: _selectedDays,
          title: _titleController.text,
          exerciseIds: _exerciseIds,
          setsPerExercise: _setsPerExercise,
          primaryDayIndex: _selectedDays.contains(widget.initialDayIndex)
              ? widget.initialDayIndex
              : null,
        );
    if (!result.changed) {
      setState(() {
        _validationError = result.message;
      });
      return;
    }
    Navigator.of(context).pop(true);
  }

  void _setAsRestDay() {
    widget.controller.setDayAsRest(widget.initialDayIndex);
    Navigator.of(context).pop(true);
  }

  String _defaultTitlePreview() {
    final List<int> sortedDays = _selectedDays.toList()..sort();
    if (sortedDays.length <= 1) {
      final int day = sortedDays.isEmpty
          ? widget.initialDayIndex.clamp(0, 6)
          : sortedDays.first;
      return '默认：周${kWeekDayLabels[day]}自定义训练';
    }
    return '默认：${sortedDays.map((int d) => '周${kWeekDayLabels[d]}自定义训练').join(' / ')}';
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colors = theme.colorScheme;
    final XzColors xzColors = context.xzColors;
    final XzShadows xzShadows = context.xzShadows;
    final UserProfile profile = widget.controller.profile;
    final WeeklyScheduleState schedule = widget.controller.weeklySchedule;
    final int safeInitialDay = widget.initialDayIndex.clamp(0, 6);
    final bool hasExistingSession =
        !_isCreateMode && schedule.sessionForDay(safeInitialDay) != null;
    final String appBarTitle = widget.mode == PlanEditorMode.create
        ? '新建计划'
        : _isCreateMode
        ? '新建周${kWeekDayLabels[safeInitialDay]}训练'
        : '编辑周${kWeekDayLabels[safeInitialDay]}课表';

    final int estimatedMins = _exerciseIds.isEmpty
        ? 0
        : estimateSessionMinutes(
            exerciseCount: _exerciseIds.length,
            setsPerExercise: _setsPerExercise,
            intensity: profile.intensity,
            recentFeeling: schedule.recentFeeling,
          );

    return Scaffold(
      appBar: AppBar(
        leading: Semantics(
          identifier: 'plan-editor-back-button',
          button: true,
          label: '返回',
          container: true,
          child: IconButton(
            onPressed: () => Navigator.of(context).pop(),
            icon: const Icon(Icons.arrow_back_rounded),
          ),
        ),
        title: Semantics(
          identifier: 'plan-editor-heading',
          header: true,
          container: true,
          child: Text(appBarTitle),
        ),
        actions: <Widget>[
          if (hasExistingSession)
            Semantics(
              identifier: 'plan-editor-set-rest-button',
              button: true,
              container: true,
              child: TextButton(
                onPressed: _setAsRestDay,
                child: const Text('设为休息日'),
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
              identifier: 'plan-editor-page',
              container: true,
              explicitChildNodes: true,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  Expanded(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.fromLTRB(
                        XzSpacing.sp5,
                        XzSpacing.sp3,
                        XzSpacing.sp5,
                        XzSpacing.sp6,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: <Widget>[
                          Text(
                            '适用星期（可多选复用）',
                            style: theme.textTheme.titleSmall,
                          ),
                          const SizedBox(height: XzSpacing.sp2),
                          Row(
                            children: List<Widget>.generate(7, (int index) {
                              final bool selected = _selectedDays.contains(
                                index,
                              );
                              return Expanded(
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 2,
                                  ),
                                  child: Semantics(
                                    identifier: 'plan-editor-day-$index',
                                    button: true,
                                    selected: selected,
                                    container: true,
                                    child: GestureDetector(
                                      onTap: () => _toggleDay(index),
                                      child: AnimatedContainer(
                                        duration: XzMotion.resolve(
                                          context,
                                          XzMotion.fast,
                                        ),
                                        height: 44,
                                        alignment: Alignment.center,
                                        decoration: BoxDecoration(
                                          color: selected
                                              ? colors.primary
                                              : xzColors.card,
                                          borderRadius: BorderRadius.circular(
                                            XzRadius.sm,
                                          ),
                                          border: Border.all(
                                            color: selected
                                                ? colors.primary
                                                : colors.outlineVariant,
                                          ),
                                        ),
                                        child: Text(
                                          '周${kWeekDayLabels[index]}',
                                          style: theme.textTheme.labelMedium
                                              ?.copyWith(
                                                color: selected
                                                    ? colors.onPrimary
                                                    : colors.onSurface,
                                                fontWeight: FontWeight.w700,
                                              ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              );
                            }),
                          ),
                          const SizedBox(height: XzSpacing.sp4),
                          Row(
                            children: <Widget>[
                              Text('课表名称', style: theme.textTheme.titleSmall),
                              const SizedBox(width: XzSpacing.sp2),
                              Expanded(
                                child: Semantics(
                                  identifier: 'plan-editor-title-value',
                                  container: true,
                                  child: Text(
                                    _titleController.text.trim().isEmpty
                                        ? _defaultTitlePreview()
                                        : _titleController.text.trim(),
                                    style: theme.textTheme.bodySmall,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    textAlign: TextAlign.right,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: XzSpacing.sp2),
                          Semantics(
                            identifier: 'plan-editor-title-input',
                            container: true,
                            child: TextField(
                              controller: _titleController,
                              maxLength: 24,
                              onChanged: (_) => setState(() {}),
                              decoration: InputDecoration(
                                hintText:
                                    '留空将按星期自动命名，如周${kWeekDayLabels[safeInitialDay]}自定义训练',
                                counterText: '',
                                filled: true,
                                fillColor: xzColors.card,
                                suffixIcon: _titleController.text.isNotEmpty
                                    ? Semantics(
                                        identifier: 'plan-editor-title-clear',
                                        button: true,
                                        label: '清空课表名称',
                                        container: true,
                                        child: IconButton(
                                          onPressed: () {
                                            _titleController.clear();
                                            setState(() {});
                                          },
                                          icon: const Icon(
                                            Icons.close_rounded,
                                            size: 18,
                                          ),
                                        ),
                                      )
                                    : null,
                                contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 12,
                                ),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(
                                    XzRadius.md,
                                  ),
                                  borderSide: BorderSide(
                                    color: colors.outlineVariant,
                                  ),
                                ),
                                enabledBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(
                                    XzRadius.md,
                                  ),
                                  borderSide: BorderSide(
                                    color: colors.outlineVariant,
                                  ),
                                ),
                                focusedBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(
                                    XzRadius.md,
                                  ),
                                  borderSide: BorderSide(
                                    color: colors.primary,
                                    width: 2,
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: XzSpacing.sp4),
                          Container(
                            padding: const EdgeInsets.all(XzSpacing.sp4),
                            decoration: BoxDecoration(
                              color: xzColors.card,
                              borderRadius: BorderRadius.circular(XzRadius.lg),
                              boxShadow: xzShadows.level1,
                            ),
                            child: Row(
                              children: <Widget>[
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: <Widget>[
                                      Text(
                                        '每动作组数',
                                        style: theme.textTheme.titleSmall,
                                      ),
                                      const SizedBox(height: 2),
                                      Semantics(
                                        identifier:
                                            'plan-editor-estimated-minutes',
                                        container: true,
                                        child: Text(
                                          _exerciseIds.isEmpty
                                              ? '选动作后实时估算时长'
                                              : '预计 $estimatedMins 分钟 · ${_exerciseIds.length} 个动作',
                                          style: theme.textTheme.bodySmall,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: <Widget>[
                                    Semantics(
                                      identifier: 'plan-editor-sets-dec',
                                      button: true,
                                      label: '减少组数',
                                      container: true,
                                      child: IconButton.filledTonal(
                                        onPressed: _setsPerExercise > 1
                                            ? () => setState(
                                                () => _setsPerExercise -= 1,
                                              )
                                            : null,
                                        icon: const Icon(
                                          Icons.remove_rounded,
                                          size: 18,
                                        ),
                                      ),
                                    ),
                                    Padding(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 10,
                                      ),
                                      child: Semantics(
                                        identifier: 'plan-editor-sets-value',
                                        container: true,
                                        child: Text(
                                          '$_setsPerExercise 组',
                                          style: xzTabular(
                                            theme.textTheme.titleSmall,
                                          ),
                                        ),
                                      ),
                                    ),
                                    Semantics(
                                      identifier: 'plan-editor-sets-inc',
                                      button: true,
                                      label: '增加组数',
                                      container: true,
                                      child: IconButton.filledTonal(
                                        onPressed: _setsPerExercise < 6
                                            ? () => setState(
                                                () => _setsPerExercise += 1,
                                              )
                                            : null,
                                        icon: const Icon(
                                          Icons.add_rounded,
                                          size: 18,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: XzSpacing.sp5),
                          Row(
                            children: <Widget>[
                              Expanded(
                                child: Text(
                                  '动作清单（${_exerciseIds.length}）',
                                  style: theme.textTheme.titleMedium,
                                ),
                              ),
                              Semantics(
                                identifier: 'plan-editor-open-picker-button',
                                button: true,
                                container: true,
                                child: FilledButton.tonalIcon(
                                  onPressed: () =>
                                      unawaited(_openExercisePicker()),
                                  icon: const Icon(Icons.add_rounded, size: 18),
                                  label: const Text('选动作'),
                                ),
                              ),
                            ],
                          ),
                          if (_validationError != null) ...<Widget>[
                            const SizedBox(height: XzSpacing.sp2),
                            Semantics(
                              identifier: 'plan-editor-error',
                              container: true,
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: XzSpacing.sp3,
                                  vertical: 8,
                                ),
                                decoration: BoxDecoration(
                                  color: colors.errorContainer,
                                  borderRadius: BorderRadius.circular(
                                    XzRadius.sm,
                                  ),
                                ),
                                child: Text(
                                  _validationError!,
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: colors.onErrorContainer,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ),
                          ],
                          const SizedBox(height: XzSpacing.sp3),
                          if (_exerciseIds.isEmpty)
                            Container(
                              padding: const EdgeInsets.all(XzSpacing.sp5),
                              decoration: BoxDecoration(
                                color: xzColors.card,
                                borderRadius: BorderRadius.circular(
                                  XzRadius.lg,
                                ),
                                border: Border.all(
                                  color: colors.outlineVariant,
                                ),
                              ),
                              child: Column(
                                children: <Widget>[
                                  Icon(
                                    Icons.fitness_center_rounded,
                                    size: 28,
                                    color: colors.onSurfaceVariant,
                                  ),
                                  const SizedBox(height: XzSpacing.sp2),
                                  Text(
                                    '还没有添加动作，点右上角从 168 动作库挑选吧',
                                    style: theme.textTheme.bodySmall,
                                    textAlign: TextAlign.center,
                                  ),
                                ],
                              ),
                            )
                          else
                            Column(
                              children: List<Widget>.generate(
                                _exerciseIds.length,
                                (int index) {
                                  final ExerciseEntry? entry =
                                      ExerciseCatalog.byId(_exerciseIds[index]);
                                  if (entry == null) {
                                    return const SizedBox.shrink();
                                  }
                                  return Padding(
                                    padding: const EdgeInsets.only(
                                      bottom: XzSpacing.sp2,
                                    ),
                                    child: _SelectedExerciseRow(
                                      index: index,
                                      total: _exerciseIds.length,
                                      entry: entry,
                                      profile: profile,
                                      onMoveUp: () => _moveExercise(index, -1),
                                      onMoveDown: () => _moveExercise(index, 1),
                                      onRemove: () => _removeExercise(index),
                                    ),
                                  );
                                },
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.fromLTRB(
                      XzSpacing.sp5,
                      XzSpacing.sp3,
                      XzSpacing.sp5,
                      XzSpacing.sp4,
                    ),
                    decoration: BoxDecoration(
                      color: colors.surface,
                      border: Border(
                        top: BorderSide(color: colors.outlineVariant),
                      ),
                    ),
                    child: Semantics(
                      identifier: 'plan-editor-save-button',
                      button: true,
                      container: true,
                      child: FilledButton(
                        onPressed: _savePlan,
                        child: Text(
                          _exerciseIds.isEmpty
                              ? '保存计划'
                              : '保存计划（${_exerciseIds.length} 动作 · 约 $estimatedMins 分钟）',
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SelectedExerciseRow extends StatelessWidget {
  const _SelectedExerciseRow({
    required this.index,
    required this.total,
    required this.entry,
    required this.profile,
    required this.onMoveUp,
    required this.onMoveDown,
    required this.onRemove,
  });

  final int index;
  final int total;
  final ExerciseEntry entry;
  final UserProfile profile;
  final VoidCallback onMoveUp;
  final VoidCallback onMoveDown;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colors = theme.colorScheme;
    final XzColors xzColors = context.xzColors;
    final List<BodyLimitation> conflicts = entry.conflictingLimitations(
      profile.limitations,
    );
    final bool supported = entry.isSupportedByEquipment(profile.equipmentIds);

    return Semantics(
      identifier: 'plan-editor-selected-$index',
      container: true,
      explicitChildNodes: true,
      child: Container(
        padding: const EdgeInsets.fromLTRB(
          XzSpacing.sp3,
          10,
          XzSpacing.sp2,
          10,
        ),
        decoration: BoxDecoration(
          color: xzColors.card,
          borderRadius: BorderRadius.circular(XzRadius.md),
          border: Border.all(color: colors.outlineVariant),
        ),
        child: Row(
          children: <Widget>[
            Container(
              width: 26,
              height: 26,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: xzColors.primarySoft,
                shape: BoxShape.circle,
              ),
              child: Text(
                '${index + 1}',
                style: xzTabular(theme.textTheme.labelSmall).copyWith(
                  color: xzColors.onPrimarySoft,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            const SizedBox(width: XzSpacing.sp3),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(entry.name, style: theme.textTheme.titleSmall),
                  const SizedBox(height: 2),
                  Text(
                    '${entry.muscleGroupLabel} · ${entry.equipmentSummary} · ${entry.repsSummary}',
                    style: theme.textTheme.bodySmall,
                  ),
                  if (conflicts.isNotEmpty) ...<Widget>[
                    const SizedBox(height: 4),
                    Text(
                      '伤病提醒：避开${conflicts.map((BodyLimitation e) => e.label).join('、')}负担',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: xzColors.onSecondarySoft,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ] else if (!supported) ...<Widget>[
                    const SizedBox(height: 4),
                    Text(
                      '需补充器材：${entry.equipmentSummary}',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            Semantics(
              identifier: 'plan-editor-move-up-$index',
              button: true,
              label: '上移${entry.name}',
              container: true,
              child: IconButton(
                onPressed: index > 0 ? onMoveUp : null,
                visualDensity: VisualDensity.compact,
                icon: const Icon(Icons.keyboard_arrow_up_rounded, size: 20),
              ),
            ),
            Semantics(
              identifier: 'plan-editor-move-down-$index',
              button: true,
              label: '下移${entry.name}',
              container: true,
              child: IconButton(
                onPressed: index < total - 1 ? onMoveDown : null,
                visualDensity: VisualDensity.compact,
                icon: const Icon(Icons.keyboard_arrow_down_rounded, size: 20),
              ),
            ),
            Semantics(
              identifier: 'plan-editor-remove-$index',
              button: true,
              label: '移除${entry.name}',
              container: true,
              child: IconButton(
                onPressed: onRemove,
                visualDensity: VisualDensity.compact,
                icon: Icon(
                  Icons.delete_outline_rounded,
                  size: 19,
                  color: colors.onSurfaceVariant,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
