import 'dart:math' as math;

import 'package:flutter/foundation.dart' show setEquals;
import 'package:material_ui/material_ui.dart';

import '../../../app/app_theme.dart';
import '../../models/fitness_models.dart';
import 'muscle_map_geometry.dart';
import 'muscle_map_paths.dart';

export 'muscle_map_geometry.dart';
export 'muscle_map_paths.dart';

enum MuscleMapMode { regular, interactive, thumbnail, hero }

class MuscleMap extends StatelessWidget {
  const MuscleMap({
    super.key,
    required this.gender,
    required this.side,
    this.mode = MuscleMapMode.regular,
    this.hotParts = const <String>{},
    this.recoverParts = const <String>{},
    this.selectedGroupId,
    this.onGroupTap,
    this.onPartTap,
    this.semanticsId,
    this.semanticsLabel,
  });

  final BodyGender gender;
  final MuscleMapSide side;
  final MuscleMapMode mode;
  final Set<String> hotParts;
  final Set<String> recoverParts;
  final String? selectedGroupId;
  final ValueChanged<String>? onGroupTap;
  final ValueChanged<String>? onPartTap;
  final String? semanticsId;
  final String? semanticsLabel;

  Set<String> get _selectedParts {
    final String? group = selectedGroupId;
    if (group == null || group.isEmpty || group == 'all') {
      return const <String>{};
    }
    return (kMuscleGroupToAnatomyParts[group] ?? const <String>[]).toSet();
  }

  String _buildDefaultSemanticsLabel() {
    final String genderText = gender == BodyGender.male ? '男性' : '女性';
    final String base = '$genderText${side.label}肌群图';
    final String? selected = selectedGroupId;
    if (selected != null && selected.isNotEmpty && selected != 'all') {
      final String label = kMuscleGroupLabels[selected] ?? selected;
      return '$base · 已选：$label';
    }
    return base;
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final XzColors xzColors = context.xzColors;
    final MuscleMapModelData model = MuscleMapPathCache.modelFor(gender, side);
    final Map<String, List<Path>> cachedPaths = MuscleMapPathCache.pathsFor(
      gender,
      side,
    );
    final _MuscleMapPalette palette = _MuscleMapPalette.resolve(
      xzColors: xzColors,
      brightness: theme.brightness,
      mode: mode,
    );
    final Set<String> selectedParts = _selectedParts;
    final bool isInteractive =
        mode == MuscleMapMode.interactive &&
        (onGroupTap != null || onPartTap != null);

    Widget content = AspectRatio(
      aspectRatio: model.viewBox.aspectRatio,
      child: LayoutBuilder(
        builder: (BuildContext context, BoxConstraints constraints) {
          final Size size = constraints.biggest;
          final Widget canvasWidget = RepaintBoundary(
            child: CustomPaint(
              size: size,
              painter: _MuscleMapPainter(
                viewBox: model.viewBox,
                partPaths: cachedPaths,
                hotParts: hotParts,
                recoverParts: recoverParts,
                selectedParts: selectedParts,
                palette: palette,
                isThumbnail: mode == MuscleMapMode.thumbnail,
              ),
            ),
          );

          if (!isInteractive) {
            return canvasWidget;
          }

          return MouseRegion(
            cursor: SystemMouseCursors.click,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTapUp: (TapUpDetails details) {
                final String? part = MuscleMapPathCache.hitTestPart(
                  gender: gender,
                  side: side,
                  canvasSize: size,
                  localPosition: details.localPosition,
                );
                if (part == null) {
                  return;
                }
                onPartTap?.call(part);
                final String? group = kAnatomyPartToGroupId[part];
                if (group != null) {
                  onGroupTap?.call(group);
                }
              },
              child: canvasWidget,
            ),
          );
        },
      ),
    );

    if (mode == MuscleMapMode.thumbnail) {
      return ExcludeSemantics(child: content);
    }

    return Semantics(
      identifier: semanticsId,
      label: semanticsLabel ?? _buildDefaultSemanticsLabel(),
      image: !isInteractive,
      button: isInteractive,
      container: true,
      child: content,
    );
  }
}

@immutable
class _MuscleMapPalette {
  const _MuscleMapPalette({
    required this.idle,
    required this.hot,
    required this.recover,
    required this.hatch,
    required this.select,
    required this.inert,
    required this.hair,
    required this.line,
  });

  factory _MuscleMapPalette.resolve({
    required XzColors xzColors,
    required Brightness brightness,
    required MuscleMapMode mode,
  }) {
    if (mode == MuscleMapMode.hero) {
      if (brightness == Brightness.dark) {
        return _MuscleMapPalette(
          idle: const Color(0x33FFE8DA),
          hot: const Color(0xFFFF9A72),
          recover: xzColors.muscleRecover,
          hatch: xzColors.muscleHatch,
          select: xzColors.muscleSelect,
          inert: const Color(0x1FFFE8DA),
          hair: const Color(0x42FFE8DA),
          line: const Color(0x80140A05),
        );
      }
      return _MuscleMapPalette(
        idle: const Color(0xC2FFFAF4),
        hot: const Color(0xFFC9502C),
        recover: xzColors.muscleRecover,
        hatch: xzColors.muscleHatch,
        select: xzColors.muscleSelect,
        inert: const Color(0x80FFFAF4),
        hair: const Color(0x577A3A1E),
        line: const Color(0x4D964622),
      );
    }
    return _MuscleMapPalette(
      idle: xzColors.muscleIdle,
      hot: xzColors.muscleHot,
      recover: xzColors.muscleRecover,
      hatch: xzColors.muscleHatch,
      select: xzColors.muscleSelect,
      inert: xzColors.muscleInert,
      hair: xzColors.muscleHair,
      line: xzColors.muscleLine,
    );
  }

  final Color idle;
  final Color hot;
  final Color recover;
  final Color hatch;
  final Color select;
  final Color inert;
  final Color hair;
  final Color line;

  @override
  bool operator ==(Object other) {
    return other is _MuscleMapPalette &&
        other.idle == idle &&
        other.hot == hot &&
        other.recover == recover &&
        other.hatch == hatch &&
        other.select == select &&
        other.inert == inert &&
        other.hair == hair &&
        other.line == line;
  }

  @override
  int get hashCode =>
      Object.hash(idle, hot, recover, hatch, select, inert, hair, line);
}

class _MuscleMapPainter extends CustomPainter {
  const _MuscleMapPainter({
    required this.viewBox,
    required this.partPaths,
    required this.hotParts,
    required this.recoverParts,
    required this.selectedParts,
    required this.palette,
    required this.isThumbnail,
  });

  final MuscleMapViewBox viewBox;
  final Map<String, List<Path>> partPaths;
  final Set<String> hotParts;
  final Set<String> recoverParts;
  final Set<String> selectedParts;
  final _MuscleMapPalette palette;
  final bool isThumbnail;

  @override
  void paint(Canvas canvas, Size size) {
    final MuscleMapTransform transform = MuscleMapTransform.fit(viewBox, size);
    canvas.save();
    canvas.translate(transform.offsetX, transform.offsetY);
    canvas.scale(transform.scale, transform.scale);

    final Paint fillPaint = Paint()..style = PaintingStyle.fill;
    final Paint linePaint = Paint()
      ..style = PaintingStyle.stroke
      ..color = palette.line
      ..strokeWidth = transform.nonScalingStroke(isThumbnail ? 0.25 : 0.7)
      ..strokeJoin = StrokeJoin.round;

    final List<Path> recoveringPaths = <Path>[];
    final List<Path> ringPaths = <Path>[];

    partPaths.forEach((String part, List<Path> paths) {
      final bool inert = kMuscleMapInertParts.contains(part);
      final bool isRecover = !inert && recoverParts.contains(part);
      final bool isHot = !inert && !isRecover && hotParts.contains(part);
      final bool isSelected = !inert && selectedParts.contains(part);

      if (part == 'hair') {
        fillPaint.color = palette.hair;
      } else if (inert) {
        fillPaint.color = palette.inert;
      } else if (isRecover) {
        fillPaint.color = palette.recover;
      } else if (isHot) {
        fillPaint.color = palette.hot;
      } else {
        fillPaint.color = palette.idle;
      }

      for (final Path path in paths) {
        canvas.drawPath(path, fillPaint);
        canvas.drawPath(path, linePaint);
        if (isRecover) {
          recoveringPaths.add(path);
        }
        if (isSelected) {
          ringPaths.add(path);
        }
      }
    });

    if (recoveringPaths.isNotEmpty) {
      _paintDiagonalHatch(canvas, recoveringPaths);
    }

    if (ringPaths.isNotEmpty) {
      final Paint ringPaint = Paint()
        ..style = PaintingStyle.stroke
        ..color = palette.select
        ..strokeWidth = transform.nonScalingStroke(1.8)
        ..strokeJoin = StrokeJoin.round;
      for (final Path path in ringPaths) {
        canvas.drawPath(path, ringPaint);
      }
    }

    canvas.restore();
  }

  void _paintDiagonalHatch(Canvas canvas, List<Path> paths) {
    final Paint hatchPaint = Paint()
      ..style = PaintingStyle.stroke
      ..color = palette.hatch
      ..strokeWidth = 7.0;
    const double step = 22.0;
    const double diagonalFactor = math.sqrt2;

    for (final Path path in paths) {
      final Rect bounds = path.getBounds();
      if (bounds.isEmpty) {
        continue;
      }
      canvas.save();
      canvas.clipPath(path);
      final double span = bounds.width + bounds.height;
      final double startOffset = -bounds.height;
      final double endOffset = span;
      final double spacing = step * diagonalFactor;
      for (double x = startOffset; x <= endOffset; x += spacing) {
        canvas.drawLine(
          Offset(bounds.left + x, bounds.top),
          Offset(bounds.left + x - bounds.height, bounds.bottom),
          hatchPaint,
        );
      }
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant _MuscleMapPainter oldDelegate) {
    return oldDelegate.viewBox != viewBox ||
        oldDelegate.partPaths != partPaths ||
        oldDelegate.palette != palette ||
        oldDelegate.isThumbnail != isThumbnail ||
        !setEquals(oldDelegate.hotParts, hotParts) ||
        !setEquals(oldDelegate.recoverParts, recoverParts) ||
        !setEquals(oldDelegate.selectedParts, selectedParts);
  }
}
