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
  late final Animation<double> _curve;
  String _focusedFeed = '';

  bool get _hasActiveFeed => ExploreFilterBar.feeds.contains(widget.activeFeed);

  @override
  void initState() {
    super.initState();
    _focusedFeed = _hasActiveFeed ? widget.activeFeed : '';
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 280),
      value: _hasActiveFeed ? 1.0 : 0.0,
    );
    _curve = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeOutCubic,
      reverseCurve: Curves.easeInCubic,
    );
  }

  @override
  void didUpdateWidget(covariant ExploreFilterBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.activeFeed != oldWidget.activeFeed) {
      if (_hasActiveFeed) {
        _focusedFeed = widget.activeFeed;
        _controller.forward();
      } else {
        _controller.reverse().then((_) {
          if (mounted && !_hasActiveFeed) {
            setState(() => _focusedFeed = '');
          }
        });
      }
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final currentFocus = _hasActiveFeed ? widget.activeFeed : _focusedFeed;

    return LayoutBuilder(
      builder: (context, constraints) {
        final viewportWidth = constraints.maxWidth;

        return ClipRect(
          child: SizedBox(
            width: viewportWidth,
            child: AnimatedBuilder(
              animation: _curve,
              builder: (context, _) {
                final t = _curve.value;
                final hiddenOpacity = (1.0 - t * 1.15).clamp(0.0, 1.0);
                final slideOutDx = viewportWidth * t;

                return SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  physics:
                      _hasActiveFeed
                          ? const NeverScrollableScrollPhysics()
                          : null,
                  child: Row(
                    children: [
                      for (final feed in ExploreFilterBar.feeds)
                        _buildFeedSlot(
                          context,
                          feed: feed,
                          isFocused: currentFocus == feed,
                          selectionProgress: currentFocus == feed ? t : 0.0,
                          slideDx:
                              currentFocus.isNotEmpty && currentFocus != feed
                                  ? slideOutDx
                                  : 0.0,
                          opacity:
                              currentFocus.isNotEmpty && currentFocus != feed
                                  ? hiddenOpacity
                                  : 1.0,
                          ignorePointer:
                              _hasActiveFeed && widget.activeFeed != feed,
                        ),
                      if (widget.extraLabels.isNotEmpty)
                        _wrapSlideFade(
                          slideDx: currentFocus.isNotEmpty ? slideOutDx : 0.0,
                          opacity:
                              currentFocus.isNotEmpty ? hiddenOpacity : 1.0,
                          ignorePointer: _hasActiveFeed,
                          child: Padding(
                            padding: const EdgeInsets.only(right: 8),
                            child: InkWell(
                              onTap: widget.onClearExtra,
                              borderRadius: BorderRadius.circular(18),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 8,
                                ),
                                decoration: BoxDecoration(
                                  color: scheme.primary.withValues(alpha: 0.12),
                                  borderRadius: BorderRadius.circular(18),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      widget.extraLabels.join(' · '),
                                      style: TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w600,
                                        color: scheme.primary,
                                      ),
                                    ),
                                    const SizedBox(width: 6),
                                    Icon(
                                      Icons.close_rounded,
                                      size: 15,
                                      color: scheme.primary,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                );
              },
            ),
          ),
        );
      },
    );
  }

  Widget _buildFeedSlot(
    BuildContext context, {
    required String feed,
    required bool isFocused,
    required double selectionProgress,
    required double slideDx,
    required double opacity,
    required bool ignorePointer,
  }) {
    final scheme = Theme.of(context).colorScheme;
    final bgColor = Color.lerp(
      scheme.surfaceContainerHighest.withValues(alpha: 0.48),
      scheme.primary,
      selectionProgress,
    );
    final fgColor = Color.lerp(
      scheme.onSurface,
      Colors.white,
      selectionProgress,
    );
    final showReset = _hasActiveFeed && widget.activeFeed == feed;

    return _wrapSlideFade(
      slideDx: slideDx,
      opacity: opacity,
      ignorePointer: ignorePointer,
      child: Padding(
        padding: const EdgeInsets.only(right: 8),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              decoration: BoxDecoration(
                color: bgColor,
                borderRadius: BorderRadius.circular(18),
              ),
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap:
                      showReset
                          ? widget.onResetFeed
                          : () => widget.onSelectFeed(feed),
                  borderRadius: BorderRadius.circular(18),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 8,
                    ),
                    child: Text(
                      feed,
                      maxLines: 1,
                      softWrap: false,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight:
                            selectionProgress > 0.5
                                ? FontWeight.w700
                                : FontWeight.w500,
                        color: fgColor,
                      ),
                    ),
                  ),
                ),
              ),
            ),
            if (isFocused)
              ClipRect(
                child: Align(
                  alignment: Alignment.centerLeft,
                  widthFactor: selectionProgress,
                  child: Opacity(
                    opacity: selectionProgress,
                    child: Padding(
                      padding: const EdgeInsets.only(left: 6),
                      child: Tooltip(
                        message: 'Reset filter',
                        child: Material(
                          color: scheme.surfaceContainerHighest.withValues(
                            alpha: 0.72,
                          ),
                          shape: const CircleBorder(),
                          child: InkWell(
                            customBorder: const CircleBorder(),
                            onTap: showReset ? widget.onResetFeed : null,
                            child: SizedBox(
                              width: 30,
                              height: 30,
                              child: Icon(
                                Icons.close_rounded,
                                size: 16,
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
          ],
        ),
      ),
    );
  }

  Widget _wrapSlideFade({
    required double slideDx,
    required double opacity,
    required bool ignorePointer,
    required Widget child,
  }) => IgnorePointer(
    ignoring: ignorePointer,
    child: Transform.translate(
      offset: Offset(slideDx, 0),
      child: Opacity(opacity: opacity, child: child),
    ),
  );
}
