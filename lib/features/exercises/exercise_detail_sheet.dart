import 'package:material_ui/material_ui.dart';

import '../../app/app_theme.dart';
import '../../app/shell_controller.dart';
import '../../shared/models/fitness_models.dart';
import '../../shared/widgets/muscle_map/muscle_map.dart';
import '../../shared/widgets/xz_option_widgets.dart';
import 'exercise_catalog.dart';
import 'exercise_gif_player.dart';
import 'exercise_models.dart';

Future<void> showExerciseDetailSheet(
  BuildContext context, {
  required ExerciseEntry exercise,
  required ShellController controller,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (BuildContext sheetContext) {
      return _ExerciseDetailSheetBody(
        initialExercise: exercise,
        controller: controller,
      );
    },
  );
}

class _ExerciseDetailSheetBody extends StatefulWidget {
  const _ExerciseDetailSheetBody({
    required this.initialExercise,
    required this.controller,
  });

  final ExerciseEntry initialExercise;
  final ShellController controller;

  @override
  State<_ExerciseDetailSheetBody> createState() =>
      _ExerciseDetailSheetBodyState();
}

class _ExerciseDetailSheetBodyState extends State<_ExerciseDetailSheetBody> {
  late ExerciseEntry _exercise;
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _exercise = widget.initialExercise;
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _selectAlternative(ExerciseEntry next) {
    setState(() {
      _exercise = next;
    });
    if (_scrollController.hasClients) {
      _scrollController.animateTo(
        0,
        duration: XzMotion.resolve(context, XzMotion.medium),
        curve: XzMotion.curve,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colors = theme.colorScheme;
    final XzColors xzColors = context.xzColors;
    final UserProfile profile = widget.controller.profile;
    final List<BodyLimitation> conflicts = _exercise.conflictingLimitations(
      profile.limitations,
    );
    final bool hasEquipment = _exercise.isSupportedByEquipment(
      profile.equipmentIds,
    );
    final List<ExerciseEntry> alternatives = ExerciseCatalog.alternativesFor(
      _exercise,
      ownedEquipmentIds: profile.equipmentIds,
      limitations: profile.limitations,
    );
    final double maxSheetHeight = MediaQuery.sizeOf(context).height * 0.9;

    return Semantics(
      identifier: 'exercise-detail-sheet',
      container: true,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: maxSheetHeight),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            const SizedBox(height: XzSpacing.sp2),
            Container(
              width: 36,
              height: 4,
              decoration: BoxDecoration(
                color: colors.outlineVariant,
                borderRadius: BorderRadius.circular(999),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                XzSpacing.sp5,
                XzSpacing.sp3,
                XzSpacing.sp3,
                XzSpacing.sp2,
              ),
              child: Row(
                children: <Widget>[
                  Expanded(
                    child: Semantics(
                      identifier: 'exercise-detail-title',
                      header: true,
                      container: true,
                      child: Text(
                        _exercise.name,
                        style: theme.textTheme.titleLarge,
                      ),
                    ),
                  ),
                  Semantics(
                    identifier: 'exercise-detail-close',
                    button: true,
                    label: '关闭动作详情',
                    container: true,
                    child: IconButton(
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.close_rounded),
                    ),
                  ),
                ],
              ),
            ),
            const Divider(),
            Flexible(
              child: SingleChildScrollView(
                controller: _scrollController,
                padding: const EdgeInsets.fromLTRB(
                  XzSpacing.sp5,
                  XzSpacing.sp4,
                  XzSpacing.sp5,
                  XzSpacing.sp5,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    ExerciseGifPlayer(
                      exerciseId: _exercise.id,
                      exerciseName: _exercise.name,
                    ),
                    const SizedBox(height: XzSpacing.sp3),
                    Container(
                      height: 192,
                      padding: const EdgeInsets.symmetric(
                        horizontal: XzSpacing.sp4,
                        vertical: XzSpacing.sp3,
                      ),
                      decoration: BoxDecoration(
                        color: colors.surfaceContainer.withValues(alpha: 0.72),
                        borderRadius: BorderRadius.circular(XzRadius.lg),
                        border: Border.all(
                          color: colors.outlineVariant.withValues(alpha: 0.65),
                        ),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: <Widget>[
                          MuscleMap(
                            gender: profile.gender,
                            side: MuscleMapSide.front,
                            mode: MuscleMapMode.regular,
                            hotParts: _exercise.primaryPartSet,
                            recoverParts: _exercise.secondaryPartSet,
                            semanticsId: 'exercise-detail-map-front',
                          ),
                          const SizedBox(width: XzSpacing.sp6),
                          MuscleMap(
                            gender: profile.gender,
                            side: MuscleMapSide.back,
                            mode: MuscleMapMode.regular,
                            hotParts: _exercise.primaryPartSet,
                            recoverParts: _exercise.secondaryPartSet,
                            semanticsId: 'exercise-detail-map-back',
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: XzSpacing.sp2),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: <Widget>[
                        _LegendSwatch(color: xzColors.muscleHot, label: '主练肌群'),
                        if (_exercise.secondaryParts.isNotEmpty) ...<Widget>[
                          const SizedBox(width: XzSpacing.sp4),
                          _LegendSwatch(
                            color: xzColors.muscleRecover,
                            label: '协同肌群',
                            hatched: true,
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: XzSpacing.sp3),
                    Wrap(
                      alignment: WrapAlignment.center,
                      spacing: XzSpacing.sp2,
                      runSpacing: XzSpacing.sp2,
                      children: <Widget>[
                        _MetaTag(label: '主练${_exercise.muscleGroupLabel}'),
                        _MetaTag(label: _exercise.equipmentSummary),
                        _MetaTag(label: _exercise.difficulty.label),
                        _MetaTag(label: _exercise.exerciseType.label),
                        _MetaTag(label: '建议 ${_exercise.repsSummary}'),
                      ],
                    ),
                    if (_exercise.jointCautionTags.isNotEmpty) ...<Widget>[
                      const SizedBox(height: XzSpacing.sp2),
                      Wrap(
                        alignment: WrapAlignment.center,
                        spacing: XzSpacing.sp2,
                        runSpacing: XzSpacing.sp1,
                        children: _exercise.jointCautionTags.map((String tag) {
                          return Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: xzColors.secondarySoft,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              '护关节提示：$tag',
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: xzColors.onSecondarySoft,
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                    ],
                    if (conflicts.isNotEmpty) ...<Widget>[
                      const SizedBox(height: XzSpacing.sp3),
                      _NoticeBanner(
                        icon: Icons.shield_outlined,
                        background: xzColors.secondarySoft,
                        foreground: xzColors.onSecondarySoft,
                        text: alternatives.isNotEmpty
                            ? '你记录了${conflicts.map((BodyLimitation c) => c.label).join('、')}需要留意，建议降低幅度或直接切换下方护关节替代动作。'
                            : '你记录了${conflicts.map((BodyLimitation c) => c.label).join('、')}需要留意，当前肌群暂未找到完全避开该限制的替代动作，建议先减小幅度或咨询私教。',
                      ),
                    ],
                    if (!hasEquipment) ...<Widget>[
                      const SizedBox(height: XzSpacing.sp2),
                      _NoticeBanner(
                        icon: Icons.fitness_center_rounded,
                        background: colors.surfaceContainer,
                        foreground: colors.onSurfaceVariant,
                        text:
                            '「我的器材」中暂未勾选「${_exercise.equipmentSummary}」，可先查看下方同肌群替代动作。',
                      ),
                    ],
                    const XzSectionHeader(title: '标准要点'),
                    Semantics(
                      identifier: 'exercise-detail-steps',
                      container: true,
                      child: Column(
                        children: List<Widget>.generate(
                          _exercise.steps.length,
                          (int index) {
                            return Padding(
                              padding: const EdgeInsets.only(bottom: 10),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: <Widget>[
                                  Container(
                                    width: 22,
                                    height: 22,
                                    alignment: Alignment.center,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: xzColors.secondarySoft,
                                    ),
                                    child: Text(
                                      '${index + 1}',
                                      style:
                                          xzTabular(theme.textTheme.labelSmall)
                                              .copyWith(
                                                color: xzColors.onSecondarySoft,
                                                fontWeight: FontWeight.w700,
                                              ),
                                    ),
                                  ),
                                  const SizedBox(width: XzSpacing.sp3),
                                  Expanded(
                                    child: Text(
                                      _exercise.steps[index],
                                      style: theme.textTheme.bodyMedium,
                                    ),
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
                      ),
                    ),
                    const XzSectionHeader(title: '常见误区'),
                    Semantics(
                      identifier: 'exercise-detail-mistakes',
                      container: true,
                      child: Column(
                        children: _exercise.commonMistakes.map((
                          String mistake,
                        ) {
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: <Widget>[
                                Padding(
                                  padding: const EdgeInsets.only(top: 3),
                                  child: Icon(
                                    Icons.error_outline_rounded,
                                    size: 16,
                                    color: colors.primary,
                                  ),
                                ),
                                const SizedBox(width: XzSpacing.sp2),
                                Expanded(
                                  child: Text(
                                    mistake,
                                    style: theme.textTheme.bodyMedium?.copyWith(
                                      color: colors.onSurfaceVariant,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          );
                        }).toList(),
                      ),
                    ),
                    const SizedBox(height: XzSpacing.sp2),
                    _NoticeBanner(
                      icon: Icons.eco_outlined,
                      background: xzColors.primarySoft,
                      foreground: xzColors.onPrimarySoft,
                      text: _exercise.tip,
                    ),
                    if (alternatives.isNotEmpty) ...<Widget>[
                      XzSectionHeader(title: '同肌群替代动作', trailing: '点击切换查看'),
                      Semantics(
                        identifier: 'exercise-detail-alternatives',
                        container: true,
                        child: XzGroupedCard(
                          children: alternatives.map((ExerciseEntry alt) {
                            final bool altOwned = alt.isSupportedByEquipment(
                              profile.equipmentIds,
                            );
                            final bool altSafe = alt
                                .conflictingLimitations(profile.limitations)
                                .isEmpty;
                            final String badge = altOwned && altSafe
                                ? '适配你的器材'
                                : altSafe
                                ? alt.equipmentSummary
                                : '留意护关节';
                            return Semantics(
                              identifier: 'exercise-alt-${alt.id}',
                              button: true,
                              container: true,
                              child: InkWell(
                                onTap: () => _selectAlternative(alt),
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: XzSpacing.sp4,
                                    vertical: 10,
                                  ),
                                  child: Row(
                                    children: <Widget>[
                                      Container(
                                        width: 40,
                                        height: 46,
                                        padding: const EdgeInsets.symmetric(
                                          vertical: 3,
                                        ),
                                        decoration: BoxDecoration(
                                          color: colors.surfaceContainer,
                                          borderRadius: BorderRadius.circular(
                                            XzRadius.xs,
                                          ),
                                        ),
                                        child: Center(
                                          child: MuscleMap(
                                            gender: profile.gender,
                                            side: alt.defaultSide,
                                            mode: MuscleMapMode.thumbnail,
                                            hotParts: alt.primaryPartSet,
                                            recoverParts: alt.secondaryPartSet,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: XzSpacing.sp3),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: <Widget>[
                                            Text(
                                              alt.name,
                                              style: theme.textTheme.titleSmall,
                                            ),
                                            Text(
                                              '${alt.equipmentSummary} · ${alt.difficulty.label} · $badge',
                                              style: theme.textTheme.bodySmall,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                          ],
                                        ),
                                      ),
                                      Icon(
                                        Icons.chevron_right_rounded,
                                        size: 20,
                                        color: colors.outline,
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            );
                          }).toList(),
                        ),
                      ),
                    ] else if (profile.limitations.isNotEmpty) ...<Widget>[
                      const XzSectionHeader(title: '同肌群替代动作'),
                      Semantics(
                        identifier: 'exercise-detail-alternatives-empty',
                        container: true,
                        child: _NoticeBanner(
                          icon: Icons.health_and_safety_outlined,
                          background: xzColors.secondarySoft,
                          foreground: xzColors.onSecondarySoft,
                          text: '当前肌群暂未找到完全避开你所选身体限制的替代动作，建议先减小动作幅度、缩短组数，或点下方「问私教」获取温和替代建议。',
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            Container(
              padding: EdgeInsets.fromLTRB(
                XzSpacing.sp5,
                XzSpacing.sp3,
                XzSpacing.sp5,
                XzSpacing.sp4 + MediaQuery.viewPaddingOf(context).bottom,
              ),
              decoration: BoxDecoration(
                color: colors.surfaceContainerLow,
                border: Border(top: BorderSide(color: colors.outlineVariant)),
              ),
              child: Row(
                children: <Widget>[
                  Expanded(
                    child: FilledButton.tonal(
                      onPressed: () => Navigator.of(context).pop(),
                      style: FilledButton.styleFrom(
                        backgroundColor: colors.surfaceContainerHigh,
                        foregroundColor: colors.onSurface,
                        minimumSize: const Size(0, 48),
                      ),
                      child: const Text('收起详情'),
                    ),
                  ),
                  const SizedBox(width: XzSpacing.sp3),
                  Expanded(
                    flex: 2,
                    child: Semantics(
                      identifier: 'exercise-ask-coach-button',
                      button: true,
                      container: true,
                      child: FilledButton.icon(
                        onPressed: () {
                          final ExerciseEntry selected = _exercise;
                          Navigator.of(context).pop();
                          widget.controller.openCoachWithExercise(
                            CoachExerciseContext(
                              exerciseId: selected.id,
                              exerciseName: selected.name,
                              muscleGroupLabel: selected.muscleGroupLabel,
                              equipmentSummary: selected.equipmentSummary,
                              draftPrompt: '${selected.name}怎么做更标准？',
                            ),
                          );
                        },
                        icon: const Icon(Icons.auto_awesome_rounded, size: 18),
                        label: const Text('问私教'),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MetaTag extends StatelessWidget {
  const _MetaTag({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colors = theme.colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: colors.surfaceContainer,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: theme.textTheme.labelSmall?.copyWith(
          color: colors.onSurfaceVariant,
        ),
      ),
    );
  }
}

class _LegendSwatch extends StatelessWidget {
  const _LegendSwatch({
    required this.color,
    required this.label,
    this.hatched = false,
  });

  final Color color;
  final String label;
  final bool hatched;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final XzColors xzColors = context.xzColors;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Container(
          width: 12,
          height: 12,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(3),
            border: hatched
                ? Border.all(color: xzColors.muscleHatch, width: 1.5)
                : null,
          ),
        ),
        const SizedBox(width: 6),
        Text(label, style: theme.textTheme.bodySmall),
      ],
    );
  }
}

class _NoticeBanner extends StatelessWidget {
  const _NoticeBanner({
    required this.icon,
    required this.background,
    required this.foreground,
    required this.text,
  });

  final IconData icon;
  final Color background;
  final Color foreground;
  final String text;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: XzSpacing.sp3,
        vertical: 10,
      ),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(XzRadius.sm),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.only(top: 1),
            child: Icon(icon, size: 17, color: foreground),
          ),
          const SizedBox(width: XzSpacing.sp2),
          Expanded(
            child: Text(
              text,
              style: theme.textTheme.bodySmall?.copyWith(
                color: foreground,
                fontSize: 13,
                height: 20 / 13,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
