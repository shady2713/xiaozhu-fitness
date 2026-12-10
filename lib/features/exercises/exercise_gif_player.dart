import 'package:material_ui/material_ui.dart';

import '../../app/app_theme.dart';
import 'exercise_gif_assets.dart';

/// Light-theme warm stage background for exercise GIF demonstrations.
const Color kExerciseGifLightBackground = Color(0xFFFBF8F3);

/// Light-theme warm cocoa ink used to tint transparent line-art GIFs.
const Color kExerciseGifLightInk = Color(0xFF3A241B);

/// Dark-theme warm cocoa stage background for exercise GIF demonstrations.
const Color kExerciseGifDarkBackground = Color(0xFF241C18);

/// Dark-theme soft warm ivory ink used to tint transparent line-art GIFs.
const Color kExerciseGifDarkInk = Color(0xFFF5E6DA);

/// Notice shown when an exercise's bundled GIF is only an approximate reference.
const String kExerciseGifApproximateNotice = '近似动作参考 · 请以文字要领为准';

/// Status copy while a bundled GIF asset is still decoding.
const String kExerciseGifLoadingMessage = '动作演示加载中…';

/// Status copy when a bundled GIF asset fails to load or decode.
const String kExerciseGifErrorMessage = '动图暂不可用，请参考下方文字要领';

/// Status copy when an exercise has no mapped GIF demonstration asset.
const String kExerciseGifEmptyMessage = '暂无动图示范，请参考下方文字要领';

/// Resolves the warm stage background color for [brightness].
Color exerciseGifStageColor(Brightness brightness) {
  return brightness == Brightness.dark
      ? kExerciseGifDarkBackground
      : kExerciseGifLightBackground;
}

/// Resolves the line-art tint color for [brightness].
Color exerciseGifInkColor(Brightness brightness) {
  return brightness == Brightness.dark
      ? kExerciseGifDarkInk
      : kExerciseGifLightInk;
}

/// Offline looping GIF demonstration player for exercises.
///
/// Automatically tints transparent line-art GIFs for light and dark themes,
/// supports one-tap play/pause freezing via [TickerMode], honors system
/// `MediaQuery.disableAnimationsOf(context)`, annotates approximate reference
/// demos, distinguishes loading/error/unavailable states, and offers an
/// optional compact expandable layout for the immersive workout player.
class ExerciseGifPlayer extends StatefulWidget {
  const ExerciseGifPlayer({
    super.key,
    required this.exerciseId,
    required this.exerciseName,
    this.compact = false,
    this.expandable = false,
    this.semanticsId = 'exercise-gif-player',
  });

  final String exerciseId;
  final String exerciseName;
  final bool compact;
  final bool expandable;
  final String semanticsId;

  @override
  State<ExerciseGifPlayer> createState() => _ExerciseGifPlayerState();
}

class _ExerciseGifPlayerState extends State<ExerciseGifPlayer> {
  bool _userPaused = false;
  bool _isExpanded = false;

  @override
  void didUpdateWidget(covariant ExerciseGifPlayer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.exerciseId != widget.exerciseId && _userPaused) {
      _userPaused = false;
    }
  }

  void _togglePlayback() {
    setState(() {
      _userPaused = !_userPaused;
    });
  }

  void _toggleExpanded() {
    if (!widget.expandable) {
      return;
    }
    setState(() {
      _isExpanded = !_isExpanded;
    });
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colors = theme.colorScheme;
    final XzColors xzColors = context.xzColors;
    final bool isDark = theme.brightness == Brightness.dark;
    final Color stageColor = exerciseGifStageColor(theme.brightness);
    final Color inkColor = exerciseGifInkColor(theme.brightness);
    final Color borderColor = colors.outlineVariant.withValues(
      alpha: isDark ? 0.85 : 0.72,
    );
    final Color badgeBg = isDark
        ? colors.surfaceContainerHigh
        : colors.surfaceContainer;
    final String? slug = resolvedExerciseGifSlugFor(widget.exerciseId);
    final String? assetPath = exerciseGifAssetPath(widget.exerciseId);
    final bool hasAsset = assetPath != null;
    final bool isApproximate =
        hasAsset && isApproximateExerciseGif(widget.exerciseId);

    final bool reduceMotion = MediaQuery.disableAnimationsOf(context);
    final bool isPlaying = hasAsset && !_userPaused && !reduceMotion;
    final bool isCompactCollapsed = widget.compact && !_isExpanded;

    final String statusLabel = !hasAsset
        ? '暂无示范'
        : reduceMotion
        ? '已定格（系统减弱动态）'
        : isPlaying
        ? '播放中'
        : '已暂停';
    final String approximateSuffix = isApproximate ? ' · 近似动作参考' : '';
    final double stageHeight = isCompactCollapsed ? 108 : 168;
    final double imageExtent = isCompactCollapsed ? 96 : 152;

    return Semantics(
      identifier: widget.semanticsId,
      label:
          '${widget.exerciseName}动作演示 · $statusLabel · ${slug ?? 'unmapped'}$approximateSuffix',
      container: true,
      explicitChildNodes: true,
      child: Container(
        padding: EdgeInsets.fromLTRB(
          XzSpacing.sp3,
          isCompactCollapsed ? XzSpacing.sp2 : XzSpacing.sp3,
          XzSpacing.sp3,
          XzSpacing.sp2,
        ),
        decoration: BoxDecoration(
          color: stageColor,
          borderRadius: BorderRadius.circular(XzRadius.lg),
          border: Border.all(color: borderColor),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Row(
              children: <Widget>[
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: badgeBg,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Container(
                        width: 7,
                        height: 7,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: isPlaying ? colors.primary : colors.outline,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Semantics(
                        identifier: 'exercise-gif-status',
                        container: true,
                        child: Text(
                          '动作演示 · $statusLabel',
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: colors.onSurface,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const Spacer(),
                if (widget.expandable) ...<Widget>[
                  Semantics(
                    identifier: 'exercise-gif-expand-button',
                    button: true,
                    label: _isExpanded ? '收起动作演示' : '展开动作演示',
                    container: true,
                    child: _StageControlPill(
                      icon: _isExpanded
                          ? Icons.unfold_less_rounded
                          : Icons.unfold_more_rounded,
                      label: _isExpanded ? '收起' : '展开',
                      backgroundColor: badgeBg,
                      foregroundColor: colors.onSurface,
                      onTap: _toggleExpanded,
                    ),
                  ),
                  const SizedBox(width: 6),
                ],
                Semantics(
                  identifier: 'exercise-gif-toggle-button',
                  button: true,
                  enabled: hasAsset && !reduceMotion,
                  label: isPlaying ? '暂停动作演示' : '播放动作演示',
                  container: true,
                  child: _StageControlPill(
                    icon: isPlaying
                        ? Icons.pause_rounded
                        : Icons.play_arrow_rounded,
                    label: isPlaying ? '暂停' : '播放',
                    backgroundColor: isPlaying || !hasAsset
                        ? badgeBg
                        : colors.primaryContainer,
                    foregroundColor: isPlaying || !hasAsset
                        ? colors.onSurface
                        : colors.onPrimaryContainer,
                    onTap: (!hasAsset || reduceMotion) ? null : _togglePlayback,
                  ),
                ),
              ],
            ),
            if (isApproximate) ...<Widget>[
              const SizedBox(height: XzSpacing.sp2),
              Semantics(
                identifier: 'exercise-gif-approximate-badge',
                container: true,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: xzColors.secondarySoft,
                    borderRadius: BorderRadius.circular(XzRadius.sm),
                  ),
                  child: Row(
                    children: <Widget>[
                      Icon(
                        Icons.info_outline_rounded,
                        size: 14,
                        color: xzColors.onSecondarySoft,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          kExerciseGifApproximateNotice,
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: xzColors.onSecondarySoft,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
            const SizedBox(height: XzSpacing.sp2),
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: widget.expandable
                  ? _toggleExpanded
                  : ((!hasAsset || reduceMotion) ? null : _togglePlayback),
              child: AnimatedContainer(
                duration: XzMotion.resolve(context, XzMotion.medium),
                curve: XzMotion.curve,
                height: stageHeight,
                alignment: Alignment.center,
                child: Stack(
                  alignment: Alignment.center,
                  children: <Widget>[
                    if (hasAsset)
                      TickerMode(
                        enabled: isPlaying,
                        child: Image.asset(
                          assetPath,
                          key: ValueKey<String>(assetPath),
                          width: imageExtent,
                          height: imageExtent,
                          fit: BoxFit.contain,
                          color: inkColor,
                          colorBlendMode: BlendMode.srcIn,
                          filterQuality: FilterQuality.medium,
                          gaplessPlayback: false,
                          excludeFromSemantics: true,
                          frameBuilder:
                              (
                                BuildContext context,
                                Widget child,
                                int? frame,
                                bool wasSynchronouslyLoaded,
                              ) {
                                if (wasSynchronouslyLoaded || frame != null) {
                                  return child;
                                }
                                return _GifStatePlaceholder(
                                  semanticsId: 'exercise-gif-loading-state',
                                  icon: Icons.hourglass_top_rounded,
                                  message: kExerciseGifLoadingMessage,
                                  inkColor: inkColor,
                                  compact: isCompactCollapsed,
                                );
                              },
                          errorBuilder:
                              (
                                BuildContext context,
                                Object error,
                                StackTrace? stackTrace,
                              ) {
                                return _GifStatePlaceholder(
                                  semanticsId: 'exercise-gif-error-state',
                                  icon: Icons.broken_image_outlined,
                                  message: kExerciseGifErrorMessage,
                                  inkColor: inkColor,
                                  compact: isCompactCollapsed,
                                );
                              },
                        ),
                      )
                    else
                      _GifStatePlaceholder(
                        semanticsId: 'exercise-gif-empty-state',
                        icon: Icons.menu_book_outlined,
                        message: kExerciseGifEmptyMessage,
                        inkColor: inkColor,
                        compact: isCompactCollapsed,
                      ),
                    if (hasAsset && !isPlaying)
                      Positioned(
                        right: 4,
                        bottom: 4,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: colors.inverseSurface.withValues(
                              alpha: 0.86,
                            ),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: <Widget>[
                              Icon(
                                Icons.pause_circle_outline_rounded,
                                size: 12,
                                color: colors.onInverseSurface,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                '静帧定格',
                                style: theme.textTheme.labelSmall?.copyWith(
                                  fontSize: 10,
                                  color: colors.onInverseSurface,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: XzSpacing.sp1),
            Text(
              kExerciseGifAttribution,
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.labelSmall?.copyWith(
                fontSize: 10,
                fontWeight: FontWeight.w500,
                color: colors.onSurfaceVariant.withValues(alpha: 0.78),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StageControlPill extends StatelessWidget {
  const _StageControlPill({
    required this.icon,
    required this.label,
    required this.backgroundColor,
    required this.foregroundColor,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final Color backgroundColor;
  final Color foregroundColor;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final bool enabled = onTap != null;
    return Material(
      color: backgroundColor.withValues(alpha: enabled ? 1.0 : 0.55),
      borderRadius: BorderRadius.circular(999),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(999),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Icon(
                icon,
                size: 15,
                color: foregroundColor.withValues(alpha: enabled ? 1.0 : 0.6),
              ),
              const SizedBox(width: 3),
              Text(
                label,
                style: theme.textTheme.labelSmall?.copyWith(
                  color: foregroundColor.withValues(alpha: enabled ? 1.0 : 0.6),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _GifStatePlaceholder extends StatelessWidget {
  const _GifStatePlaceholder({
    required this.semanticsId,
    required this.icon,
    required this.message,
    required this.inkColor,
    required this.compact,
  });

  final String semanticsId;
  final IconData icon;
  final String message;
  final Color inkColor;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Semantics(
      identifier: semanticsId,
      container: true,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: XzSpacing.sp3),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Icon(
              icon,
              size: compact ? 32 : 42,
              color: inkColor.withValues(alpha: 0.55),
            ),
            const SizedBox(height: 6),
            Text(
              message,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodySmall?.copyWith(
                color: inkColor.withValues(alpha: 0.78),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
