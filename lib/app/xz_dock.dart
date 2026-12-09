import 'dart:ui' show ImageFilter;

import 'package:material_ui/material_ui.dart';

import 'app_theme.dart';
import 'shell_controller.dart';

class XzDock extends StatelessWidget {
  const XzDock({super.key, required this.activeTab, required this.onSelectTab});

  final AppTab activeTab;
  final ValueChanged<AppTab> onSelectTab;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colors = theme.colorScheme;
    final XzColors xzColors = context.xzColors;
    final XzShadows xzShadows = context.xzShadows;
    final double bottomInset = MediaQuery.viewPaddingOf(context).bottom;
    final double barHeight = 68 + bottomInset;

    return SizedBox(
      height: barHeight + 24,
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.bottomCenter,
        children: <Widget>[
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            height: barHeight,
            child: ClipRect(
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
                child: Container(
                  decoration: BoxDecoration(
                    color: xzColors.dock,
                    border: Border(
                      top: BorderSide(color: colors.outlineVariant),
                    ),
                  ),
                ),
              ),
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: bottomInset + 6,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: XzSpacing.sp2),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: <Widget>[
                  Expanded(
                    child: _DockTabItem(
                      semanticsId: 'nav-tab-today',
                      label: '今日',
                      icon: Icons.wb_sunny_outlined,
                      activeIcon: Icons.wb_sunny_rounded,
                      selected: activeTab == AppTab.today,
                      onTap: () => onSelectTab(AppTab.today),
                    ),
                  ),
                  Expanded(
                    child: _DockTabItem(
                      semanticsId: 'nav-tab-progress',
                      label: '蜕变',
                      icon: Icons.trending_up_rounded,
                      activeIcon: Icons.trending_up_rounded,
                      selected: activeTab == AppTab.progress,
                      onTap: () => onSelectTab(AppTab.progress),
                    ),
                  ),
                  SizedBox(
                    width: 78,
                    child: _DockAiFab(
                      semanticsId: 'nav-tab-coach',
                      selected: activeTab == AppTab.coach,
                      shadows: xzShadows.fab,
                      onTap: () => onSelectTab(AppTab.coach),
                    ),
                  ),
                  Expanded(
                    child: _DockTabItem(
                      semanticsId: 'nav-tab-exercises',
                      label: '动作',
                      icon: Icons.fitness_center_outlined,
                      activeIcon: Icons.fitness_center_rounded,
                      selected: activeTab == AppTab.exercises,
                      onTap: () => onSelectTab(AppTab.exercises),
                    ),
                  ),
                  Expanded(
                    child: _DockTabItem(
                      semanticsId: 'nav-tab-profile',
                      label: '我的',
                      icon: Icons.person_outline_rounded,
                      activeIcon: Icons.person_rounded,
                      selected: activeTab == AppTab.profile,
                      onTap: () => onSelectTab(AppTab.profile),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DockTabItem extends StatelessWidget {
  const _DockTabItem({
    required this.semanticsId,
    required this.label,
    required this.icon,
    required this.activeIcon,
    required this.selected,
    required this.onTap,
  });

  final String semanticsId;
  final String label;
  final IconData icon;
  final IconData activeIcon;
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
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(XzRadius.md),
        child: SizedBox(
          height: 52,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.end,
            children: <Widget>[
              AnimatedContainer(
                duration: XzMotion.resolve(context, XzMotion.medium),
                curve: XzMotion.curve,
                width: 52,
                height: 30,
                decoration: BoxDecoration(
                  color: selected ? xzColors.primarySoft : Colors.transparent,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Icon(
                  selected ? activeIcon : icon,
                  size: 22,
                  color: selected ? colors.primary : colors.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                label,
                style: theme.textTheme.labelSmall?.copyWith(
                  color: selected ? colors.primary : colors.onSurfaceVariant,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DockAiFab extends StatelessWidget {
  const _DockAiFab({
    required this.semanticsId,
    required this.selected,
    required this.shadows,
    required this.onTap,
  });

  final String semanticsId;
  final bool selected;
  final List<BoxShadow> shadows;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colors = theme.colorScheme;

    return Semantics(
      identifier: semanticsId,
      button: true,
      selected: selected,
      container: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Container(
              width: 62,
              height: 62,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: colors.primaryContainer,
                border: Border.all(
                  color: selected ? colors.primary : colors.surface,
                  width: selected ? 3 : 4,
                ),
                boxShadow: shadows,
              ),
              child: Icon(
                Icons.auto_awesome_rounded,
                size: 26,
                color: colors.onPrimaryContainer,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              'AI私教',
              style: theme.textTheme.labelSmall?.copyWith(
                color: selected ? colors.primary : colors.onSurfaceVariant,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
