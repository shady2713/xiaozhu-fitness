import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/app_theme.dart';
import '../../app/shell_controller.dart';
import '../../shared/models/fitness_models.dart';
import 'progress_models.dart';

class WeightTrendChart extends StatelessWidget {
  const WeightTrendChart({super.key, required this.entries});

  final List<WeightEntry> entries;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colors = theme.colorScheme;
    final List<WeightEntry> visible = normalizeWeightEntries(
      entries,
      maxDays: kWeightHistoryMaxDays,
    );
    final WeightTrendSummary summary = computeWeightTrend(visible);
    final List<double> values = visible.isEmpty
        ? const <double>[54.0]
        : visible.map((WeightEntry e) => e.weightKg).toList(growable: false);
    final String startDateLabel = visible.isEmpty
        ? '较早'
        : formatShortMonthDay(visible.first.dateIso);
    final String endDateLabel = visible.isEmpty
        ? '最近'
        : formatShortMonthDay(visible.last.dateIso);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Semantics(
          identifier: 'progress-weight-chart',
          image: true,
          label:
              '近 ${visible.length} 天体重趋势（2–4 周窗口），从 ${values.first.toStringAsFixed(1)} 到 ${values.last.toStringAsFixed(1)} 千克',
          container: true,
          child: SizedBox(
            height: 140,
            width: double.infinity,
            child: CustomPaint(
              painter: _WeightTrendPainter(
                values: values,
                startLabel: startDateLabel,
                endLabel: endDateLabel,
                lineColor: colors.primaryContainer,
                dotStrokeColor: colors.primary,
                dotFillColor: colors.surface,
                labelColor: colors.onSurface,
                mutedColor: colors.onSurfaceVariant,
              ),
            ),
          ),
        ),
        const SizedBox(height: 4),
        Semantics(
          identifier: 'progress-weight-window-caption',
          container: true,
          child: Text(
            summary.windowLabel,
            style: theme.textTheme.labelSmall?.copyWith(
              color: colors.onSurfaceVariant,
            ),
          ),
        ),
      ],
    );
  }
}

class _WeightTrendPainter extends CustomPainter {
  const _WeightTrendPainter({
    required this.values,
    required this.startLabel,
    required this.endLabel,
    required this.lineColor,
    required this.dotStrokeColor,
    required this.dotFillColor,
    required this.labelColor,
    required this.mutedColor,
  });

  final List<double> values;
  final String startLabel;
  final String endLabel;
  final Color lineColor;
  final Color dotStrokeColor;
  final Color dotFillColor;
  final Color labelColor;
  final Color mutedColor;

  @override
  void paint(Canvas canvas, Size size) {
    if (values.isEmpty || size.width <= 0 || size.height <= 0) {
      return;
    }

    const double leftPad = 12;
    const double rightPad = 36;
    const double topPad = 26;
    const double bottomPad = 24;

    final double plotWidth = math.max(1, size.width - leftPad - rightPad);
    final double plotHeight = math.max(1, size.height - topPad - bottomPad);

    double minVal = values.first;
    double maxVal = values.first;
    for (final double v in values) {
      if (v < minVal) minVal = v;
      if (v > maxVal) maxVal = v;
    }
    minVal -= 0.6;
    maxVal += 0.6;
    final double range = math.max(0.5, maxVal - minVal);

    final List<Offset> points = <Offset>[];
    final int denominator = math.max(1, values.length - 1);
    for (int i = 0; i < values.length; i += 1) {
      final double x = values.length == 1
          ? leftPad + plotWidth
          : leftPad + (i / denominator) * plotWidth;
      final double y = topPad + ((maxVal - values[i]) / range) * plotHeight;
      points.add(Offset(x, y));
    }

    final Path curvePath = Path()..moveTo(points.first.dx, points.first.dy);
    for (int i = 1; i < points.length; i += 1) {
      final Offset prev = points[i - 1];
      final Offset curr = points[i];
      final double midX = (prev.dx + curr.dx) / 2;
      curvePath.cubicTo(midX, prev.dy, midX, curr.dy, curr.dx, curr.dy);
    }

    final double baselineY = size.height - bottomPad;
    if (points.length >= 2) {
      final Path fillPath = Path.from(curvePath)
        ..lineTo(points.last.dx, baselineY)
        ..lineTo(points.first.dx, baselineY)
        ..close();

      final Paint fillPaint = Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: <Color>[
            lineColor.withValues(alpha: 0.28),
            lineColor.withValues(alpha: 0.0),
          ],
        ).createShader(Rect.fromLTWH(0, topPad, size.width, plotHeight));
      canvas.drawPath(fillPath, fillPaint);

      final Paint strokePaint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..strokeCap = StrokeCap.round
        ..color = lineColor;
      canvas.drawPath(curvePath, strokePaint);
    }

    final Offset last = points.last;
    canvas.drawCircle(last, 5.5, Paint()..color = dotFillColor);
    canvas.drawCircle(
      last,
      5.5,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5
        ..color = dotStrokeColor,
    );

    _drawText(
      canvas,
      text: values.last.toStringAsFixed(1),
      offset: Offset(last.dx, last.dy - 20),
      color: labelColor,
      fontSize: 13,
      fontWeight: FontWeight.w700,
      centerX: true,
    );
    _drawText(
      canvas,
      text: startLabel,
      offset: Offset(leftPad, size.height - 16),
      color: mutedColor,
      fontSize: 11,
      fontWeight: FontWeight.w500,
    );
    _drawText(
      canvas,
      text: endLabel,
      offset: Offset(last.dx, size.height - 16),
      color: mutedColor,
      fontSize: 11,
      fontWeight: FontWeight.w500,
      centerX: true,
    );
  }

  void _drawText(
    Canvas canvas, {
    required String text,
    required Offset offset,
    required Color color,
    required double fontSize,
    required FontWeight fontWeight,
    bool centerX = false,
  }) {
    final TextPainter painter = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          fontFamily: kXiaozhuFontFamily,
          color: color,
          fontSize: fontSize,
          fontWeight: fontWeight,
          fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    final double dx = centerX ? offset.dx - painter.width / 2 : offset.dx;
    painter.paint(canvas, Offset(dx, offset.dy));
  }

  @override
  bool shouldRepaint(covariant _WeightTrendPainter oldDelegate) {
    if (oldDelegate.values.length != values.length ||
        oldDelegate.startLabel != startLabel ||
        oldDelegate.endLabel != endLabel ||
        oldDelegate.lineColor != lineColor ||
        oldDelegate.dotStrokeColor != dotStrokeColor ||
        oldDelegate.labelColor != labelColor) {
      return true;
    }
    for (int i = 0; i < values.length; i += 1) {
      if (oldDelegate.values[i] != values[i]) {
        return true;
      }
    }
    return false;
  }
}

Future<void> showWeightLogSheet(
  BuildContext context, {
  required ShellController controller,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (BuildContext sheetContext) {
      return _WeightLogSheetBody(controller: controller);
    },
  );
}

class _WeightLogSheetBody extends StatefulWidget {
  const _WeightLogSheetBody({required this.controller});

  final ShellController controller;

  @override
  State<_WeightLogSheetBody> createState() => _WeightLogSheetBodyState();
}

class _WeightLogSheetBodyState extends State<_WeightLogSheetBody> {
  late final TextEditingController _inputController;
  String? _errorText;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _inputController = TextEditingController(
      text: widget.controller.profile.weightKg.toStringAsFixed(1),
    );
  }

  @override
  void dispose() {
    _inputController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving) {
      return;
    }
    final double? parsed = double.tryParse(_inputController.text.trim());
    if (parsed == null || !parsed.isFinite || parsed < 30 || parsed > 250) {
      setState(() {
        _errorText = '体重请填 30–250 kg';
      });
      return;
    }
    setState(() {
      _saving = true;
      _errorText = null;
    });
    final bool saved = await widget.controller.saveWeightEntry(parsed);
    if (!mounted) {
      return;
    }
    if (!saved) {
      setState(() {
        _saving = false;
        _errorText = widget.controller.lastStorageError ?? '本地保存失败，请检查存储空间后重试';
      });
      return;
    }
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colors = theme.colorScheme;
    final double bottomInset = MediaQuery.viewInsetsOf(context).bottom;

    return Semantics(
      identifier: 'weight-log-sheet',
      container: true,
      explicitChildNodes: true,
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          XzSpacing.sp5,
          XzSpacing.sp4,
          XzSpacing.sp5,
          XzSpacing.sp5 + bottomInset,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Text('记录体重', style: theme.textTheme.titleLarge),
            const SizedBox(height: 6),
            Text(
              '每天早起空腹记录最稳，同日重复记录会自动更新当天数值，展示近 2–4 周（最多 28 天）趋势。',
              style: theme.textTheme.bodySmall,
            ),
            const SizedBox(height: XzSpacing.sp4),
            Semantics(
              identifier: 'weight-log-input',
              textField: true,
              container: true,
              child: TextField(
                controller: _inputController,
                autofocus: true,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                inputFormatters: <TextInputFormatter>[
                  FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
                ],
                style: xzTabular(theme.textTheme.headlineSmall),
                decoration: InputDecoration(
                  labelText: '今天的体重 (${widget.controller.todayDateIso})',
                  suffixText: 'kg',
                ),
                onChanged: (_) {
                  if (_errorText != null) {
                    setState(() => _errorText = null);
                  }
                },
                onSubmitted: (_) => unawaited(_save()),
              ),
            ),
            if (_errorText != null) ...<Widget>[
              const SizedBox(height: XzSpacing.sp2),
              Semantics(
                identifier: 'weight-log-error',
                container: true,
                child: Text(
                  _errorText!,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: colors.error,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
            const SizedBox(height: XzSpacing.sp4),
            Row(
              children: <Widget>[
                Expanded(
                  child: FilledButton.tonal(
                    onPressed: _saving
                        ? null
                        : () => Navigator.of(context).pop(),
                    child: const Text('取消'),
                  ),
                ),
                const SizedBox(width: XzSpacing.sp2),
                Expanded(
                  flex: 2,
                  child: Semantics(
                    identifier: 'weight-log-save-button',
                    button: true,
                    container: true,
                    child: FilledButton(
                      onPressed: _saving ? null : () => unawaited(_save()),
                      style: FilledButton.styleFrom(
                        backgroundColor: colors.primaryContainer,
                        foregroundColor: colors.onPrimaryContainer,
                      ),
                      child: Text(_saving ? '保存中...' : '保存记录'),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
