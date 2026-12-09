import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../app/app_theme.dart';
import '../../app/shell_controller.dart';
import 'workout_session_controller.dart';

@immutable
class RelaxStep {
  const RelaxStep({required this.title, required this.cue});

  final String title;
  final String cue;
}

@immutable
class RelaxRoutine {
  const RelaxRoutine({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.steps,
  });

  final String id;
  final String title;
  final String subtitle;
  final List<RelaxStep> steps;
}

const RelaxRoutine kNeckRelaxRoutine = RelaxRoutine(
  id: 'neck',
  title: '久坐肩颈舒缓',
  subtitle: '坐着就能做 · 5 分钟',
  steps: <RelaxStep>[
    RelaxStep(title: '左侧颈部拉伸', cue: '右手轻扶头侧，左肩放松下沉'),
    RelaxStep(title: '右侧颈部拉伸', cue: '左手轻扶头侧，右肩放松下沉'),
    RelaxStep(title: '肩胛后缩', cue: '肩胛向后向下轻夹，停 3 秒再松开'),
    RelaxStep(title: '胸口打开', cue: '双手背后交握，下巴微收打开胸前'),
    RelaxStep(title: '缓慢呼吸', cue: '吸气 4 秒，呼气 6 秒，让肩膀垂下来'),
  ],
);

const RelaxRoutine kSleepRelaxRoutine = RelaxRoutine(
  id: 'sleep',
  title: '睡前放松拉伸',
  subtitle: '垫上或床上 · 5 分钟',
  steps: <RelaxStep>[
    RelaxStep(title: '婴儿式', cue: '臀向后坐向脚跟，额头轻放垫面'),
    RelaxStep(title: '仰卧抱膝', cue: '轻轻左右摇动，舒缓下背'),
    RelaxStep(title: '仰卧脊柱轻扭转', cue: '左右各停留 30 秒，肩膀贴地'),
    RelaxStep(title: '腿靠墙放松', cue: '双腿自然上抬，放松小腿与脚踝'),
    RelaxStep(title: '4-6 慢呼吸', cue: '呼气比吸气更长，准备安心入睡'),
  ],
);

Future<void> showRelaxPlayerSheet(
  BuildContext context, {
  required RelaxRoutine routine,
  required ShellController controller,
  bool autoStart = true,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (BuildContext sheetContext) {
      return _RelaxPlayerSheetBody(
        routine: routine,
        controller: controller,
        autoStart: autoStart,
      );
    },
  );
}

class _RelaxPlayerSheetBody extends StatefulWidget {
  const _RelaxPlayerSheetBody({
    required this.routine,
    required this.controller,
    required this.autoStart,
  });

  final RelaxRoutine routine;
  final ShellController controller;
  final bool autoStart;

  @override
  State<_RelaxPlayerSheetBody> createState() => _RelaxPlayerSheetBodyState();
}

class _RelaxPlayerSheetBodyState extends State<_RelaxPlayerSheetBody> {
  static const int _totalSeconds = 300;
  int _remainingSeconds = _totalSeconds;
  bool _running = false;
  Timer? _timer;

  int get _currentStepIndex {
    final int elapsed = _totalSeconds - _remainingSeconds;
    final int perStep = _totalSeconds ~/ widget.routine.steps.length;
    return (elapsed ~/ perStep).clamp(0, widget.routine.steps.length - 1);
  }

  @override
  void initState() {
    super.initState();
    if (widget.autoStart) {
      _startTimer();
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _startTimer() {
    _timer?.cancel();
    setState(() {
      _running = true;
    });
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) {
        return;
      }
      if (_remainingSeconds > 1) {
        setState(() {
          _remainingSeconds -= 1;
        });
      } else {
        _timer?.cancel();
        setState(() {
          _remainingSeconds = 0;
          _running = false;
        });
      }
    });
  }

  void _toggleRunning() {
    if (_running) {
      _timer?.cancel();
      setState(() {
        _running = false;
      });
    } else {
      if (_remainingSeconds == 0) {
        _remainingSeconds = _totalSeconds;
      }
      _startTimer();
    }
  }

  void _finishRelax() {
    _timer?.cancel();
    widget.controller.recordRelaxCompleted(
      title: widget.routine.title,
      minutes: 5,
    );
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colors = theme.colorScheme;
    final XzColors xzColors = context.xzColors;
    final int currentIdx = _currentStepIndex;
    final double progress = 1.0 - (_remainingSeconds / _totalSeconds);

    return Semantics(
      identifier: 'relax-player-sheet',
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
            Row(
              children: <Widget>[
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        widget.routine.title,
                        style: theme.textTheme.titleLarge,
                      ),
                      Text(
                        widget.routine.subtitle,
                        style: theme.textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.close_rounded),
                ),
              ],
            ),
            const SizedBox(height: XzSpacing.sp4),
            Center(
              child: SizedBox(
                width: 148,
                height: 148,
                child: CustomPaint(
                  painter: _RelaxRingPainter(
                    progress: progress,
                    trackColor: colors.surfaceContainerHighest,
                    arcColor: colors.primaryContainer,
                  ),
                  child: Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        Semantics(
                          identifier: 'relax-timer-text',
                          container: true,
                          child: Text(
                            formatMmSs(_remainingSeconds),
                            style: xzTabular(theme.textTheme.displayMedium)
                                .copyWith(
                                  fontSize: 32,
                                  height: 38 / 32,
                                  fontWeight: FontWeight.w700,
                                ),
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          widget.routine.steps[currentIdx].title,
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: colors.primary,
                            fontWeight: FontWeight.w700,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: XzSpacing.sp4),
            for (int i = 0; i < widget.routine.steps.length; i += 1)
              Container(
                margin: const EdgeInsets.only(bottom: 6),
                padding: const EdgeInsets.symmetric(
                  horizontal: XzSpacing.sp3,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: i == currentIdx
                      ? xzColors.primarySoft
                      : colors.surfaceContainer,
                  borderRadius: BorderRadius.circular(XzRadius.sm),
                ),
                child: Row(
                  children: <Widget>[
                    Text(
                      '${i + 1}',
                      style: xzTabular(theme.textTheme.labelMedium).copyWith(
                        color: i == currentIdx
                            ? colors.primary
                            : colors.onSurfaceVariant,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(width: XzSpacing.sp2),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            widget.routine.steps[i].title,
                            style: theme.textTheme.titleSmall?.copyWith(
                              color: i == currentIdx
                                  ? colors.primary
                                  : colors.onSurface,
                            ),
                          ),
                          Text(
                            widget.routine.steps[i].cue,
                            style: theme.textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            const SizedBox(height: XzSpacing.sp3),
            Row(
              children: <Widget>[
                Expanded(
                  child: Semantics(
                    identifier: 'relax-toggle-button',
                    button: true,
                    container: true,
                    child: FilledButton.tonalIcon(
                      onPressed: _toggleRunning,
                      icon: Icon(
                        _running
                            ? Icons.pause_rounded
                            : Icons.play_arrow_rounded,
                      ),
                      label: Text(_running ? '暂停计时' : '继续计时'),
                    ),
                  ),
                ),
                const SizedBox(width: XzSpacing.sp2),
                Expanded(
                  child: Semantics(
                    identifier: 'relax-finish-button',
                    button: true,
                    container: true,
                    child: FilledButton(
                      onPressed: _finishRelax,
                      child: const Text('完成舒缓'),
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

class _RelaxRingPainter extends CustomPainter {
  const _RelaxRingPainter({
    required this.progress,
    required this.trackColor,
    required this.arcColor,
  });

  final double progress;
  final Color trackColor;
  final Color arcColor;

  @override
  void paint(Canvas canvas, Size size) {
    final Offset center = Offset(size.width / 2, size.height / 2);
    final double radius = math.min(size.width, size.height) / 2 - 8;

    final Paint trackPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 8
      ..color = trackColor;
    canvas.drawCircle(center, radius, trackPaint);

    final Paint arcPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 8
      ..strokeCap = StrokeCap.round
      ..color = arcColor;
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -math.pi / 2,
      math.pi * 2 * progress.clamp(0.02, 1.0),
      false,
      arcPaint,
    );
  }

  @override
  bool shouldRepaint(covariant _RelaxRingPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.trackColor != trackColor ||
        oldDelegate.arcColor != arcColor;
  }
}
