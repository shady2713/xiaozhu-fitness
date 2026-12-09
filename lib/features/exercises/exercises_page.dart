import 'package:material_ui/material_ui.dart';

import '../../app/app_theme.dart';
import '../../app/shell_controller.dart';
import '../../fixtures/fitness_fixtures.dart';
import '../../shared/models/fitness_models.dart';
import '../../shared/widgets/muscle_map/muscle_map.dart';
import '../../shared/widgets/xz_option_widgets.dart';
import 'exercise_catalog.dart';
import 'exercise_detail_sheet.dart';
import 'exercise_models.dart';
import 'exercises_controller.dart';

class ExercisesPage extends StatefulWidget {
  const ExercisesPage({super.key, required this.controller});

  final ShellController controller;

  @override
  State<ExercisesPage> createState() => _ExercisesPageState();
}

class _ExercisesPageState extends State<ExercisesPage> {
  late final ExercisesController _exercisesController;
  late final TextEditingController _searchController;

  @override
  void initState() {
    super.initState();
    _exercisesController = ExercisesController();
    _searchController = TextEditingController();
  }

  @override
  void dispose() {
    _searchController.dispose();
    _exercisesController.dispose();
    super.dispose();
  }

  void _clearAllFilters() {
    _searchController.clear();
    _exercisesController.clearFilters();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge(<Listenable>[
        widget.controller,
        _exercisesController,
      ]),
      builder: (BuildContext context, Widget? child) {
        final ThemeData theme = Theme.of(context);
        final ColorScheme colors = theme.colorScheme;
        final XzColors xzColors = context.xzColors;
        final UserProfile profile = widget.controller.profile;
        final int totalCount = ExerciseCatalog.all.length;
        final int ownedSupportedCount = ExerciseCatalog.supportedCount(
          profile.equipmentIds,
        );
        final List<ExerciseEntry> filtered = _exercisesController
            .filteredExercises(profile.equipmentIds);
        final Map<String, List<ExerciseEntry>> grouped =
            ExerciseCatalog.groupByMuscle(filtered);
        final List<_ExerciseListRow> flatRows = _buildFlatRows(grouped);

        return CustomScrollView(
          slivers: <Widget>[
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(
                XzSpacing.sp5,
                XzSpacing.sp2,
                XzSpacing.sp5,
                0,
              ),
              sliver: SliverToBoxAdapter(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    Text(
                      '共 $totalCount 个精选动作 · 当前器材可做 $ownedSupportedCount 个',
                      style: theme.textTheme.bodySmall?.copyWith(fontSize: 13),
                    ),
                    Semantics(
                      identifier: 'page-title-exercises',
                      header: true,
                      container: true,
                      child: Text('动作库', style: theme.textTheme.headlineLarge),
                    ),
                    const SizedBox(height: XzSpacing.sp3),
                    Semantics(
                      identifier: 'exercises-search-input',
                      container: true,
                      child: TextField(
                        controller: _searchController,
                        onChanged: _exercisesController.setSearchQuery,
                        textInputAction: TextInputAction.search,
                        decoration: InputDecoration(
                          hintText: '搜动作、器材或部位',
                          filled: true,
                          fillColor: xzColors.card,
                          prefixIcon: Icon(
                            Icons.search_rounded,
                            color: colors.onSurfaceVariant,
                          ),
                          suffixIcon:
                              _exercisesController.searchQuery.isNotEmpty
                              ? Semantics(
                                  identifier: 'exercises-search-clear',
                                  button: true,
                                  label: '清空搜索',
                                  container: true,
                                  child: IconButton(
                                    onPressed: () {
                                      _searchController.clear();
                                      _exercisesController.setSearchQuery('');
                                    },
                                    icon: const Icon(Icons.close_rounded),
                                  ),
                                )
                              : null,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 12,
                          ),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(999),
                            borderSide: BorderSide(
                              color: colors.outlineVariant,
                            ),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(999),
                            borderSide: BorderSide(
                              color: colors.outlineVariant,
                            ),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(999),
                            borderSide: BorderSide(
                              color: colors.primary,
                              width: 2,
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: XzSpacing.sp2),
                    ConstrainedBox(
                      constraints: const BoxConstraints(minHeight: 52),
                      child: Row(
                        children: <Widget>[
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: <Widget>[
                                Text(
                                  '仅看已有器材',
                                  style: theme.textTheme.titleSmall?.copyWith(
                                    fontSize: 14,
                                  ),
                                ),
                                Text(
                                  formatEquipmentSummary(profile.equipmentIds),
                                  style: theme.textTheme.bodySmall,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ],
                            ),
                          ),
                          Semantics(
                            identifier: 'exercises-owned-only-switch',
                            toggled: _exercisesController.ownedEquipmentOnly,
                            container: true,
                            child: Switch(
                              value: _exercisesController.ownedEquipmentOnly,
                              onChanged:
                                  _exercisesController.toggleOwnedEquipmentOnly,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: XzSpacing.sp1),
                    _AnatomyMapStage(
                      gender: profile.gender,
                      side: _exercisesController.mapSide,
                      selectedGroupId: _exercisesController.selectedGroupId,
                      selectedGroupLabel:
                          _exercisesController.selectedGroupLabel,
                      hotParts: _exercisesController.activeHotParts,
                      filteredCount: filtered.length,
                      onGenderChanged: widget.controller.updateGender,
                      onSideChanged: _exercisesController.setMapSide,
                      onGroupTap: (String groupId) => _exercisesController
                          .selectGroup(groupId, syncSide: false),
                    ),
                    const SizedBox(height: XzSpacing.sp2),
                    Wrap(
                      spacing: XzSpacing.sp2,
                      runSpacing: XzSpacing.sp2,
                      children: <Widget>[
                        XzFilterPill(
                          semanticsId: 'exercises-filter-all',
                          label: '全部',
                          selected:
                              _exercisesController.selectedGroupId == 'all',
                          onTap: () => _exercisesController.selectGroup('all'),
                        ),
                        ...kMuscleGroups.map((MuscleGroup group) {
                          return XzFilterPill(
                            semanticsId: 'exercises-filter-${group.id}',
                            label: group.label,
                            selected:
                                _exercisesController.selectedGroupId ==
                                group.id,
                            onTap: () =>
                                _exercisesController.selectGroup(group.id),
                          );
                        }),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            if (flatRows.isEmpty)
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(
                  XzSpacing.sp5,
                  XzSpacing.sp6,
                  XzSpacing.sp5,
                  120,
                ),
                sliver: SliverToBoxAdapter(
                  child: Semantics(
                    identifier: 'exercises-empty-state',
                    container: true,
                    child: Column(
                      children: <Widget>[
                        Text(
                          '没有符合条件的动作',
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: colors.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(height: XzSpacing.sp3),
                        Semantics(
                          identifier: 'exercises-clear-filters-button',
                          button: true,
                          container: true,
                          child: FilledButton.tonal(
                            onPressed: _clearAllFilters,
                            style: FilledButton.styleFrom(
                              backgroundColor: xzColors.primarySoft,
                              foregroundColor: xzColors.onPrimarySoft,
                            ),
                            child: const Text('清除筛选'),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              )
            else
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(
                  XzSpacing.sp5,
                  XzSpacing.sp2,
                  XzSpacing.sp5,
                  120,
                ),
                sliver: SliverList.builder(
                  itemCount: flatRows.length,
                  itemBuilder: (BuildContext context, int index) {
                    final _ExerciseListRow row = flatRows[index];
                    if (row.headerGroupLabel != null) {
                      return Padding(
                        padding: const EdgeInsets.fromLTRB(
                          4,
                          XzSpacing.sp4,
                          4,
                          XzSpacing.sp2,
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: <Widget>[
                            Text(
                              row.headerGroupLabel!,
                              style: theme.textTheme.labelMedium?.copyWith(
                                color: colors.onSurfaceVariant,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            Text(
                              '${row.headerCount}',
                              style: xzTabular(theme.textTheme.labelMedium)
                                  .copyWith(
                                    color: colors.onSurfaceVariant,
                                    fontWeight: FontWeight.w700,
                                  ),
                            ),
                          ],
                        ),
                      );
                    }
                    final ExerciseEntry exercise = row.exercise!;
                    return _ExerciseCardRow(
                      exercise: exercise,
                      profile: profile,
                      isFirstInGroup: row.isFirstInGroup,
                      isLastInGroup: row.isLastInGroup,
                      onTap: () => showExerciseDetailSheet(
                        context,
                        exercise: exercise,
                        controller: widget.controller,
                      ),
                    );
                  },
                ),
              ),
          ],
        );
      },
    );
  }

  List<_ExerciseListRow> _buildFlatRows(
    Map<String, List<ExerciseEntry>> grouped,
  ) {
    final List<_ExerciseListRow> rows = <_ExerciseListRow>[];
    for (final MuscleGroup group in kMuscleGroups) {
      final List<ExerciseEntry>? items = grouped[group.id];
      if (items == null || items.isEmpty) {
        continue;
      }
      rows.add(
        _ExerciseListRow.header(groupLabel: group.label, count: items.length),
      );
      for (int i = 0; i < items.length; i += 1) {
        rows.add(
          _ExerciseListRow.item(
            exercise: items[i],
            isFirstInGroup: i == 0,
            isLastInGroup: i == items.length - 1,
          ),
        );
      }
    }
    return rows;
  }
}

class _AnatomyMapStage extends StatelessWidget {
  const _AnatomyMapStage({
    required this.gender,
    required this.side,
    required this.selectedGroupId,
    required this.selectedGroupLabel,
    required this.hotParts,
    required this.filteredCount,
    required this.onGenderChanged,
    required this.onSideChanged,
    required this.onGroupTap,
  });

  static const double stageHeight = 322;

  final BodyGender gender;
  final MuscleMapSide side;
  final String selectedGroupId;
  final String selectedGroupLabel;
  final Set<String> hotParts;
  final int filteredCount;
  final ValueChanged<BodyGender> onGenderChanged;
  final ValueChanged<MuscleMapSide> onSideChanged;
  final ValueChanged<String> onGroupTap;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colors = theme.colorScheme;
    final XzColors xzColors = context.xzColors;
    final XzShadows xzShadows = context.xzShadows;
    final bool isDark = theme.brightness == Brightness.dark;
    final bool hasSelection = selectedGroupId != 'all';

    return Semantics(
      identifier: 'exercises-anatomy-stage',
      container: true,
      explicitChildNodes: true,
      child: Container(
        height: stageHeight,
        decoration: BoxDecoration(
          color: xzColors.card,
          borderRadius: BorderRadius.circular(XzRadius.xl),
          border: Border.all(
            color: colors.outlineVariant.withValues(alpha: isDark ? 0.65 : 0.9),
          ),
          boxShadow: xzShadows.level1,
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(XzRadius.xl),
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: RadialGradient(
                center: const Alignment(0, -0.04),
                radius: 0.78,
                colors: <Color>[
                  xzColors.secondarySoft.withValues(
                    alpha: isDark ? 0.34 : 0.62,
                  ),
                  xzColors.card.withValues(alpha: 0),
                ],
              ),
            ),
            child: Stack(
              children: <Widget>[
                Positioned.fill(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
                    child: Center(
                      child: MuscleMap(
                        gender: gender,
                        side: side,
                        mode: MuscleMapMode.interactive,
                        hotParts: hotParts,
                        selectedGroupId: selectedGroupId,
                        onGroupTap: onGroupTap,
                        semanticsId: 'exercises-muscle-map',
                      ),
                    ),
                  ),
                ),
                Positioned(
                  left: 12,
                  top: 10,
                  child: _CompactSegToggle<BodyGender>(
                    options: const <_CompactSegOption<BodyGender>>[
                      _CompactSegOption<BodyGender>(
                        value: BodyGender.female,
                        label: '女',
                        semanticsId: 'exercises-gender-female',
                      ),
                      _CompactSegOption<BodyGender>(
                        value: BodyGender.male,
                        label: '男',
                        semanticsId: 'exercises-gender-male',
                      ),
                    ],
                    selected: gender,
                    onChanged: onGenderChanged,
                  ),
                ),
                Positioned(
                  right: 12,
                  top: 10,
                  child: _CompactSegToggle<MuscleMapSide>(
                    options: const <_CompactSegOption<MuscleMapSide>>[
                      _CompactSegOption<MuscleMapSide>(
                        value: MuscleMapSide.front,
                        label: '正',
                        semanticsId: 'exercises-side-front',
                      ),
                      _CompactSegOption<MuscleMapSide>(
                        value: MuscleMapSide.back,
                        label: '背',
                        semanticsId: 'exercises-side-back',
                      ),
                    ],
                    selected: side,
                    onChanged: onSideChanged,
                  ),
                ),
                Positioned(
                  left: 12,
                  bottom: 10,
                  child: Semantics(
                    identifier: 'exercises-map-selection-label',
                    container: true,
                    child: Container(
                      constraints: const BoxConstraints(maxWidth: 118),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: colors.surfaceContainerLow.withValues(
                          alpha: isDark ? 0.88 : 0.92,
                        ),
                        borderRadius: BorderRadius.circular(XzRadius.md),
                        border: Border.all(
                          color: hasSelection
                              ? xzColors.muscleHot.withValues(alpha: 0.45)
                              : colors.outlineVariant.withValues(alpha: 0.7),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: <Widget>[
                              if (hasSelection) ...<Widget>[
                                Container(
                                  width: 7,
                                  height: 7,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: xzColors.muscleHot,
                                  ),
                                ),
                                const SizedBox(width: 5),
                              ],
                              Flexible(
                                child: Text(
                                  selectedGroupLabel,
                                  style: theme.textTheme.titleMedium,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 1),
                          Text(
                            '$filteredCount 个动作',
                            style: xzTabular(theme.textTheme.bodySmall)
                                .copyWith(
                                  color: colors.onSurface,
                                  fontWeight: FontWeight.w600,
                                ),
                          ),
                          Text(
                            hasSelection ? '再点一次取消' : '点肌群筛选',
                            style: theme.textTheme.labelSmall,
                          ),
                        ],
                      ),
                    ),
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

class _CompactSegOption<T> {
  const _CompactSegOption({
    required this.value,
    required this.label,
    required this.semanticsId,
  });

  final T value;
  final String label;
  final String semanticsId;
}

class _CompactSegToggle<T> extends StatelessWidget {
  const _CompactSegToggle({
    required this.options,
    required this.selected,
    required this.onChanged,
  });

  final List<_CompactSegOption<T>> options;
  final T selected;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colors = theme.colorScheme;
    final XzColors xzColors = context.xzColors;
    final XzShadows xzShadows = context.xzShadows;
    final bool isDark = theme.brightness == Brightness.dark;

    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: colors.surfaceContainerHigh.withValues(
          alpha: isDark ? 0.92 : 0.96,
        ),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(
          color: colors.outlineVariant.withValues(alpha: isDark ? 0.55 : 0.75),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: options.map((_CompactSegOption<T> option) {
          final bool active = selected == option.value;
          return Semantics(
            identifier: option.semanticsId,
            button: true,
            selected: active,
            container: true,
            child: GestureDetector(
              onTap: () => onChanged(option.value),
              child: AnimatedContainer(
                duration: XzMotion.resolve(context, XzMotion.medium),
                curve: XzMotion.curve,
                constraints: const BoxConstraints(minWidth: 38, minHeight: 34),
                alignment: Alignment.center,
                padding: const EdgeInsets.symmetric(horizontal: 10),
                decoration: BoxDecoration(
                  color: active ? xzColors.card : Colors.transparent,
                  borderRadius: BorderRadius.circular(999),
                  boxShadow: active ? xzShadows.level1 : null,
                ),
                child: Text(
                  option.label,
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: active ? colors.primary : colors.onSurfaceVariant,
                    fontWeight: active ? FontWeight.w700 : FontWeight.w600,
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

class _ExerciseListRow {
  const _ExerciseListRow.header({
    required String groupLabel,
    required int count,
  }) : headerGroupLabel = groupLabel,
       headerCount = count,
       exercise = null,
       isFirstInGroup = false,
       isLastInGroup = false;

  const _ExerciseListRow.item({
    required this.exercise,
    required this.isFirstInGroup,
    required this.isLastInGroup,
  }) : headerGroupLabel = null,
       headerCount = 0;

  final String? headerGroupLabel;
  final int headerCount;
  final ExerciseEntry? exercise;
  final bool isFirstInGroup;
  final bool isLastInGroup;
}

class _ExerciseCardRow extends StatelessWidget {
  const _ExerciseCardRow({
    required this.exercise,
    required this.profile,
    required this.isFirstInGroup,
    required this.isLastInGroup,
    required this.onTap,
  });

  final ExerciseEntry exercise;
  final UserProfile profile;
  final bool isFirstInGroup;
  final bool isLastInGroup;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colors = theme.colorScheme;
    final XzColors xzColors = context.xzColors;
    final List<BodyLimitation> conflicts = exercise.conflictingLimitations(
      profile.limitations,
    );
    final String conflictText = conflicts.isEmpty
        ? ''
        : ' · 留意${conflicts.map((BodyLimitation e) => e.label).join('、')}';

    final BorderRadius radius = BorderRadius.vertical(
      top: isFirstInGroup ? const Radius.circular(XzRadius.lg) : Radius.zero,
      bottom: isLastInGroup ? const Radius.circular(XzRadius.lg) : Radius.zero,
    );

    return DecoratedBox(
      decoration: BoxDecoration(
        color: xzColors.card,
        borderRadius: radius,
        boxShadow: isLastInGroup ? context.xzShadows.level1 : null,
      ),
      child: ClipRRect(
        borderRadius: radius,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            if (!isFirstInGroup)
              const Divider(indent: XzSpacing.sp4, endIndent: XzSpacing.sp4),
            Semantics(
              identifier: 'exercise-item-${exercise.id}',
              button: true,
              container: true,
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: onTap,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: XzSpacing.sp4,
                      vertical: 10,
                    ),
                    child: Row(
                      children: <Widget>[
                        Container(
                          width: 48,
                          height: 56,
                          padding: const EdgeInsets.symmetric(vertical: 4),
                          decoration: BoxDecoration(
                            color: colors.surfaceContainer,
                            borderRadius: BorderRadius.circular(XzRadius.sm),
                          ),
                          child: Center(
                            child: MuscleMap(
                              gender: profile.gender,
                              side: exercise.defaultSide,
                              mode: MuscleMapMode.thumbnail,
                              hotParts: exercise.primaryPartSet,
                              recoverParts: exercise.secondaryPartSet,
                            ),
                          ),
                        ),
                        const SizedBox(width: XzSpacing.sp3),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Text(
                                exercise.name,
                                style: theme.textTheme.titleSmall,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '${exercise.equipmentSummary} · ${exercise.difficulty.label} · ${exercise.exerciseType.label}$conflictText',
                                style: theme.textTheme.bodySmall,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: XzSpacing.sp2),
                        Icon(
                          Icons.chevron_right_rounded,
                          size: 20,
                          color: colors.outline,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
