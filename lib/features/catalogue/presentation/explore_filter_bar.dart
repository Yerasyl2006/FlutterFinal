import 'dart:ui';
import 'package:flutter/material.dart';

class ExploreFilterBar extends StatefulWidget {
  const ExploreFilterBar({
    super.key,
    required this.activeFeed,
    required this.onSelectFeed,
    required this.onResetFeed,
    this.extraLabels = const [],
    this.onClearExtra,
  });

  final String activeFeed;
  final ValueChanged<String> onSelectFeed;
  final VoidCallback onResetFeed;
  final List<String> extraLabels;
  final VoidCallback? onClearExtra;

  static const feeds = ['For you', 'Popular', 'Upcoming', 'Nearby'];

  @override
  State<ExploreFilterBar> createState() => _ExploreFilterBarState();
}

class _ExploreFilterBarState extends State<ExploreFilterBar>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _moveAnim;
  late final Animation<double> _exitAnim;
  late final Animation<double> _closeOpacity;
  late final Animation<double> _closeScale;
  String _focusedFeed = '';

  bool get _hasActiveFeed => ExploreFilterBar.feeds.contains(widget.activeFeed);

  @override
  void initState() {
    super.initState();
    _focusedFeed = _hasActiveFeed ? widget.activeFeed : '';
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 440),
      value: _hasActiveFeed ? 1.0 : 0.0,
    );
    _moveAnim = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.0, 0.50, curve: Curves.easeOutCubic),
      reverseCurve: const Interval(0.0, 0.55, curve: Curves.easeInOutCubic),
    );
    _exitAnim = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.22, 0.92, curve: Curves.easeInCubic),
      reverseCurve: const Interval(0.18, 0.88, curve: Curves.easeOutCubic),
    );
    _closeOpacity = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.46, 0.92, curve: Curves.easeOut),
      reverseCurve: const Interval(0.50, 1.0, curve: Curves.easeIn),
    );
    _closeScale = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.48, 1.0, curve: Curves.easeOutBack),
      reverseCurve: const Interval(0.50, 1.0, curve: Curves.easeIn),
    );
    _controller.addStatusListener((status) {
      if (status == AnimationStatus.dismissed && !_hasActiveFeed && mounted) {
        setState(() => _focusedFeed = '');
      }
    });
  }

  @override
  void didUpdateWidget(covariant ExploreFilterBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.activeFeed != oldWidget.activeFeed) {
      if (_hasActiveFeed) {
        _focusedFeed = widget.activeFeed;
        if (ExploreFilterBar.feeds.contains(oldWidget.activeFeed)) {
          _controller.forward(from: 0.0);
        } else {
          _controller.forward();
        }
      } else {
        _controller.reverse();
      }
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  double _measurePillWidth(
    BuildContext context,
    String label, {
    bool extra = false,
  }) {
    final textScaler = MediaQuery.textScalerOf(context);
    final painter = TextPainter(
      text: TextSpan(
        text: label,
        style: const TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w600,
          letterSpacing: 0,
        ),
      ),
      maxLines: 1,
      textDirection: TextDirection.ltr,
      textScaler: textScaler,
    )..layout();
    // 14px horizontal padding each side + 4px tolerance for medium->bold shift;
    // extra label pills include a close icon + gap.
    return painter.width + (extra ? 46.0 : 32.0);
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final currentFocus = _hasActiveFeed ? widget.activeFeed : _focusedFeed;
    final items = <({String label, bool isExtra})>[
      for (final f in ExploreFilterBar.feeds) (label: f, isExtra: false),
      for (final e in widget.extraLabels) (label: e, isExtra: true),
    ];

    const gap = 8.0;
    const height = 38.0;
    final widths = [
      for (final item in items)
        _measurePillWidth(context, item.label, extra: item.isExtra),
    ];
    final restX = <double>[];
    var cursor = 0.0;
    for (final w in widths) {
      restX.add(cursor);
      cursor += w + gap;
    }
    final totalRestWidth = restX.isEmpty ? 0.0 : (cursor - gap);
    final focusedIndex =
        currentFocus.isEmpty
            ? -1
            : items.indexWhere((i) => !i.isExtra && i.label == currentFocus);

    return LayoutBuilder(
      builder: (context, constraints) {
        final viewportWidth = constraints.maxWidth;
        final needsScaleDown = totalRestWidth > viewportWidth;
        final stackWidth = needsScaleDown ? totalRestWidth : viewportWidth;

        final animatedStack = SizedBox(
          width: stackWidth,
          height: height,
          child: AnimatedBuilder(
            animation: _controller,
            builder: (context, _) {
              final moveT = _moveAnim.value;
              final exitT = _exitAnim.value;
              final exitOpacity = (1.0 - exitT * 1.15).clamp(0.0, 1.0);
              final children = <Widget>[];

              // Paint non-selected filters first so the selected filter stays on top.
              for (var i = 0; i < items.length; i++) {
                if (i == focusedIndex) continue;
                final item = items[i];
                final exitTarget = stackWidth + 24.0 + i * 18.0;
                final left =
                    focusedIndex >= 0
                        ? (lerpDouble(restX[i], exitTarget, exitT) ?? restX[i])
                        : restX[i];
                final opacity = focusedIndex >= 0 ? exitOpacity : 1.0;

                children.add(
                  Positioned(
                    key: ValueKey(
                      item.isExtra
                          ? 'explore-filter-extra-${item.label}'
                          : 'explore-filter-${item.label}',
                    ),
                    left: left,
                    top: 1,
                    width: widths[i],
                    height: 36,
                    child: IgnorePointer(
                      ignoring: focusedIndex >= 0,
                      child: Opacity(
                        opacity: opacity,
                        child: _pill(
                          context,
                          scheme: scheme,
                          label: item.label,
                          isExtra: item.isExtra,
                          progress: 0.0,
                          onTap:
                              item.isExtra
                                  ? widget.onClearExtra
                                  : () => widget.onSelectFeed(item.label),
                        ),
                      ),
                    ),
                  ),
                );
              }

              if (focusedIndex >= 0) {
                final selectedItem = items[focusedIndex];
                final selectedWidth = widths[focusedIndex];
                final selectedLeft =
                    lerpDouble(restX[focusedIndex], 0.0, moveT) ?? 0.0;
                final showReset =
                    _hasActiveFeed && widget.activeFeed == selectedItem.label;

                children.add(
                  Positioned(
                    key: ValueKey('explore-filter-${selectedItem.label}'),
                    left: selectedLeft,
                    top: 1,
                    width: selectedWidth,
                    height: 36,
                    child: _pill(
                      context,
                      scheme: scheme,
                      label: selectedItem.label,
                      isExtra: false,
                      progress: moveT,
                      onTap:
                          showReset
                              ? widget.onResetFeed
                              : () => widget.onSelectFeed(selectedItem.label),
                    ),
                  ),
                );

                children.add(
                  Positioned(
                    key: const Key('explore-filter-reset'),
                    left: selectedLeft + selectedWidth + 8.0,
                    top: 3,
                    width: 32,
                    height: 32,
                    child: IgnorePointer(
                      ignoring: !showReset,
                      child: Opacity(
                        opacity: _closeOpacity.value.clamp(0.0, 1.0),
                        child: Transform.scale(
                          scale: _closeScale.value.clamp(0.0, 1.2),
                          child: Tooltip(
                            message: 'Reset filter',
                            child: Material(
                              color: scheme.surfaceContainerHighest.withValues(
                                alpha: 0.78,
                              ),
                              shape: const CircleBorder(),
                              child: InkWell(
                                customBorder: const CircleBorder(),
                                onTap: showReset ? widget.onResetFeed : null,
                                child: Center(
                                  child: Icon(
                                    Icons.close_rounded,
                                    size: 17,
                                    color: scheme.onSurface,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              }

              return Stack(clipBehavior: Clip.none, children: children);
            },
          ),
        );

        return ClipRect(
          child: SizedBox(
            width: viewportWidth,
            height: height,
            child:
                needsScaleDown
                    ? FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: animatedStack,
                    )
                    : animatedStack,
          ),
        );
      },
    );
  }

  Widget _pill(
    BuildContext context, {
    required ColorScheme scheme,
    required String label,
    required bool isExtra,
    required double progress,
    required VoidCallback? onTap,
  }) {
    final bgColor =
        isExtra
            ? scheme.primary.withValues(alpha: 0.12)
            : Color.lerp(
              scheme.surfaceContainerHighest.withValues(alpha: 0.48),
              scheme.primary,
              progress,
            );
    final fgColor =
        isExtra
            ? scheme.primary
            : Color.lerp(scheme.onSurface, Colors.white, progress);

    return Container(
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(18),
          child: Center(
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  label,
                  maxLines: 1,
                  softWrap: false,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight:
                        isExtra || progress > 0.5
                            ? FontWeight.w600
                            : FontWeight.w500,
                    color: fgColor,
                  ),
                ),
                if (isExtra) ...[
                  const SizedBox(width: 5),
                  Icon(Icons.close_rounded, size: 14, color: scheme.primary),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
