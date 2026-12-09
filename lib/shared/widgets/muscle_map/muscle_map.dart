import 'dart:math' as math;

import 'package:flutter/foundation.dart' show setEquals;
import 'package:material_ui/material_ui.dart';

import '../../../app/app_theme.dart';
import '../../models/fitness_models.dart';
import 'muscle_map_geometry.dart';
import 'muscle_map_paths.dart';

export 'muscle_map_geometry.dart';
export 'muscle_map_paths.dart';
export 'muscle_map_silhouettes.dart';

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

  static const String silhouetteSemanticsMarker = 'MIT连续轮廓';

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

  String _resolveSemanticsLabel() {
    final String base = semanticsLabel ?? _buildDefaultSemanticsLabel();
    if (base.contains(silhouetteSemanticsMarker)) {
      return base;
    }
    return '$base · $silhouetteSemanticsMarker';
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final XzColors xzColors = context.xzColors;
    final MuscleMapModelData model = MuscleMapPathCache.modelFor(gender, side);
    final Path silhouettePath = MuscleMapPathCache.silhouetteFor(gender, side);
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
                silhouettePath: silhouettePath,
                partPaths: cachedPaths,
                hotParts: hotParts,
                recoverParts: recoverParts,
                selectedParts: selectedParts,
                palette: palette,
                isThumbnail: mode == MuscleMapMode.thumbnail,
                isMale: gender == BodyGender.male,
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
      label: _resolveSemanticsLabel(),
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
    required this.silhouetteFill,
    required this.silhouetteStroke,
    required this.idle,
    required this.idleDimmed,
    required this.hotStart,
    required this.hotEnd,
    required this.glow,
    required this.activeDivider,
    required this.selectedRim,
    required this.recover,
    required this.hatch,
    required this.inert,
    required this.hair,
    required this.line,
  });

  factory _MuscleMapPalette.resolve({
    required XzColors xzColors,
    required Brightness brightness,
    required MuscleMapMode mode,
  }) {
    final bool isDark = brightness == Brightness.dark;
    if (mode == MuscleMapMode.hero) {
      if (isDark) {
        return _MuscleMapPalette(
          silhouetteFill: const Color(0x26FFE8DA),
          silhouetteStroke: const Color(0x66FFD2BA),
          idle: const Color(0x3DFFE8DA),
          idleDimmed: const Color(0x24FFE8DA),
          hotStart: const Color(0xFFFFB896),
          hotEnd: const Color(0xFFEF7B52),
          glow: const Color(0x5EFF9A72),
          activeDivider: const Color(0x5236180D),
          selectedRim: const Color(0x70FFD2BC),
          recover: xzColors.muscleRecover,
          hatch: xzColors.muscleHatch,
          inert: const Color(0x2BFFE8DA),
          hair: const Color(0x52FFE8DA),
          line: const Color(0x661C0E08),
        );
      }
      return _MuscleMapPalette(
        silhouetteFill: const Color(0x99FFF8F1),
        silhouetteStroke: const Color(0x75964622),
        idle: const Color(0xC9FFFAF4),
        idleDimmed: const Color(0x8AFFFAF4),
        hotStart: const Color(0xFFEC7A4F),
        hotEnd: const Color(0xFFC54B27),
        glow: const Color(0x4DD95A32),
        activeDivider: const Color(0x5CFFF6EE),
        selectedRim: const Color(0x75FFF4EB),
        recover: xzColors.muscleRecover,
        hatch: xzColors.muscleHatch,
        inert: const Color(0xADFFFAF4),
        hair: const Color(0x667A3A1E),
        line: const Color(0x42964622),
      );
    }

    final Color idleDimmed =
        Color.lerp(xzColors.muscleIdle, xzColors.muscleSilhouetteFill, 0.44) ??
        xzColors.muscleIdle;
    final Color activeDivider = isDark
        ? const Color(0x5226130B)
        : const Color(0x5CFFF9F3);
    final Color selectedRim = isDark
        ? const Color(0x75FFD7C2)
        : const Color(0x6BFFF5EC);

    return _MuscleMapPalette(
      silhouetteFill: xzColors.muscleSilhouetteFill,
      silhouetteStroke: xzColors.muscleSilhouetteStroke,
      idle: xzColors.muscleIdle,
      idleDimmed: idleDimmed,
      hotStart: xzColors.muscleHotLight,
      hotEnd: xzColors.muscleHot,
      glow: xzColors.muscleGlow,
      activeDivider: activeDivider,
      selectedRim: selectedRim,
      recover: xzColors.muscleRecover,
      hatch: xzColors.muscleHatch,
      inert: xzColors.muscleInert,
      hair: xzColors.muscleHair,
      line: xzColors.muscleLine,
    );
  }

  final Color silhouetteFill;
  final Color silhouetteStroke;
  final Color idle;
  final Color idleDimmed;
  final Color hotStart;
  final Color hotEnd;
  final Color glow;
  final Color activeDivider;
  final Color selectedRim;
  final Color recover;
  final Color hatch;
  final Color inert;
  final Color hair;
  final Color line;

  @override
  bool operator ==(Object other) {
    return other is _MuscleMapPalette &&
        other.silhouetteFill == silhouetteFill &&
        other.silhouetteStroke == silhouetteStroke &&
        other.idle == idle &&
        other.idleDimmed == idleDimmed &&
        other.hotStart == hotStart &&
        other.hotEnd == hotEnd &&
        other.glow == glow &&
        other.activeDivider == activeDivider &&
        other.selectedRim == selectedRim &&
        other.recover == recover &&
        other.hatch == hatch &&
        other.inert == inert &&
        other.hair == hair &&
        other.line == line;
  }

  @override
  int get hashCode => Object.hash(
    silhouetteFill,
    silhouetteStroke,
    idle,
    idleDimmed,
    hotStart,
    hotEnd,
    glow,
    activeDivider,
    selectedRim,
    recover,
    hatch,
    inert,
    hair,
    line,
  );
}

class _MuscleMapPainter extends CustomPainter {
  const _MuscleMapPainter({
    required this.viewBox,
    required this.silhouettePath,
    required this.partPaths,
    required this.hotParts,
    required this.recoverParts,
    required this.selectedParts,
    required this.palette,
    required this.isThumbnail,
    required this.isMale,
  });

  final MuscleMapViewBox viewBox;
  final Path silhouettePath;
  final Map<String, List<Path>> partPaths;
  final Set<String> hotParts;
  final Set<String> recoverParts;
  final Set<String> selectedParts;
  final _MuscleMapPalette palette;
  final bool isThumbnail;
  final bool isMale;

  @override
  void paint(Canvas canvas, Size size) {
    final MuscleMapTransform transform = MuscleMapTransform.fit(viewBox, size);
    canvas.save();
    canvas.translate(transform.offsetX, transform.offsetY);
    canvas.scale(transform.scale, transform.scale);

    // Layer 1: Continuous human body base silhouette + outer contour
    final Paint silhouetteFillPaint = Paint()
      ..style = PaintingStyle.fill
      ..color = palette.silhouetteFill
      ..isAntiAlias = true;
    final Paint silhouetteStrokePaint = Paint()
      ..style = PaintingStyle.stroke
      ..color = palette.silhouetteStroke
      ..strokeWidth = transform.nonScalingStroke(isThumbnail ? 0.85 : 1.3)
      ..strokeJoin = StrokeJoin.round
      ..strokeCap = StrokeCap.round
      ..isAntiAlias = true;

    canvas.drawPath(silhouettePath, silhouetteFillPaint);

    // For male models, the MIT outline path opens across the crown where
    // head/hair sit; stroke the crown subtly before filling so the head
    // contour stays seamlessly continuous with the body outline.
    if (isMale) {
      final List<Path>? headPaths = partPaths['head'];
      if (headPaths != null) {
        for (final Path path in headPaths) {
          canvas.drawPath(path, silhouetteStrokePaint);
        }
      }
    }

    final Paint fillPaint = Paint()
      ..style = PaintingStyle.fill
      ..isAntiAlias = true;
    final Paint linePaint = Paint()
      ..style = PaintingStyle.stroke
      ..color = palette.line
      ..strokeWidth = transform.nonScalingStroke(isThumbnail ? 0.3 : 0.65)
      ..strokeJoin = StrokeJoin.round
      ..strokeCap = StrokeCap.round
      ..isAntiAlias = true;

    final bool hasFocus = selectedParts.isNotEmpty;
    final List<Path> recoveringPaths = <Path>[];
    final List<Path> activePaths = <Path>[];
    final List<Path> focusedSelectedPaths = <Path>[];

    // Layer 2: Inert structural anatomy + sculpted unselected muscle layer
    partPaths.forEach((String part, List<Path> paths) {
      final bool inert = kMuscleMapInertParts.contains(part);
      if (inert) {
        fillPaint.color = part == 'hair' ? palette.hair : palette.inert;
        for (final Path path in paths) {
          canvas.drawPath(path, fillPaint);
        }
        return;
      }

      final bool isRecover = recoverParts.contains(part);
      final bool isSelected = selectedParts.contains(part);
      final bool isHot = !isRecover && hotParts.contains(part);

      if (isRecover) {
        recoveringPaths.addAll(paths);
        return;
      }
      if (isSelected || isHot) {
        activePaths.addAll(paths);
        if (isSelected) {
          focusedSelectedPaths.addAll(paths);
        }
        return;
      }

      fillPaint.color = hasFocus ? palette.idleDimmed : palette.idle;
      for (final Path path in paths) {
        canvas.drawPath(path, fillPaint);
        canvas.drawPath(path, linePaint);
      }
    });

    // Draw the continuous outer body contour over the base + inert limbs
    canvas.drawPath(silhouettePath, silhouetteStrokePaint);

    // Layer 3A: Recovering muscles (warm honey-gold + fine 45° diagonal hatch)
    if (recoveringPaths.isNotEmpty) {
      fillPaint.color = palette.recover;
      for (final Path path in recoveringPaths) {
        canvas.drawPath(path, fillPaint);
      }
      _paintDiagonalHatch(canvas, recoveringPaths);
      for (final Path path in recoveringPaths) {
        canvas.drawPath(path, linePaint);
      }
    }

    // Layer 3B: Highlighted & selected muscles (soft coral glow + warm
    // apricot-coral gradient fill + ultra-fine translucent fiber dividers)
    if (activePaths.isNotEmpty) {
      if (!isThumbnail) {
        final Paint glowPaint = Paint()
          ..style = PaintingStyle.fill
          ..color = palette.glow
          ..maskFilter = MaskFilter.blur(
            BlurStyle.normal,
            transform.nonScalingStroke(
              focusedSelectedPaths.isNotEmpty ? 5.0 : 3.2,
            ),
          )
          ..isAntiAlias = true;
        for (final Path path in activePaths) {
          canvas.drawPath(path, glowPaint);
        }
      }

      Rect? activeBounds;
      for (final Path path in activePaths) {
        final Rect b = path.getBounds();
        if (!b.isEmpty) {
          activeBounds = activeBounds == null
              ? b
              : activeBounds.expandToInclude(b);
        }
      }

      final Paint gradientPaint = Paint()
        ..style = PaintingStyle.fill
        ..isAntiAlias = true;
      if (activeBounds != null && !activeBounds.isEmpty) {
        gradientPaint.shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: <Color>[palette.hotStart, palette.hotEnd],
        ).createShader(activeBounds);
      } else {
        gradientPaint.color = palette.hotEnd;
      }

      final Paint activeDividerPaint = Paint()
        ..style = PaintingStyle.stroke
        ..color = palette.activeDivider
        ..strokeWidth = transform.nonScalingStroke(isThumbnail ? 0.25 : 0.65)
        ..strokeJoin = StrokeJoin.round
        ..strokeCap = StrokeCap.round
        ..isAntiAlias = true;

      for (final Path path in activePaths) {
        canvas.drawPath(path, gradientPaint);
        canvas.drawPath(path, activeDividerPaint);
      }

      if (focusedSelectedPaths.isNotEmpty && !isThumbnail) {
        final Paint softRimPaint = Paint()
          ..style = PaintingStyle.stroke
          ..color = palette.selectedRim
          ..strokeWidth = transform.nonScalingStroke(0.95)
          ..strokeJoin = StrokeJoin.round
          ..strokeCap = StrokeCap.round
          ..isAntiAlias = true;
        for (final Path path in focusedSelectedPaths) {
          canvas.drawPath(path, softRimPaint);
        }
      }
    }

    canvas.restore();
  }

  void _paintDiagonalHatch(Canvas canvas, List<Path> paths) {
    final Paint hatchPaint = Paint()
      ..style = PaintingStyle.stroke
      ..color = palette.hatch
      ..strokeWidth = 5.5
      ..isAntiAlias = true;
    const double step = 20.0;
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
        oldDelegate.silhouettePath != silhouettePath ||
        oldDelegate.partPaths != partPaths ||
        oldDelegate.palette != palette ||
        oldDelegate.isThumbnail != isThumbnail ||
        oldDelegate.isMale != isMale ||
        !setEquals(oldDelegate.hotParts, hotParts) ||
        !setEquals(oldDelegate.recoverParts, recoverParts) ||
        !setEquals(oldDelegate.selectedParts, selectedParts);
  }
}
