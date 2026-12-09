import 'package:material_ui/material_ui.dart';

import '../../app/app_theme.dart';
import '../models/fitness_models.dart';

class XzSectionHeader extends StatelessWidget {
  const XzSectionHeader({super.key, required this.title, this.trailing});

  final String title;
  final String? trailing;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: XzSpacing.sp5, bottom: XzSpacing.sp3),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.baseline,
        textBaseline: TextBaseline.alphabetic,
        children: <Widget>[
          Expanded(child: Text(title, style: theme.textTheme.titleMedium)),
          if (trailing != null)
            Text(trailing!, style: theme.textTheme.bodySmall),
        ],
      ),
    );
  }
}

class XzGroupedCard extends StatelessWidget {
  const XzGroupedCard({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final XzColors xzColors = context.xzColors;
    final XzShadows xzShadows = context.xzShadows;
    final List<Widget> items = <Widget>[];
    for (int i = 0; i < children.length; i += 1) {
      if (i > 0) {
        items.add(
          const Divider(indent: XzSpacing.sp4, endIndent: XzSpacing.sp4),
        );
      }
      items.add(children[i]);
    }
    return Container(
      decoration: BoxDecoration(
        color: xzColors.card,
        borderRadius: BorderRadius.circular(XzRadius.lg),
        boxShadow: xzShadows.level1,
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: items,
      ),
    );
  }
}

class XzOptionCard extends StatelessWidget {
  const XzOptionCard({
    super.key,
    required this.semanticsId,
    required this.title,
    this.subtitle,
    required this.selected,
    required this.onTap,
    this.multiSelect = false,
  });

  final String semanticsId;
  final String title;
  final String? subtitle;
  final bool selected;
  final VoidCallback onTap;
  final bool multiSelect;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colors = theme.colorScheme;
    final XzColors xzColors = context.xzColors;

    return Padding(
      padding: const EdgeInsets.only(bottom: XzSpacing.sp2),
      child: Semantics(
        identifier: semanticsId,
        button: true,
        selected: selected,
        container: true,
        child: Material(
          color: selected ? xzColors.primarySoft : xzColors.card,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(XzRadius.lg),
            side: BorderSide(
              color: selected ? colors.primary : colors.outlineVariant,
              width: selected ? 2 : 1.5,
            ),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 62),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: XzSpacing.sp4,
                  vertical: 10,
                ),
                child: Row(
                  children: <Widget>[
                    Container(
                      width: 24,
                      height: 24,
                      decoration: BoxDecoration(
                        color: selected ? colors.primary : Colors.transparent,
                        borderRadius: BorderRadius.circular(
                          multiSelect ? 7 : 999,
                        ),
                        border: Border.all(
                          color: selected ? colors.primary : colors.outline,
                          width: 2,
                        ),
                      ),
                      child: selected
                          ? Icon(
                              Icons.check_rounded,
                              size: 16,
                              color: colors.onPrimary,
                            )
                          : null,
                    ),
                    const SizedBox(width: XzSpacing.sp3),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            title,
                            style: theme.textTheme.titleSmall?.copyWith(
                              color: selected
                                  ? xzColors.onPrimarySoft
                                  : colors.onSurface,
                            ),
                          ),
                          if (subtitle != null &&
                              subtitle!.isNotEmpty) ...<Widget>[
                            const SizedBox(height: 2),
                            Text(
                              subtitle!,
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: selected
                                    ? xzColors.onPrimarySoft.withValues(
                                        alpha: 0.86,
                                      )
                                    : colors.onSurfaceVariant,
                              ),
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
        ),
      ),
    );
  }
}

class XzFilterPill extends StatelessWidget {
  const XzFilterPill({
    super.key,
    required this.semanticsId,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String semanticsId;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colors = theme.colorScheme;
    final XzColors xzColors = context.xzColors;

    return Semantics(
      identifier: semanticsId,
      button: true,
      selected: selected,
      container: true,
      child: Material(
        color: selected ? colors.inverseSurface : xzColors.card,
        shape: StadiumBorder(
          side: BorderSide(
            color: selected ? colors.inverseSurface : colors.outlineVariant,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 40),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              child: Text(
                label,
                style: theme.textTheme.labelMedium?.copyWith(
                  color: selected ? colors.onInverseSurface : colors.onSurface,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class XzGenderToggle extends StatelessWidget {
  const XzGenderToggle({
    super.key,
    required this.selected,
    required this.onChanged,
    required this.idPrefix,
  });

  final BodyGender selected;
  final ValueChanged<BodyGender> onChanged;
  final String idPrefix;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colors = theme.colorScheme;
    final XzColors xzColors = context.xzColors;
    final XzShadows xzShadows = context.xzShadows;

    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: colors.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: BodyGender.values.map((BodyGender gender) {
          final bool active = selected == gender;
          return Semantics(
            identifier: '$idPrefix-${gender.id}',
            button: true,
            selected: active,
            container: true,
            child: GestureDetector(
              onTap: () => onChanged(gender),
              child: AnimatedContainer(
                duration: XzMotion.resolve(context, XzMotion.medium),
                curve: XzMotion.curve,
                constraints: const BoxConstraints(minWidth: 52, minHeight: 38),
                alignment: Alignment.center,
                padding: const EdgeInsets.symmetric(horizontal: 14),
                decoration: BoxDecoration(
                  color: active ? xzColors.card : Colors.transparent,
                  borderRadius: BorderRadius.circular(999),
                  boxShadow: active ? xzShadows.level1 : null,
                ),
                child: Text(
                  gender.label,
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: active ? colors.onSurface : colors.onSurfaceVariant,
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
