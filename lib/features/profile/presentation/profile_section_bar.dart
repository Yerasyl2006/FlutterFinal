import 'package:flutter/material.dart';

class ProfileSectionBar extends StatelessWidget {
  const ProfileSectionBar({
    super.key,
    required this.selectedIndex,
    required this.onSelect,
  });

  final int selectedIndex;
  final ValueChanged<int> onSelect;

  static const _tabs = [
    (
      label: 'My Events',
      tooltip: 'My Events',
      icon: Icons.event_note_outlined,
      activeIcon: Icons.event_note_rounded,
    ),
    (
      label: 'Saved',
      tooltip: 'Saved',
      icon: Icons.bookmark_border_rounded,
      activeIcon: Icons.bookmark_rounded,
    ),
    (
      label: 'Likes',
      tooltip: 'Likes',
      icon: Icons.favorite_border_rounded,
      activeIcon: Icons.favorite_rounded,
    ),
    (
      label: 'Archived',
      tooltip: 'Archived',
      icon: Icons.inventory_2_outlined,
      activeIcon: Icons.inventory_2_rounded,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final activeColor = scheme.primary;
    final mutedColor = scheme.onSurfaceVariant.withValues(alpha: 0.65);

    return LayoutBuilder(
      builder: (context, constraints) {
        final slotWidth = constraints.maxWidth / _tabs.length;
        final indicatorWidth = (slotWidth * 0.36).clamp(18.0, 26.0);
        final indicatorLeft =
            slotWidth * selectedIndex + (slotWidth - indicatorWidth) / 2;

        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              height: 44,
              child: Stack(
                children: [
                  Row(
                    children: [
                      for (var i = 0; i < _tabs.length; i++)
                        SizedBox(
                          width: slotWidth,
                          height: 44,
                          child: _ProfileNavIcon(
                            tooltip: _tabs[i].tooltip,
                            icon:
                                selectedIndex == i
                                    ? _tabs[i].activeIcon
                                    : _tabs[i].icon,
                            selected: selectedIndex == i,
                            neighbor: (i - selectedIndex).abs() == 1,
                            activeColor: activeColor,
                            mutedColor: mutedColor,
                            onTap: () => onSelect(i),
                          ),
                        ),
                    ],
                  ),
                  AnimatedPositioned(
                    duration: const Duration(milliseconds: 260),
                    curve: Curves.easeOutCubic,
                    left: indicatorLeft,
                    bottom: 0,
                    width: indicatorWidth,
                    height: 2.5,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: activeColor,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 6),
            SizedBox(
              height: 20,
              child: Stack(
                children: [
                  AnimatedPositioned(
                    duration: const Duration(milliseconds: 260),
                    curve: Curves.easeOutCubic,
                    left: slotWidth * selectedIndex,
                    width: slotWidth,
                    top: 0,
                    bottom: 0,
                    child: Center(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: AnimatedSwitcher(
                          duration: const Duration(milliseconds: 200),
                          switchInCurve: Curves.easeOut,
                          switchOutCurve: Curves.easeIn,
                          transitionBuilder:
                              (child, animation) => FadeTransition(
                                opacity: animation,
                                child: child,
                              ),
                          child: Text(
                            _tabs[selectedIndex].label,
                            key: ValueKey(_tabs[selectedIndex].label),
                            textAlign: TextAlign.center,
                            maxLines: 1,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.1,
                              color: activeColor,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}

class _ProfileNavIcon extends StatelessWidget {
  const _ProfileNavIcon({
    required this.tooltip,
    required this.icon,
    required this.selected,
    required this.neighbor,
    required this.activeColor,
    required this.mutedColor,
    required this.onTap,
  });

  final String tooltip;
  final IconData icon;
  final bool selected;
  final bool neighbor;
  final Color activeColor;
  final Color mutedColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scale = selected ? 1.16 : (neighbor ? 0.88 : 0.94);
    return Tooltip(
      message: tooltip,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        splashColor: activeColor.withValues(alpha: 0.08),
        highlightColor: Colors.transparent,
        child: Center(
          child: AnimatedScale(
            scale: scale,
            duration: const Duration(milliseconds: 240),
            curve: Curves.easeOutCubic,
            child: Icon(
              icon,
              size: 22,
              color: selected ? activeColor : mutedColor,
            ),
          ),
        ),
      ),
    );
  }
}
