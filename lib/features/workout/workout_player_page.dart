import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/app_theme.dart';
import '../../app/shell_controller.dart';
import '../../shared/models/fitness_models.dart';
import '../../shared/widgets/muscle_map/muscle_map.dart';
import '../../shared/widgets/xz_option_widgets.dart';
import '../exercises/exercise_catalog.dart';
import '../exercises/exercise_detail_sheet.dart';
import '../exercises/exercise_gif_player.dart';
import '../exercises/exercise_models.dart';
import 'workout_session_controller.dart';

class WorkoutPlayerPage extends StatefulWidget {
  const WorkoutPlayerPage({
    super.key,
    required this.shellController,
    required this.session,
    this.autoStartTimers = true,
  });

  final ShellController shellController;
  final WorkoutSessionPlan session;
  final bool autoStartTimers;

  @override
  State<WorkoutPlayerPage> createState() => _WorkoutPlayerPageState();
}

class _WorkoutPlayerPageState extends State<WorkoutPlayerPage> {
  late final WorkoutSessionController _workoutController;
  bool _exitSheetOpen = false;

  @override
  void initState() {
    super.initState();
    _workoutController = WorkoutSessionController(
      shellController: widget.shellController,
      session: widget.session,
      autoStartTimers: widget.autoStartTimers,
    );
  }

  @override
  void dispose() {
    _workoutController.dispose();
    super.dispose();
  }

  void _handleExit() {
    unawaited(Navigator.of(context).maybePop());
  }

  Future<void> _showExitConfirmSheet() async {
    if (_workoutController.isFinished ||
        !_workoutController.hasAnyCompletedSet) {
      if (mounted) {
        Navigator.of(context).pop();
      }
      return;
    }
    if (_exitSheetOpen) {
      return;
    }
    _exitSheetOpen = true;
    bool? shouldLeave;
    try {
      shouldLeave = await showModalBottomSheet<bool>(
        context: context,
        useSafeArea: true,
        builder: (BuildContext sheetContext) {
          final ThemeData theme = Theme.of(sheetContext);
          final ColorScheme colors = theme.colorScheme;
          return Semantics(
            identifier: 'workout-exit-confirm-sheet',
            container: true,
            explicitChildNodes: true,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                XzSpacing.sp5,
                XzSpacing.sp4,
                XzSpacing.sp5,
                XzSpacing.sp5,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  Text('先退出本次跟练？', style: theme.textTheme.titleLarge),
                  const SizedBox(height: XzSpacing.sp2),
                  Text(
                    '当前已打勾 ${_workoutController.totalCompletedSets} 组。你可以直接点右上角「完成」保存记录，或放弃本次记录返回今日。',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: XzSpacing.sp4),
                  Semantics(
                    identifier: 'workout-exit-continue-button',
                    button: true,
                    container: true,
                    child: FilledButton(
                      onPressed: () => Navigator.of(sheetContext).pop(false),
                      child: const Text('继续跟练'),
                    ),
                  ),
                  const SizedBox(height: XzSpacing.sp2),
                  Semantics(
                    identifier: 'workout-exit-discard-button',
                    button: true,
                    container: true,
                    child: FilledButton.tonal(
                      onPressed: () => Navigator.of(sheetContext).pop(true),
                      child: const Text('放弃记录并返回今日'),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      );
    } finally {
      _exitSheetOpen = false;
    }
    if (shouldLeave == true && mounted) {
      Navigator.of(context).pop();
    }
  }

  void _openCoachReview() {
    final WorkoutFeelingOption? feeling = workoutFeelingById(
      _workoutController.selectedFeeling,
    );
    final String feelingText = feeling == null
        ? '未选体感'
        : '体感「${feeling.label}」';
    final String prompt =
        '帮我复盘刚才的训练「${_workoutController.sessionTitle}」（完成 ${_workoutController.summaryCompletedSets} 组，${_workoutController.summaryMinutes} 分钟，$feelingText），给下次训练一点建议';
    widget.shellController.openCoachWithPrompt(prompt);
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge(<Listenable>[
        _workoutController,
        widget.shellController,
      ]),
      builder: (BuildContext context, Widget? child) {
        final bool hasProgress =
            !_workoutController.isFinished &&
            _workoutController.hasAnyCompletedSet;
        return PopScope<Object?>(
          canPop: !hasProgress,
          onPopInvokedWithResult: (bool didPop, Object? result) {
            if (didPop) {
              return;
            }
            unawaited(_showExitConfirmSheet());
          },
          child: Scaffold(
            body: SafeArea(
              bottom: false,
              child: Align(
                alignment: Alignment.topCenter,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 430),
                  child: _workoutController.isFinished
                      ? _WorkoutSummaryView(
                          shellController: widget.shellController,
                          workoutController: _workoutController,
                          onDone: () => Navigator.of(context).pop(),
                          onReviewWithCoach: _openCoachReview,
                        )
                      : _ActiveWorkoutView(
                          shellController: widget.shellController,
                          workoutController: _workoutController,
                          onExit: _handleExit,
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

class _ActiveWorkoutView extends StatelessWidget {
  const _ActiveWorkoutView({
    required this.shellController,
    required this.workoutController,
    required this.onExit,
  });

  final ShellController shellController;
  final WorkoutSessionController workoutController;
  final VoidCallback onExit;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colors = theme.colorScheme;
    final XzColors xzColors = context.xzColors;
    final XzShadows xzShadows = context.xzShadows;
    final UserProfile profile = shellController.profile;
    final WorkoutExerciseItem item = workoutController.currentItem;
    final ExerciseEntry? entry = item.entry;
    final WorkoutExerciseItem? nextItem = workoutController.nextItem;
    final List<BodyLimitation> conflicts = entry == null
        ? const <BodyLimitation>[]
        : entry.conflictingLimitations(profile.limitations);
    final bool isTimed =
        entry != null &&
        (entry.exerciseType == ExerciseCategoryType.timed || entry.unit == '秒');
    final bool usesWeight =
        item.prevWeightKg > 0 ||
        (entry != null && entry.exerciseType == ExerciseCategoryType.strength);

    return Semantics(
      identifier: 'workout-player-page',
      container: true,
      explicitChildNodes: true,
      child: Stack(
        children: <Widget>[
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  XzSpacing.sp4,
                  XzSpacing.sp2,
                  XzSpacing.sp4,
                  XzSpacing.sp2,
                ),
                child: Row(
                  children: <Widget>[
                    Semantics(
                      identifier: 'workout-exit-button',
                      button: true,
                      label: '退出跟练',
                      container: true,
                      child: IconButton(
                        onPressed: onExit,
                        style: IconButton.styleFrom(
                          backgroundColor: colors.surfaceContainerHigh,
                          minimumSize: const Size(44, 44),
                        ),
                        icon: const Icon(Icons.close_rounded, size: 20),
                      ),
                    ),
                    const SizedBox(width: XzSpacing.sp2),
                    Expanded(
                      child: Column(
                        children: <Widget>[
                          Text(
                            workoutController.sessionTitle,
                            style: theme.textTheme.bodySmall?.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          Semantics(
                            identifier: 'workout-elapsed-timer',
                            container: true,
                            child: Text(
                              formatMmSs(workoutController.elapsedSeconds),
                              style: xzTabular(theme.textTheme.titleLarge)
                                  .copyWith(
                                    fontSize: 22,
                                    height: 28 / 22,
                                    fontWeight: FontWeight.w700,
                                  ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: XzSpacing.sp2),
                    Semantics(
                      identifier: 'workout-finish-button',
                      button: true,
                      container: true,
                      child: FilledButton(
                        onPressed: workoutController.finishWorkout,
                        style: FilledButton.styleFrom(
                          backgroundColor: colors.inverseSurface,
                          foregroundColor: colors.onInverseSurface,
                          minimumSize: const Size(72, 44),
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                        ),
                        child: const Text('完成'),
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: XzSpacing.sp4),
                child: Row(
                  children: List<Widget>.generate(
                    workoutController.items.length,
                    (int i) {
                      final WorkoutExerciseItem segItem =
                          workoutController.items[i];
                      final double ratio = segItem.sets.isEmpty
                          ? 0
                          : segItem.doneCount / segItem.sets.length;
                      final bool active = i == workoutController.currentIndex;
                      return Expanded(
                        child: Padding(
                          padding: EdgeInsets.only(
                            right: i < workoutController.items.length - 1
                                ? 6
                                : 0,
                          ),
                          child: Semantics(
                            identifier: 'workout-progress-seg-$i',
                            button: true,
                            selected: active,
                            label:
                                '第 ${i + 1} 个动作：${segItem.entry?.name ?? segItem.exerciseId}',
                            container: true,
                            child: GestureDetector(
                              behavior: HitTestBehavior.opaque,
                              onTap: () => workoutController.selectExercise(i),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 8,
                                ),
                                child: Container(
                                  height: active ? 7 : 5,
                                  decoration: BoxDecoration(
                                    color: colors.surfaceContainerHighest,
                                    borderRadius: BorderRadius.circular(999),
                                    border: active
                                        ? Border.all(
                                            color: colors.primary,
                                            width: 1,
                                          )
                                        : null,
                                  ),
                                  clipBehavior: Clip.antiAlias,
                                  child: FractionallySizedBox(
                                    alignment: Alignment.centerLeft,
                                    widthFactor: ratio.clamp(0.0, 1.0),
                                    child: Container(
                                      color: colors.primaryContainer,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),
              Expanded(
                child: SingleChildScrollView(
                  padding: EdgeInsets.fromLTRB(
                    XzSpacing.sp4,
                    XzSpacing.sp2,
                    XzSpacing.sp4,
                    workoutController.isResting ? 148 : 36,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      if (workoutController.notice != null) ...<Widget>[
                        Semantics(
                          identifier: 'workout-notice',
                          container: true,
                          explicitChildNodes: true,
                          child: Container(
                            margin: const EdgeInsets.only(
                              bottom: XzSpacing.sp3,
                            ),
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
                                  Icons.info_outline_rounded,
                                  size: 16,
                                  color: colors.onInverseSurface,
                                ),
                                const SizedBox(width: XzSpacing.sp2),
                                Expanded(
                                  child: Text(
                                    workoutController.notice!,
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      color: colors.onInverseSurface,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                                if (workoutController.lastRestCueStatus !=
                                    RestCueStatus.none) ...<Widget>[
                                  const SizedBox(width: XzSpacing.sp2),
                                  Semantics(
                                    identifier:
                                        workoutController.lastRestCueStatus ==
                                            RestCueStatus.alerted
                                        ? 'workout-rest-cue-alerted'
                                        : 'workout-rest-cue-muted',
                                    container: true,
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 2,
                                      ),
                                      decoration: BoxDecoration(
                                        color: colors.onInverseSurface
                                            .withValues(alpha: 0.16),
                                        borderRadius: BorderRadius.circular(
                                          999,
                                        ),
                                      ),
                                      child: Text(
                                        workoutController.lastRestCueStatus ==
                                                RestCueStatus.alerted
                                            ? '已提醒'
                                            : '已静音',
                                        style: theme.textTheme.labelSmall
                                            ?.copyWith(
                                              color: colors.onInverseSurface,
                                              fontWeight: FontWeight.w700,
                                            ),
                                      ),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ),
                      ],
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
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: <Widget>[
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: <Widget>[
                                      Text(
                                        '动作 ${workoutController.currentIndex + 1} / ${workoutController.items.length} · ${entry?.muscleGroupLabel ?? '训练'}',
                                        style: theme.textTheme.bodySmall
                                            ?.copyWith(
                                              color: colors.primary,
                                              fontWeight: FontWeight.w700,
                                            ),
                                      ),
                                      const SizedBox(height: 4),
                                      Semantics(
                                        identifier: 'workout-exercise-name',
                                        container: true,
                                        child: Text(
                                          entry?.name ?? item.exerciseId,
                                          style: theme.textTheme.headlineMedium,
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        '${entry?.equipmentSummary ?? '徒手'} · 组间休息 ${workoutController.defaultRestSeconds} 秒',
                                        style: theme.textTheme.bodySmall,
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: XzSpacing.sp3),
                                Container(
                                  width: 64,
                                  height: 92,
                                  padding: const EdgeInsets.all(4),
                                  decoration: BoxDecoration(
                                    color: colors.surfaceContainer,
                                    borderRadius: BorderRadius.circular(
                                      XzRadius.sm,
                                    ),
                                  ),
                                  child: MuscleMap(
                                    gender: profile.gender,
                                    side:
                                        entry?.defaultSide ??
                                        MuscleMapSide.front,
                                    mode: MuscleMapMode.thumbnail,
                                    hotParts:
                                        entry?.primaryPartSet ??
                                        const <String>{},
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: XzSpacing.sp3),
                            ExerciseGifPlayer(
                              exerciseId: item.exerciseId,
                              exerciseName: entry?.name ?? item.exerciseId,
                              compact: true,
                              expandable: true,
                            ),
                            const SizedBox(height: XzSpacing.sp3),
                            Row(
                              children: <Widget>[
                                Expanded(
                                  child: Semantics(
                                    identifier: 'workout-swap-button',
                                    button: true,
                                    container: true,
                                    child: FilledButton.tonalIcon(
                                      onPressed:
                                          workoutController.swapCurrentExercise,
                                      icon: const Icon(
                                        Icons.swap_horiz_rounded,
                                        size: 18,
                                      ),
                                      label: const Text('换替代动作'),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: XzSpacing.sp2),
                                Expanded(
                                  child: Semantics(
                                    identifier: 'workout-detail-button',
                                    button: true,
                                    container: true,
                                    child: FilledButton.tonalIcon(
                                      onPressed: entry == null
                                          ? null
                                          : () {
                                              unawaited(
                                                showExerciseDetailSheet(
                                                  context,
                                                  exercise: entry,
                                                  controller: shellController,
                                                ),
                                              );
                                            },
                                      icon: const Icon(
                                        Icons.info_outline_rounded,
                                        size: 18,
                                      ),
                                      label: const Text('动作要点'),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            if (conflicts.isNotEmpty) ...<Widget>[
                              const SizedBox(height: XzSpacing.sp3),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: XzSpacing.sp3,
                                  vertical: 8,
                                ),
                                decoration: BoxDecoration(
                                  color: xzColors.secondarySoft,
                                  borderRadius: BorderRadius.circular(
                                    XzRadius.sm,
                                  ),
                                ),
                                child: Row(
                                  children: <Widget>[
                                    Icon(
                                      Icons.shield_outlined,
                                      size: 16,
                                      color: xzColors.onSecondarySoft,
                                    ),
                                    const SizedBox(width: 6),
                                    Expanded(
                                      child: Text(
                                        '你记录了「${conflicts.map((BodyLimitation c) => c.label).join('、')}」需要留意，建议点「换替代动作」。',
                                        style: theme.textTheme.bodySmall
                                            ?.copyWith(
                                              color: xzColors.onSecondarySoft,
                                              fontWeight: FontWeight.w600,
                                            ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(height: XzSpacing.sp4),
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: XzSpacing.sp2,
                          vertical: 4,
                        ),
                        child: Row(
                          children: <Widget>[
                            SizedBox(
                              width: 28,
                              child: Text(
                                '组',
                                style: theme.textTheme.bodySmall,
                              ),
                            ),
                            Expanded(
                              flex: 3,
                              child: Text(
                                '上次参考',
                                style: theme.textTheme.bodySmall,
                              ),
                            ),
                            Expanded(
                              flex: 3,
                              child: Text(
                                '重量 kg',
                                textAlign: TextAlign.center,
                                style: theme.textTheme.bodySmall,
                              ),
                            ),
                            Expanded(
                              flex: 3,
                              child: Text(
                                isTimed ? '秒数' : '次数',
                                textAlign: TextAlign.center,
                                style: theme.textTheme.bodySmall,
                              ),
                            ),
                            const SizedBox(
                              width: 56,
                              child: Text(
                                '打勾',
                                textAlign: TextAlign.center,
                                style: TextStyle(fontSize: 12),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 4),
                      for (int i = 0; i < item.sets.length; i += 1)
                        _WorkoutSetRowTile(
                          key: ValueKey<String>(
                            '${workoutController.currentIndex}-${item.exerciseId}-set-${i + 1}',
                          ),
                          index: i,
                          row: item.sets[i],
                          prevWeightKg: item.prevWeightKg,
                          prevReps: item.prevReps,
                          unit: entry?.unit ?? '次',
                          usesWeight: usesWeight,
                          isTimed: isTimed,
                          isTimerActive:
                              workoutController.activeSetTimerIndex == i,
                          timerRemainingSeconds:
                              workoutController.setTimerRemainingSeconds,
                          onWeightChanged: (double w) =>
                              workoutController.updateSetWeight(i, w),
                          onRepsChanged: (int r) =>
                              workoutController.updateSetReps(i, r),
                          onToggleDone: () =>
                              workoutController.toggleSetDone(i),
                          onToggleSetTimer: () =>
                              workoutController.startSetTimer(i),
                        ),
                      const SizedBox(height: XzSpacing.sp2),
                      Semantics(
                        identifier: 'workout-add-set-button',
                        button: true,
                        container: true,
                        child: FilledButton.tonalIcon(
                          onPressed: workoutController.addSet,
                          icon: const Icon(Icons.add_rounded, size: 18),
                          label: const Text('加一组'),
                        ),
                      ),
                      if (nextItem != null) ...<Widget>[
                        const SizedBox(height: XzSpacing.sp4),
                        XzGroupedCard(
                          children: <Widget>[
                            InkWell(
                              onTap: () => workoutController.selectExercise(
                                workoutController.currentIndex + 1,
                              ),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: XzSpacing.sp4,
                                  vertical: 12,
                                ),
                                child: Row(
                                  children: <Widget>[
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: <Widget>[
                                          Text(
                                            '下一个动作',
                                            style: theme.textTheme.bodySmall,
                                          ),
                                          Text(
                                            nextItem.entry?.name ??
                                                nextItem.exerciseId,
                                            style: theme.textTheme.titleSmall,
                                          ),
                                        ],
                                      ),
                                    ),
                                    Icon(
                                      Icons.chevron_right_rounded,
                                      color: colors.onSurfaceVariant,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                      if (entry != null && entry.tip.isNotEmpty) ...<Widget>[
                        const SizedBox(height: XzSpacing.sp3),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Icon(
                              Icons.spa_outlined,
                              size: 16,
                              color: colors.onSurfaceVariant,
                            ),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                entry.tip,
                                style: theme.textTheme.bodySmall,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ],
          ),
          if (workoutController.isResting)
            Positioned(
              left: XzSpacing.sp3,
              right: XzSpacing.sp3,
              bottom: XzSpacing.sp4,
              child: _RestCountdownBar(
                remainingSeconds: workoutController.restRemainingSeconds,
                progress: workoutController.restProgress,
                restSoundEnabled: workoutController.restSoundEnabled,
                onMinus15: () => workoutController.shiftRest(-15),
                onPlus15: () => workoutController.shiftRest(15),
                onSkip: workoutController.skipRest,
              ),
            ),
        ],
      ),
    );
  }
}

class _WorkoutSetRowTile extends StatefulWidget {
  const _WorkoutSetRowTile({
    super.key,
    required this.index,
    required this.row,
    required this.prevWeightKg,
    required this.prevReps,
    required this.unit,
    required this.usesWeight,
    required this.isTimed,
    required this.isTimerActive,
    required this.timerRemainingSeconds,
    required this.onWeightChanged,
    required this.onRepsChanged,
    required this.onToggleDone,
    required this.onToggleSetTimer,
  });

  final int index;
  final WorkoutSetRow row;
  final double prevWeightKg;
  final int prevReps;
  final String unit;
  final bool usesWeight;
  final bool isTimed;
  final bool isTimerActive;
  final int timerRemainingSeconds;
  final ValueChanged<double> onWeightChanged;
  final ValueChanged<int> onRepsChanged;
  final VoidCallback onToggleDone;
  final VoidCallback onToggleSetTimer;

  @override
  State<_WorkoutSetRowTile> createState() => _WorkoutSetRowTileState();
}

class _WorkoutSetRowTileState extends State<_WorkoutSetRowTile> {
  late final TextEditingController _weightController;
  late final TextEditingController _repsController;
  late final FocusNode _weightFocusNode;
  late final FocusNode _repsFocusNode;

  static String _formatWeight(double weightKg) {
    return weightKg == weightKg.roundToDouble()
        ? weightKg.toStringAsFixed(0)
        : weightKg.toStringAsFixed(1);
  }

  @override
  void initState() {
    super.initState();
    _weightController = TextEditingController(
      text: _formatWeight(widget.row.weightKg),
    );
    _repsController = TextEditingController(text: '${widget.row.reps}');
    _weightFocusNode = FocusNode()..addListener(_handleWeightFocusChange);
    _repsFocusNode = FocusNode()..addListener(_handleRepsFocusChange);
  }

  @override
  void didUpdateWidget(covariant _WorkoutSetRowTile oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!_weightFocusNode.hasFocus) {
      final String formattedWeight = _formatWeight(widget.row.weightKg);
      if (_weightController.text != formattedWeight) {
        _weightController.value = TextEditingValue(
          text: formattedWeight,
          selection: TextSelection.collapsed(offset: formattedWeight.length),
        );
      }
    }
    if (!_repsFocusNode.hasFocus) {
      final String formattedReps = '${widget.row.reps}';
      if (_repsController.text != formattedReps) {
        _repsController.value = TextEditingValue(
          text: formattedReps,
          selection: TextSelection.collapsed(offset: formattedReps.length),
        );
      }
    }
  }

  void _handleWeightFocusChange() {
    if (_weightFocusNode.hasFocus) {
      return;
    }
    final double? parsed = double.tryParse(_weightController.text.trim());
    if (parsed != null && parsed.isFinite) {
      final double clamped = parsed.clamp(0, 300).toDouble();
      widget.onWeightChanged(clamped);
      final String normalized = _formatWeight(clamped);
      if (_weightController.text != normalized) {
        _weightController.value = TextEditingValue(
          text: normalized,
          selection: TextSelection.collapsed(offset: normalized.length),
        );
      }
    } else {
      final String fallback = _formatWeight(widget.row.weightKg);
      _weightController.value = TextEditingValue(
        text: fallback,
        selection: TextSelection.collapsed(offset: fallback.length),
      );
    }
  }

  void _handleRepsFocusChange() {
    if (_repsFocusNode.hasFocus) {
      return;
    }
    final int? parsed = int.tryParse(_repsController.text.trim());
    if (parsed != null && parsed > 0) {
      final int clamped = parsed.clamp(1, 300);
      widget.onRepsChanged(clamped);
      final String normalized = '$clamped';
      if (_repsController.text != normalized) {
        _repsController.value = TextEditingValue(
          text: normalized,
          selection: TextSelection.collapsed(offset: normalized.length),
        );
      }
    } else {
      final String fallback = '${widget.row.reps}';
      _repsController.value = TextEditingValue(
        text: fallback,
        selection: TextSelection.collapsed(offset: fallback.length),
      );
    }
  }

  @override
  void dispose() {
    _weightFocusNode.removeListener(_handleWeightFocusChange);
    _repsFocusNode.removeListener(_handleRepsFocusChange);
    _weightFocusNode.dispose();
    _repsFocusNode.dispose();
    _weightController.dispose();
    _repsController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colors = theme.colorScheme;
    final XzColors xzColors = context.xzColors;
    final bool done = widget.row.done;
    final String prevLabel = widget.prevWeightKg > 0
        ? '${_formatWeight(widget.prevWeightKg)}kg×${widget.prevReps}'
        : '${widget.prevReps}${widget.unit}';

    return Semantics(
      identifier: 'workout-set-row-${widget.index}',
      container: true,
      explicitChildNodes: true,
      child: AnimatedContainer(
        duration: XzMotion.resolve(context, XzMotion.fast),
        margin: const EdgeInsets.only(bottom: XzSpacing.sp2),
        padding: const EdgeInsets.symmetric(
          horizontal: XzSpacing.sp2,
          vertical: 8,
        ),
        decoration: BoxDecoration(
          color: done ? xzColors.primarySoft : xzColors.card,
          borderRadius: BorderRadius.circular(XzRadius.md),
          border: Border.all(
            color: done ? colors.primaryContainer : colors.outlineVariant,
          ),
        ),
        child: Column(
          children: <Widget>[
            Row(
              children: <Widget>[
                SizedBox(
                  width: 28,
                  child: Text(
                    '${widget.index + 1}',
                    style: xzTabular(theme.textTheme.titleSmall)
                        .copyWith(fontWeight: FontWeight.w700),
                  ),
                ),
                Expanded(
                  flex: 3,
                  child: Text(
                    prevLabel,
                    style: xzTabular(theme.textTheme.bodySmall),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                Expanded(
                  flex: 3,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: widget.usesWeight
                        ? Semantics(
                            identifier: 'workout-set-weight-${widget.index}',
                            textField: true,
                            container: true,
                            child: TextField(
                              controller: _weightController,
                              focusNode: _weightFocusNode,
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                    decimal: true,
                                  ),
                              inputFormatters: <TextInputFormatter>[
                                FilteringTextInputFormatter.allow(
                                  RegExp(r'[0-9.]'),
                                ),
                              ],
                              textAlign: TextAlign.center,
                              style: xzTabular(theme.textTheme.titleMedium)
                                  .copyWith(fontSize: 16),
                              decoration: const InputDecoration(
                                isDense: true,
                                contentPadding: EdgeInsets.symmetric(
                                  horizontal: 6,
                                  vertical: 10,
                                ),
                              ),
                              onChanged: (String value) {
                                final double? parsed = double.tryParse(
                                  value.trim(),
                                );
                                if (parsed != null && parsed.isFinite) {
                                  widget.onWeightChanged(parsed);
                                }
                              },
                            ),
                          )
                        : Container(
                            height: 40,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: colors.surfaceContainer,
                              borderRadius: BorderRadius.circular(XzRadius.sm),
                            ),
                            child: Text(
                              '自重',
                              style: theme.textTheme.bodySmall?.copyWith(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                  ),
                ),
                Expanded(
                  flex: 3,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: Semantics(
                      identifier: 'workout-set-reps-${widget.index}',
                      textField: true,
                      container: true,
                      child: TextField(
                        controller: _repsController,
                        focusNode: _repsFocusNode,
                        keyboardType: TextInputType.number,
                        inputFormatters: <TextInputFormatter>[
                          FilteringTextInputFormatter.digitsOnly,
                        ],
                        textAlign: TextAlign.center,
                        style: xzTabular(theme.textTheme.titleMedium)
                            .copyWith(fontSize: 16),
                        decoration: const InputDecoration(
                          isDense: true,
                          contentPadding: EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 10,
                          ),
                        ),
                        onChanged: (String value) {
                          final int? parsed = int.tryParse(value.trim());
                          if (parsed != null && parsed > 0) {
                            widget.onRepsChanged(parsed);
                          }
                        },
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 4),
                Semantics(
                  identifier: 'workout-set-check-${widget.index}',
                  button: true,
                  toggled: done,
                  label: '完成第 ${widget.index + 1} 组',
                  container: true,
                  child: InkWell(
                    onTap: widget.onToggleDone,
                    borderRadius: BorderRadius.circular(XzRadius.md),
                    child: AnimatedContainer(
                      duration: XzMotion.resolve(context, XzMotion.fast),
                      width: 52,
                      height: 52,
                      decoration: BoxDecoration(
                        color: done
                            ? colors.primaryContainer
                            : colors.surfaceContainerHigh,
                        borderRadius: BorderRadius.circular(XzRadius.md),
                        border: Border.all(
                          color: done ? colors.primary : colors.outlineVariant,
                          width: done ? 1.5 : 1,
                        ),
                      ),
                      child: Icon(
                        Icons.check_rounded,
                        size: 24,
                        color: done
                            ? colors.onPrimaryContainer
                            : colors.onSurfaceVariant,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            if (widget.isTimed && !done) ...<Widget>[
              const SizedBox(height: 8),
              Align(
                alignment: Alignment.centerRight,
                child: Semantics(
                  identifier: 'workout-set-timer-${widget.index}',
                  button: true,
                  container: true,
                  child: FilledButton.tonalIcon(
                    onPressed: widget.onToggleSetTimer,
                    style: FilledButton.styleFrom(
                      minimumSize: const Size(0, 36),
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                    ),
                    icon: Icon(
                      widget.isTimerActive
                          ? Icons.stop_rounded
                          : Icons.timer_outlined,
                      size: 16,
                    ),
                    label: Text(
                      widget.isTimerActive
                          ? '组内倒计时 ${formatMmSs(widget.timerRemainingSeconds)}'
                          : '开始本组 ${widget.row.reps}s 计时',
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _RestCountdownBar extends StatelessWidget {
  const _RestCountdownBar({
    required this.remainingSeconds,
    required this.progress,
    required this.restSoundEnabled,
    required this.onMinus15,
    required this.onPlus15,
    required this.onSkip,
  });

  final int remainingSeconds;
  final double progress;
  final bool restSoundEnabled;
  final VoidCallback onMinus15;
  final VoidCallback onPlus15;
  final VoidCallback onSkip;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colors = theme.colorScheme;
    final XzColors xzColors = context.xzColors;
    final XzShadows xzShadows = context.xzShadows;

    return Semantics(
      identifier: 'workout-rest-bar',
      container: true,
      explicitChildNodes: true,
      child: Container(
        padding: const EdgeInsets.fromLTRB(
          XzSpacing.sp4,
          XzSpacing.sp3,
          XzSpacing.sp4,
          XzSpacing.sp3,
        ),
        decoration: BoxDecoration(
          color: xzColors.restBar,
          borderRadius: BorderRadius.circular(XzRadius.xl),
          boxShadow: xzShadows.level2,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: <Widget>[
                Text(
                  '组间休息，喘口气',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: xzColors.onRestBar.withValues(alpha: 0.78),
                  ),
                ),
                Semantics(
                  identifier: 'workout-rest-sound-status',
                  container: true,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        Icon(
                          restSoundEnabled
                              ? Icons.notifications_active_outlined
                              : Icons.notifications_off_outlined,
                          size: 13,
                          color: xzColors.onRestBar,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          restSoundEnabled ? '提示音已开' : '已静音',
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: xzColors.onRestBar,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Row(
              children: <Widget>[
                Expanded(
                  child: Semantics(
                    identifier: 'workout-rest-time',
                    container: true,
                    child: Text(
                      formatMmSs(remainingSeconds),
                      style: xzTabular(theme.textTheme.displaySmall).copyWith(
                        color: xzColors.onRestBar,
                        fontSize: 32,
                        height: 38 / 32,
                      ),
                    ),
                  ),
                ),
                Semantics(
                  identifier: 'workout-rest-minus',
                  button: true,
                  container: true,
                  child: TextButton(
                    onPressed: onMinus15,
                    style: TextButton.styleFrom(
                      foregroundColor: xzColors.onRestBar,
                      backgroundColor: Colors.white.withValues(alpha: 0.12),
                      minimumSize: const Size(52, 40),
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                    ),
                    child: const Text('-15s'),
                  ),
                ),
                const SizedBox(width: 6),
                Semantics(
                  identifier: 'workout-rest-plus',
                  button: true,
                  container: true,
                  child: TextButton(
                    onPressed: onPlus15,
                    style: TextButton.styleFrom(
                      foregroundColor: xzColors.onRestBar,
                      backgroundColor: Colors.white.withValues(alpha: 0.12),
                      minimumSize: const Size(52, 40),
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                    ),
                    child: const Text('+15s'),
                  ),
                ),
                const SizedBox(width: 6),
                Semantics(
                  identifier: 'workout-rest-skip',
                  button: true,
                  container: true,
                  child: FilledButton(
                    onPressed: onSkip,
                    style: FilledButton.styleFrom(
                      backgroundColor: colors.primaryContainer,
                      foregroundColor: colors.onPrimaryContainer,
                      minimumSize: const Size(56, 40),
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                    ),
                    child: const Text('跳过'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: XzSpacing.sp2),
            ClipRRect(
              borderRadius: BorderRadius.circular(999),
              child: LinearProgressIndicator(
                value: progress,
                minHeight: 5,
                backgroundColor: Colors.white.withValues(alpha: 0.18),
                valueColor: AlwaysStoppedAnimation<Color>(
                  colors.secondaryContainer,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _WorkoutSummaryView extends StatelessWidget {
  const _WorkoutSummaryView({
    required this.shellController,
    required this.workoutController,
    required this.onDone,
    required this.onReviewWithCoach,
  });

  final ShellController shellController;
  final WorkoutSessionController workoutController;
  final VoidCallback onDone;
  final VoidCallback onReviewWithCoach;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colors = theme.colorScheme;
    final XzColors xzColors = context.xzColors;
    final XzShadows xzShadows = context.xzShadows;
    final UserProfile profile = shellController.profile;

    final Set<String> litParts = <String>{};
    final List<String> litGroupLabels = <String>[];
    for (final String exId in workoutController.summaryExerciseIds) {
      final ExerciseEntry? entry = ExerciseCatalog.byId(exId);
      if (entry == null) {
        continue;
      }
      litParts.addAll(entry.primaryParts);
      if (!litGroupLabels.contains(entry.muscleGroupLabel)) {
        litGroupLabels.add(entry.muscleGroupLabel);
      }
    }
    final String litSummary = litGroupLabels.isEmpty
        ? '全身唤醒'
        : litGroupLabels.join('、');
    final WorkoutFeelingOption? chosenFeeling = workoutFeelingById(
      workoutController.selectedFeeling,
    );

    return Semantics(
      identifier: 'workout-summary-page',
      container: true,
      explicitChildNodes: true,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(
          XzSpacing.sp5,
          XzSpacing.sp5,
          XzSpacing.sp5,
          XzSpacing.sp8,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Text(
              workoutController.sessionTitle,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodySmall?.copyWith(
                color: colors.primary,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              '练完啦',
              textAlign: TextAlign.center,
              style: theme.textTheme.headlineLarge?.copyWith(
                fontSize: 34,
                height: 44 / 34,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              '今天的你，又好好照顾了自己一次。',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: colors.onSurfaceVariant,
              ),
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
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: Column(
                          children: <Widget>[
                            SizedBox(
                              height: 156,
                              child: MuscleMap(
                                gender: profile.gender,
                                side: MuscleMapSide.front,
                                hotParts: litParts,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text('正面', style: theme.textTheme.bodySmall),
                          ],
                        ),
                      ),
                      Expanded(
                        child: Column(
                          children: <Widget>[
                            SizedBox(
                              height: 156,
                              child: MuscleMap(
                                gender: profile.gender,
                                side: MuscleMapSide.back,
                                hotParts: litParts,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text('背面', style: theme.textTheme.bodySmall),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: XzSpacing.sp2),
                  Semantics(
                    identifier: 'workout-summary-muscles',
                    container: true,
                    child: Text(
                      '本次点亮：$litSummary',
                      style: theme.textTheme.bodySmall?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: colors.primary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: XzSpacing.sp4),
            Row(
              children: <Widget>[
                Expanded(
                  child: _SummaryStatTile(
                    semanticsId: 'workout-summary-minutes',
                    value: '${workoutController.summaryMinutes} 分钟',
                    label: '计入时长',
                  ),
                ),
                const SizedBox(width: XzSpacing.sp2),
                Expanded(
                  child: _SummaryStatTile(
                    semanticsId: 'workout-summary-sets',
                    value: '${workoutController.summaryCompletedSets} 组',
                    label: '完成组数',
                  ),
                ),
                const SizedBox(width: XzSpacing.sp2),
                Expanded(
                  child: _SummaryStatTile(
                    semanticsId: 'workout-summary-streak',
                    value: workoutController.streakIncremented
                        ? '${shellController.streakDays} 天 (+1)'
                        : '${shellController.streakDays} 天',
                    label: '连续轻打卡',
                  ),
                ),
              ],
            ),
            const XzSectionHeader(title: '刚才感觉怎么样', trailing: '私教下次会参考'),
            Row(
              children: kWorkoutFeelingOptions.map((
                WorkoutFeelingOption option,
              ) {
                final bool selected =
                    workoutController.selectedFeeling == option.id;
                final IconData icon = switch (option.id) {
                  'easy' => Icons.wb_sunny_outlined,
                  'right' => Icons.favorite_border_rounded,
                  _ => Icons.bedtime_outlined,
                };
                return Expanded(
                  child: Padding(
                    padding: EdgeInsets.only(
                      right: option.id == 'tired' ? 0 : XzSpacing.sp2,
                    ),
                    child: Semantics(
                      identifier: 'workout-feel-${option.id}',
                      button: true,
                      selected: selected,
                      container: true,
                      child: InkWell(
                        onTap: () => workoutController.selectFeeling(option.id),
                        borderRadius: BorderRadius.circular(XzRadius.lg),
                        child: AnimatedContainer(
                          duration: XzMotion.resolve(context, XzMotion.fast),
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          decoration: BoxDecoration(
                            color: selected
                                ? xzColors.primarySoft
                                : xzColors.card,
                            borderRadius: BorderRadius.circular(XzRadius.lg),
                            border: Border.all(
                              color: selected
                                  ? colors.primary
                                  : colors.outlineVariant,
                              width: selected ? 2 : 1.5,
                            ),
                          ),
                          child: Column(
                            children: <Widget>[
                              Icon(
                                icon,
                                size: 22,
                                color: selected
                                    ? colors.primary
                                    : colors.onSurfaceVariant,
                              ),
                              const SizedBox(height: 6),
                              Text(
                                option.label,
                                style: theme.textTheme.titleSmall?.copyWith(
                                  color: selected
                                      ? colors.primary
                                      : colors.onSurface,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: XzSpacing.sp2),
            Semantics(
              identifier: 'workout-feel-reply',
              container: true,
              child: Text(
                chosenFeeling?.reply ?? '选一个最接近的体感，AI 私教下次会自动微调强度。',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: colors.onSurfaceVariant,
                ),
              ),
            ),
            const SizedBox(height: XzSpacing.sp5),
            Semantics(
              identifier: 'workout-summary-done-button',
              button: true,
              container: true,
              child: FilledButton(
                onPressed: onDone,
                child: const Text('收好记录，回到今日'),
              ),
            ),
            const SizedBox(height: XzSpacing.sp2),
            Semantics(
              identifier: 'workout-summary-coach-button',
              button: true,
              container: true,
              child: FilledButton.tonalIcon(
                onPressed: onReviewWithCoach,
                icon: const Icon(Icons.auto_awesome_rounded, size: 18),
                label: const Text('让 AI 私教复盘本次训练'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SummaryStatTile extends StatelessWidget {
  const _SummaryStatTile({
    required this.semanticsId,
    required this.value,
    required this.label,
  });

  final String semanticsId;
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final XzColors xzColors = context.xzColors;
    final XzShadows xzShadows = context.xzShadows;

    return Semantics(
      identifier: semanticsId,
      container: true,
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: XzSpacing.sp2,
          vertical: XzSpacing.sp3,
        ),
        decoration: BoxDecoration(
          color: xzColors.card,
          borderRadius: BorderRadius.circular(XzRadius.lg),
          boxShadow: xzShadows.level1,
        ),
        child: Column(
          children: <Widget>[
            Text(
              value,
              style: xzTabular(theme.textTheme.titleMedium)
                  .copyWith(fontWeight: FontWeight.w800),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 2),
            Text(label, style: theme.textTheme.bodySmall),
          ],
        ),
      ),
    );
  }
}
