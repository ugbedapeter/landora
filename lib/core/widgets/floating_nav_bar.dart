import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../shared/extensions/context_extensions.dart';
import '../theme/app_dimensions.dart';
import 'count_badge.dart';
import 'motion.dart';

/// One tab in a [FloatingNavBar].
class FloatingNavItem {
  const FloatingNavItem({
    required this.label,
    required this.icon,
    required this.selectedIcon,
    this.badgeCount = 0,
  });

  final String label;
  final IconData icon;
  final IconData selectedIcon;

  /// Shown as a small count on the icon when above zero.
  final int badgeCount;
}

/// Phone bottom navigation as a floating, rounded bar inset from the screen
/// edges, with a highlight that glides to the selected tab.
///
/// Use as a [Scaffold.bottomNavigationBar]; it adds its own safe-area and
/// edge margins.
class FloatingNavBar extends StatelessWidget {
  const FloatingNavBar({
    super.key,
    required this.items,
    required this.selectedIndex,
    required this.onSelected,
  });

  final List<FloatingNavItem> items;

  /// Index of the highlighted tab, or -1 for none.
  final int selectedIndex;
  final ValueChanged<int> onSelected;

  static const double height = 68;
  static const double _pillWidth = 52;
  static const double _pillHeight = 32;

  @override
  Widget build(BuildContext context) {
    final still = reduceMotion(context);
    return SafeArea(
      top: false,
      minimum: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 6, 14, 0),
        child: Container(
          height: height,
          decoration: BoxDecoration(
            color: context.colors.surface,
            borderRadius: BorderRadius.circular(26),
            border: Border.all(color: context.tokens.border),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF101814)
                    .withValues(alpha: context.isDark ? 0.4 : 0.1),
                blurRadius: 30,
                offset: const Offset(0, 12),
              ),
              const BoxShadow(
                color: Color(0x0A101814),
                blurRadius: 6,
                offset: Offset(0, 2),
              ),
            ],
          ),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final itemWidth = constraints.maxWidth / items.length;
              final hasSelection =
                  selectedIndex >= 0 && selectedIndex < items.length;
              return Stack(
                children: [
                  AnimatedPositioned(
                    duration: still
                        ? Duration.zero
                        : const Duration(milliseconds: 420),
                    curve: Curves.easeOutBack,
                    left:
                        (hasSelection ? selectedIndex : 0) * itemWidth +
                        (itemWidth - _pillWidth) / 2,
                    top: 9,
                    width: _pillWidth,
                    height: _pillHeight,
                    child: AnimatedOpacity(
                      duration: AppDurations.medium,
                      opacity: hasSelection ? 1 : 0,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: context.tokens.subtleSurface,
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                    ),
                  ),
                  Row(
                    children: [
                      for (var i = 0; i < items.length; i++)
                        Expanded(
                          child: _NavButton(
                            item: items[i],
                            selected: i == selectedIndex,
                            onTap: () {
                              // A light tick, as native tab bars give.
                              HapticFeedback.selectionClick();
                              onSelected(i);
                            },
                          ),
                        ),
                    ],
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class _NavButton extends StatelessWidget {
  const _NavButton({
    required this.item,
    required this.selected,
    required this.onTap,
  });

  final FloatingNavItem item;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = selected
        ? context.colors.primary
        : context.tokens.textSecondary;
    Widget icon = AnimatedSwitcher(
      duration: AppDurations.medium,
      transitionBuilder: (child, a) => ScaleTransition(scale: a, child: child),
      child: Icon(
        selected ? item.selectedIcon : item.icon,
        key: ValueKey(selected),
        size: 22,
        color: color,
      ),
    );
    icon = CountBadge(count: item.badgeCount, child: icon);
    return Semantics(
      button: true,
      selected: selected,
      label: item.badgeCount > 0
          ? '${item.label}, ${item.badgeCount} new'
          : item.label,
      excludeSemantics: true,
      child: PressScale(
        scale: 0.9,
        child: InkResponse(
          onTap: onTap,
          radius: 32,
          highlightShape: BoxShape.circle,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              SizedBox(height: 32, child: Center(child: icon)),
              const SizedBox(height: 3),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: AnimatedDefaultTextStyle(
                  duration: AppDurations.medium,
                  style: context.text.labelSmall!.copyWith(
                    color: color,
                    letterSpacing: 0.1,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  ),
                  child: Text(item.label, maxLines: 1),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
