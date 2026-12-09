import 'package:flutter/foundation.dart';

import '../../fixtures/fitness_fixtures.dart';
import '../../shared/models/fitness_models.dart';
import '../../shared/widgets/muscle_map/muscle_map_geometry.dart';
import 'exercise_catalog.dart';
import 'exercise_models.dart';

class ExercisesController extends ChangeNotifier {
  String _selectedGroupId = 'all';
  MuscleMapSide _mapSide = MuscleMapSide.front;
  bool _ownedEquipmentOnly = true;
  String _searchQuery = '';

  String get selectedGroupId => _selectedGroupId;
  MuscleMapSide get mapSide => _mapSide;
  bool get ownedEquipmentOnly => _ownedEquipmentOnly;
  String get searchQuery => _searchQuery;

  String get selectedGroupLabel {
    if (_selectedGroupId == 'all') {
      return '全身';
    }
    return kMuscleGroupLabels[_selectedGroupId] ?? _selectedGroupId;
  }

  Set<String> get activeHotParts {
    if (_selectedGroupId == 'all') {
      return const <String>{};
    }
    return (kMuscleGroupToAnatomyParts[_selectedGroupId] ?? const <String>[])
        .toSet();
  }

  void selectGroup(String groupId, {bool syncSide = true}) {
    final String nextGroup = (groupId == 'all' || _selectedGroupId == groupId)
        ? 'all'
        : groupId;
    bool changed = nextGroup != _selectedGroupId;
    _selectedGroupId = nextGroup;

    if (syncSide && nextGroup != 'all') {
      final MuscleMapSide defaultSide = _defaultSideForGroup(nextGroup);
      if (_mapSide != defaultSide) {
        _mapSide = defaultSide;
        changed = true;
      }
    }

    if (changed) {
      notifyListeners();
    }
  }

  void setMapSide(MuscleMapSide side) {
    if (_mapSide == side) {
      return;
    }
    _mapSide = side;
    notifyListeners();
  }

  void toggleOwnedEquipmentOnly([bool? enabled]) {
    final bool next = enabled ?? !_ownedEquipmentOnly;
    if (_ownedEquipmentOnly == next) {
      return;
    }
    _ownedEquipmentOnly = next;
    notifyListeners();
  }

  void setSearchQuery(String value) {
    if (_searchQuery == value) {
      return;
    }
    _searchQuery = value;
    notifyListeners();
  }

  void clearFilters() {
    if (_selectedGroupId == 'all' &&
        !_ownedEquipmentOnly &&
        _searchQuery.isEmpty) {
      return;
    }
    _selectedGroupId = 'all';
    _ownedEquipmentOnly = false;
    _searchQuery = '';
    notifyListeners();
  }

  List<ExerciseEntry> filteredExercises(List<String> ownedEquipmentIds) {
    return ExerciseCatalog.filter(
      muscleGroupId: _selectedGroupId,
      ownedEquipmentOnly: _ownedEquipmentOnly,
      ownedEquipmentIds: ownedEquipmentIds,
      query: _searchQuery,
    );
  }

  Map<String, List<ExerciseEntry>> groupedExercises(
    List<String> ownedEquipmentIds,
  ) {
    return ExerciseCatalog.groupByMuscle(filteredExercises(ownedEquipmentIds));
  }

  static MuscleMapSide _defaultSideForGroup(String groupId) {
    for (final MuscleGroup group in kMuscleGroups) {
      if (group.id == groupId) {
        return MuscleMapSide.fromId(group.defaultSide);
      }
    }
    return MuscleMapSide.front;
  }
}
