import 'package:material_ui/material_ui.dart';

import '../../app/app_theme.dart';
import '../../fixtures/fitness_fixtures.dart';
import '../../shared/models/fitness_models.dart';
import '../../shared/widgets/xz_option_widgets.dart';
import '../exercises/exercise_catalog.dart';
import '../exercises/exercise_models.dart';

Future<List<String>?> showExercisePickerSheet(
  BuildContext context, {
  required UserProfile profile,
  required List<String> initialSelectedIds,
}) {
  return showModalBottomSheet<List<String>>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (BuildContext sheetContext) {
      return _ExercisePickerSheetBody(
        profile: profile,
        initialSelectedIds: initialSelectedIds,
      );
    },
  );
}

class _ExercisePickerSheetBody extends StatefulWidget {
  const _ExercisePickerSheetBody({
    required this.profile,
    required this.initialSelectedIds,
  });

  final UserProfile profile;
  final List<String> initialSelectedIds;

  @override
  State<_ExercisePickerSheetBody> createState() =>
      _ExercisePickerSheetBodyState();
}

class _ExercisePickerSheetBodyState extends State<_ExercisePickerSheetBody> {
  late final TextEditingController _searchController;
  late final List<String> _selectedIds;
  String _selectedGroupId = 'all';
  bool _ownedOnly = false;
  String _query = '';

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController();
    _selectedIds = List<String>.from(widget.initialSelectedIds);
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _toggleExercise(String exerciseId) {
    setState(() {
      if (_selectedIds.contains(exerciseId)) {
        _selectedIds.remove(exerciseId);
      } else {
        _selectedIds.add(exerciseId);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colors = theme.colorScheme;
    final XzColors xzColors = context.xzColors;
    final UserProfile profile = widget.profile;

    final List<ExerciseEntry> filtered = ExerciseCatalog.filter(
      muscleGroupId: _selectedGroupId,
      ownedEquipmentOnly: _ownedOnly,
      ownedEquipmentIds: profile.equipmentIds,
      query: _query,
    );

    final double sheetHeight = MediaQuery.sizeOf(context).height * 0.88;

    return Semantics(
      identifier: 'plan-exercise-picker',
      container: true,
      explicitChildNodes: true,
      child: SizedBox(
        height: sheetHeight,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Padding(
              padding: const EdgeInsets.fromLTRB(
                XzSpacing.sp5,
                XzSpacing.sp2,
                XzSpacing.sp3,
                XzSpacing.sp2,
              ),
              child: Row(
                children: <Widget>[
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          '从 ${ExerciseCatalog.all.length} 动作库选动作',
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        Text(
                          '已选 ${_selectedIds.length} 个 · 当前筛选 ${filtered.length} 个',
                          style: theme.textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                  Semantics(
                    identifier: 'plan-picker-close',
                    button: true,
                    label: '关闭动作选择器',
                    container: true,
                    child: IconButton(
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.close_rounded),
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: XzSpacing.sp5),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  Semantics(
                    identifier: 'plan-picker-search-input',
                    container: true,
                    child: TextField(
                      controller: _searchController,
                      onChanged: (String value) {
                        setState(() => _query = value);
                      },
                      textInputAction: TextInputAction.search,
                      decoration: InputDecoration(
                        hintText: '搜动作名称、部位或器材',
                        filled: true,
                        fillColor: xzColors.card,
                        prefixIcon: Icon(
                          Icons.search_rounded,
                          color: colors.onSurfaceVariant,
                        ),
                        suffixIcon: _query.isNotEmpty
                            ? Semantics(
                                identifier: 'plan-picker-search-clear',
                                button: true,
                                label: '清空动作搜索',
                                container: true,
                                child: IconButton(
                                  onPressed: () {
                                    _searchController.clear();
                                    setState(() => _query = '');
                                  },
                                  icon: const Icon(Icons.close_rounded),
                                ),
                              )
                            : null,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 10,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(999),
                          borderSide: BorderSide(color: colors.outlineVariant),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(999),
                          borderSide: BorderSide(color: colors.outlineVariant),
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
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: Text(
                          '仅看已有器材（${formatEquipmentSummary(profile.equipmentIds)}）',
                          style: theme.textTheme.bodySmall,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      Semantics(
                        identifier: 'plan-picker-owned-switch',
                        toggled: _ownedOnly,
                        container: true,
                        child: Switch(
                          value: _ownedOnly,
                          onChanged: (bool value) {
                            setState(() => _ownedOnly = value);
                          },
                        ),
                      ),
                    ],
                  ),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.only(bottom: XzSpacing.sp2),
                    child: Row(
                      children: <Widget>[
                        XzFilterPill(
                          semanticsId: 'plan-picker-filter-all',
                          label: '全部',
                          selected: _selectedGroupId == 'all',
                          onTap: () => setState(() => _selectedGroupId = 'all'),
                        ),
                        ...kMuscleGroups.map((MuscleGroup group) {
                          return Padding(
                            padding: const EdgeInsets.only(left: XzSpacing.sp2),
                            child: XzFilterPill(
                              semanticsId: 'plan-picker-filter-${group.id}',
                              label: group.label,
                              selected: _selectedGroupId == group.id,
                              onTap: () =>
                                  setState(() => _selectedGroupId = group.id),
                            ),
                          );
                        }),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            Expanded(
              child: filtered.isEmpty
                  ? Center(
                      child: Padding(
                        padding: const EdgeInsets.all(XzSpacing.sp6),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: <Widget>[
                            Text(
                              '没有找到符合筛选条件的动作',
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: colors.onSurfaceVariant,
                              ),
                            ),
                            const SizedBox(height: XzSpacing.sp2),
                            TextButton(
                              onPressed: () {
                                _searchController.clear();
                                setState(() {
                                  _query = '';
                                  _selectedGroupId = 'all';
                                  _ownedOnly = false;
                                });
                              },
                              child: const Text('重置筛选'),
                            ),
                          ],
                        ),
                      ),
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.fromLTRB(
                        XzSpacing.sp5,
                        XzSpacing.sp3,
                        XzSpacing.sp5,
                        XzSpacing.sp5,
                      ),
                      itemCount: filtered.length,
                      separatorBuilder: (BuildContext _, int _) =>
                          const SizedBox(height: XzSpacing.sp2),
                      itemBuilder: (BuildContext itemContext, int index) {
                        final ExerciseEntry entry = filtered[index];
                        final bool selected = _selectedIds.contains(entry.id);
                        final List<BodyLimitation> conflicts = entry
                            .conflictingLimitations(profile.limitations);
                        final bool supported = entry.isSupportedByEquipment(
                          profile.equipmentIds,
                        );
                        return _PickerExerciseTile(
                          entry: entry,
                          selected: selected,
                          supported: supported,
                          conflicts: conflicts,
                          onTap: () => _toggleExercise(entry.id),
                        );
                      },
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
                border: Border(top: BorderSide(color: colors.outlineVariant)),
              ),
              child: Semantics(
                identifier: 'plan-picker-confirm-button',
                button: true,
                container: true,
                child: FilledButton(
                  onPressed: () =>
                      Navigator.of(context)
                          .pop(List<String>.from(_selectedIds)),
                  child: Text('确认已选（${_selectedIds.length} 个动作）'),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PickerExerciseTile extends StatelessWidget {
  const _PickerExerciseTile({
    required this.entry,
    required this.selected,
    required this.supported,
    required this.conflicts,
    required this.onTap,
  });

  final ExerciseEntry entry;
  final bool selected;
  final bool supported;
  final List<BodyLimitation> conflicts;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colors = theme.colorScheme;
    final XzColors xzColors = context.xzColors;

    return Semantics(
      identifier: 'plan-picker-item-${entry.id}',
      button: true,
      selected: selected,
      container: true,
      child: Material(
        color: selected ? xzColors.primarySoft : xzColors.card,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(XzRadius.md),
          side: BorderSide(
            color: selected ? colors.primary : colors.outlineVariant,
            width: selected ? 1.8 : 1,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: XzSpacing.sp3,
              vertical: 10,
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: Container(
                    width: 22,
                    height: 22,
                    decoration: BoxDecoration(
                      color: selected ? colors.primary : Colors.transparent,
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(
                        color: selected ? colors.primary : colors.outline,
                        width: 1.8,
                      ),
                    ),
                    child: selected
                        ? Icon(
                            Icons.check_rounded,
                            size: 15,
                            color: colors.onPrimary,
                          )
                        : null,
                  ),
                ),
                const SizedBox(width: XzSpacing.sp3),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        entry.name,
                        style: theme.textTheme.titleSmall?.copyWith(
                          color: selected
                              ? xzColors.onPrimarySoft
                              : colors.onSurface,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${entry.muscleGroupLabel} · ${entry.equipmentSummary} · ${entry.repsSummary}',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: selected
                              ? xzColors.onPrimarySoft.withValues(alpha: 0.85)
                              : colors.onSurfaceVariant,
                        ),
                      ),
                      if (conflicts.isNotEmpty || !supported) ...<Widget>[
                        const SizedBox(height: 6),
                        Wrap(
                          spacing: 6,
                          runSpacing: 4,
                          children: <Widget>[
                            if (conflicts.isNotEmpty)
                              _TagChip(
                                label:
                                    '伤病提醒：${conflicts.map((BodyLimitation e) => e.label).join('、')}',
                                background: xzColors.secondarySoft,
                                foreground: xzColors.onSecondarySoft,
                              ),
                            if (!supported)
                              _TagChip(
                                label: '需补充器材',
                                background: colors.surfaceContainerHigh,
                                foreground: colors.onSurfaceVariant,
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
        ),
      ),
    );
  }
}

class _TagChip extends StatelessWidget {
  const _TagChip({
    required this.label,
    required this.background,
    required this.foreground,
  });

  final String label;
  final Color background;
  final Color foreground;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: theme.textTheme.labelSmall?.copyWith(
          color: foreground,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
