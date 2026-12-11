import 'dart:ui';
import 'package:flutter/material.dart';

class GlassTabBar extends StatelessWidget {
  const GlassTabBar({
    super.key,
    required this.selectedIndex,
    required this.onSelect,
    this.darkSurface = false,
  });

  final int selectedIndex;
  final ValueChanged<int> onSelect;
  final bool darkSurface;

  static const _items = [
    (
      label: 'Create',
      icon: Icons.add_box_outlined,
      activeIcon: Icons.add_box_rounded,
    ),
    (
      label: 'Explore',
      icon: Icons.explore_outlined,
      activeIcon: Icons.explore_rounded,
    ),
    (
      label: 'Reels',
      icon: Icons.play_circle_outline_rounded,
      activeIcon: Icons.play_circle_rounded,
    ),
    (
      label: 'Profile',
      icon: Icons.person_outline_rounded,
      activeIcon: Icons.person_rounded,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.viewInsetsOf(context).bottom > 0) {
      return const SizedBox.shrink();
    }
    final scheme = Theme.of(context).colorScheme;
    final dark = darkSurface || Theme.of(context).brightness == Brightness.dark;
    final fillColor =
        darkSurface
            ? const Color(0xFF14182B).withValues(alpha: 0.54)
            : dark
            ? const Color(0xFF161A2E).withValues(alpha: 0.74)
            : Colors.white.withValues(alpha: 0.74);
    final borderColor =
        darkSurface
            ? Colors.white.withValues(alpha: 0.16)
            : dark
            ? Colors.white.withValues(alpha: 0.12)
            : scheme.outlineVariant.withValues(alpha: 0.45);
    final activeColor = darkSurface ? Colors.white : scheme.primary;
    final inactiveColor =
        darkSurface
            ? Colors.white.withValues(alpha: 0.72)
            : scheme.onSurfaceVariant;
    final pillColor =
        darkSurface
            ? Colors.white.withValues(alpha: 0.16)
            : scheme.primary.withValues(alpha: 0.11);

    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(28),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
            child: Container(
              height: 62,
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
              decoration: BoxDecoration(
                color: fillColor,
                borderRadius: BorderRadius.circular(28),
                border: Border.all(color: borderColor, width: 0.8),
              ),
              child: Row(
                children: [
                  for (var i = 0; i < _items.length; i++)
                    Expanded(
                      child: _GlassTabItem(
                        label: _items[i].label,
                        icon:
                            selectedIndex == i
                                ? _items[i].activeIcon
                                : _items[i].icon,
                        selected: selectedIndex == i,
                        activeColor: activeColor,
                        inactiveColor: inactiveColor,
                        pillColor: pillColor,
                        onTap: () => onSelect(i),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _GlassTabItem extends StatelessWidget {
  const _GlassTabItem({
    required this.label,
    required this.icon,
    required this.selected,
    required this.activeColor,
    required this.inactiveColor,
    required this.pillColor,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final Color activeColor;
  final Color inactiveColor;
  final Color pillColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => GestureDetector(
    behavior: HitTestBehavior.opaque,
    onTap: onTap,
    child: AnimatedContainer(
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOutCubic,
      decoration: BoxDecoration(
        color: selected ? pillColor : Colors.transparent,
        borderRadius: BorderRadius.circular(22),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          AnimatedScale(
            scale: selected ? 1.12 : 0.96,
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOutCubic,
            child: Icon(
              icon,
              size: 21,
              color: selected ? activeColor : inactiveColor,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 10.5,
              fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
              color: selected ? activeColor : inactiveColor,
            ),
          ),
        ],
      ),
    ),
  );
}
