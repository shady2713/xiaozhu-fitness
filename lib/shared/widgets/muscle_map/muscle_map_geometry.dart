import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:path_drawing/path_drawing.dart';

import '../../models/fitness_models.dart';
import 'muscle_map_paths.dart';
import 'muscle_map_silhouettes.dart';

enum MuscleMapSide {
  front(id: 'front', shortLabel: '正', label: '正面'),
  back(id: 'back', shortLabel: '背', label: '背面');

  const MuscleMapSide({
    required this.id,
    required this.shortLabel,
    required this.label,
  });

  final String id;
  final String shortLabel;
  final String label;

  static MuscleMapSide fromId(String? id) {
    return id == MuscleMapSide.back.id
        ? MuscleMapSide.back
        : MuscleMapSide.front;
  }
}

const Set<String> kMuscleMapInertParts = <String>{
  'head',
  'hair',
  'neck',
  'hands',
  'knees',
  'ankles',
  'feet',
};

const Map<String, List<String>> kMuscleGroupToAnatomyParts =
    <String, List<String>>{
      'chest': <String>['chest'],
      'back': <String>['upper-back', 'trapezius', 'lower-back'],
      'shoulders': <String>['deltoids'],
      'arms': <String>['biceps', 'triceps', 'forearm'],
      'core': <String>['abs', 'obliques', 'serratus', 'hip-flexors'],
      'glutes': <String>['gluteal'],
      'legs': <String>[
        'quadriceps',
        'hamstring',
        'adductors',
        'calves',
        'tibialis',
      ],
    };

const Map<String, String> kAnatomyPartToGroupId = <String, String>{
  'chest': 'chest',
  'upper-back': 'back',
  'trapezius': 'back',
  'lower-back': 'back',
  'deltoids': 'shoulders',
  'biceps': 'arms',
  'triceps': 'arms',
  'forearm': 'arms',
  'abs': 'core',
  'obliques': 'core',
  'serratus': 'core',
  'hip-flexors': 'core',
  'gluteal': 'glutes',
  'quadriceps': 'legs',
  'hamstring': 'legs',
  'adductors': 'legs',
  'calves': 'legs',
  'tibialis': 'legs',
};

const Map<String, String> kMuscleGroupLabels = <String, String>{
  'chest': '胸',
  'back': '背',
  'shoulders': '肩',
  'arms': '手臂',
  'core': '核心',
  'glutes': '臀',
  'legs': '腿',
};

@immutable
class MuscleMapTransform {
  const MuscleMapTransform({
    required this.viewBox,
    required this.scale,
    required this.offsetX,
    required this.offsetY,
  });

  factory MuscleMapTransform.fit(MuscleMapViewBox viewBox, Size canvasSize) {
    if (canvasSize.width <= 0 ||
        canvasSize.height <= 0 ||
        viewBox.width <= 0 ||
        viewBox.height <= 0) {
      return MuscleMapTransform(
        viewBox: viewBox,
        scale: 1,
        offsetX: 0,
        offsetY: 0,
      );
    }
    final double scale = math.min(
      canvasSize.width / viewBox.width,
      canvasSize.height / viewBox.height,
    );
    final double dx =
        (canvasSize.width - viewBox.width * scale) / 2 - viewBox.x * scale;
    final double dy =
        (canvasSize.height - viewBox.height * scale) / 2 - viewBox.y * scale;
    return MuscleMapTransform(
      viewBox: viewBox,
      scale: scale,
      offsetX: dx,
      offsetY: dy,
    );
  }

  final MuscleMapViewBox viewBox;
  final double scale;
  final double offsetX;
  final double offsetY;

  Offset toViewBox(Offset canvasPoint) {
    if (scale <= 0) {
      return Offset.zero;
    }
    return Offset(
      (canvasPoint.dx - offsetX) / scale,
      (canvasPoint.dy - offsetY) / scale,
    );
  }

  Offset toCanvas(Offset viewBoxPoint) {
    return Offset(
      viewBoxPoint.dx * scale + offsetX,
      viewBoxPoint.dy * scale + offsetY,
    );
  }

  double nonScalingStroke(double dp) {
    return scale > 0 ? dp / scale : dp;
  }
}

abstract final class MuscleMapPathCache {
  static final Map<String, Map<String, List<Path>>> _cache =
      <String, Map<String, List<Path>>>{};
  static final Map<String, Path> _silhouetteCache = <String, Path>{};

  static MuscleMapModelData modelFor(BodyGender gender, MuscleMapSide side) {
    return kMuscleMapModels[gender.id]![side.id]!;
  }

  static Path silhouetteFor(BodyGender gender, MuscleMapSide side) {
    final String key = '${gender.id}_${side.id}';
    return _silhouetteCache.putIfAbsent(key, () {
      final String pathData = kMuscleMapSilhouettes[gender.id]![side.id]!;
      return parseSvgPathData(pathData);
    });
  }

  static Map<String, List<Path>> pathsFor(
    BodyGender gender,
    MuscleMapSide side,
  ) {
    final String key = '${gender.id}_${side.id}';
    return _cache.putIfAbsent(key, () {
      final MuscleMapModelData model = modelFor(gender, side);
      final Map<String, List<Path>> parsed = <String, List<Path>>{};
      model.partPaths.forEach((String part, List<String> dataList) {
        parsed[part] = List<Path>.unmodifiable(dataList.map(parseSvgPathData));
      });
      return Map<String, List<Path>>.unmodifiable(parsed);
    });
  }

  static String? hitTestPart({
    required BodyGender gender,
    required MuscleMapSide side,
    required Size canvasSize,
    required Offset localPosition,
  }) {
    final MuscleMapModelData model = modelFor(gender, side);
    final MuscleMapTransform transform = MuscleMapTransform.fit(
      model.viewBox,
      canvasSize,
    );
    final Offset viewBoxPoint = transform.toViewBox(localPosition);
    final Map<String, List<Path>> parts = pathsFor(gender, side);
    final List<MapEntry<String, List<Path>>> entries = parts.entries.toList();

    for (int i = entries.length - 1; i >= 0; i -= 1) {
      final MapEntry<String, List<Path>> entry = entries[i];
      if (kMuscleMapInertParts.contains(entry.key) ||
          !kAnatomyPartToGroupId.containsKey(entry.key)) {
        continue;
      }
      for (final Path path in entry.value) {
        if (path.contains(viewBoxPoint)) {
          return entry.key;
        }
      }
    }
    return null;
  }

  static String? hitTestGroup({
    required BodyGender gender,
    required MuscleMapSide side,
    required Size canvasSize,
    required Offset localPosition,
  }) {
    final String? part = hitTestPart(
      gender: gender,
      side: side,
      canvasSize: canvasSize,
      localPosition: localPosition,
    );
    return part == null ? null : kAnatomyPartToGroupId[part];
  }

  static Offset? findHitPointInCanvas({
    required BodyGender gender,
    required MuscleMapSide side,
    required Size canvasSize,
    required String part,
  }) {
    final List<Path>? paths = pathsFor(gender, side)[part];
    if (paths == null || paths.isEmpty) {
      return null;
    }
    final MuscleMapModelData model = modelFor(gender, side);
    final MuscleMapTransform transform = MuscleMapTransform.fit(
      model.viewBox,
      canvasSize,
    );
    for (final Path path in paths) {
      final Rect bounds = path.getBounds();
      if (bounds.isEmpty) {
        continue;
      }
      final Offset center = bounds.center;
      if (path.contains(center)) {
        return transform.toCanvas(center);
      }
      for (int row = 1; row <= 5; row += 1) {
        for (int col = 1; col <= 5; col += 1) {
          final Offset candidate = Offset(
            bounds.left + bounds.width * col / 6,
            bounds.top + bounds.height * row / 6,
          );
          if (path.contains(candidate)) {
            return transform.toCanvas(candidate);
          }
        }
      }
    }
    return null;
  }
}
