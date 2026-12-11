import 'package:flutter/material.dart';

class ExploreTopBar extends StatefulWidget {
  const ExploreTopBar({
    super.key,
    required this.locationLabel,
    required this.usingCurrentLocation,
    required this.controller,
    required this.onLocationTap,
    required this.onFilterTap,
    required this.onSearchChanged,
    required this.onClearSearch,
    this.hasExtraFilters = false,
  });

  final String locationLabel;
  final bool usingCurrentLocation;
  final TextEditingController controller;
  final VoidCallback onLocationTap;
  final VoidCallback onFilterTap;
  final ValueChanged<String> onSearchChanged;
  final VoidCallback onClearSearch;
  final bool hasExtraFilters;

  @override
  State<ExploreTopBar> createState() => _ExploreTopBarState();
}

class _ExploreTopBarState extends State<ExploreTopBar> {
  final _focusNode = FocusNode();
  bool _expanded = false;

  @override
  void initState() {
    super.initState();
    _expanded = widget.controller.text.isNotEmpty;
  }

  @override
  void dispose() {
    _focusNode.dispose();
    super.dispose();
  }

  void _openSearch() {
    setState(() => _expanded = true);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _focusNode.requestFocus();
    });
  }

  void _closeSearch() {
    _focusNode.unfocus();
    widget.onClearSearch();
    setState(() => _expanded = false);
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return LayoutBuilder(
      builder: (context, constraints) {
        final expandedWidth = (constraints.maxWidth - 48).clamp(
          160.0,
          constraints.maxWidth,
        );

        return SizedBox(
          height: 46,
          child: Row(
            children: [
              Expanded(
                child: AnimatedOpacity(
                  opacity: _expanded ? 0 : 1,
                  duration: const Duration(milliseconds: 180),
                  child: IgnorePointer(
                    ignoring: _expanded,
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: InkWell(
                        onTap: widget.onLocationTap,
                        borderRadius: BorderRadius.circular(14),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 4,
                            vertical: 6,
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                widget.usingCurrentLocation
                                    ? Icons.near_me_rounded
                                    : Icons.location_on_outlined,
                                size: 18,
                                color: scheme.primary,
                              ),
                              const SizedBox(width: 6),
                              Flexible(
                                child: Text(
                                  widget.locationLabel,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 2),
                              Icon(
                                Icons.keyboard_arrow_down_rounded,
                                size: 18,
                                color: scheme.onSurfaceVariant,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              AnimatedContainer(
                duration: const Duration(milliseconds: 260),
                curve: Curves.easeOutCubic,
                width: _expanded ? expandedWidth : 42,
                height: 40,
                decoration: BoxDecoration(
                  color:
                      _expanded
                          ? scheme.surface
                          : scheme.surfaceContainerHighest.withValues(
                            alpha: 0.45,
                          ),
                  borderRadius: BorderRadius.circular(20),
                ),
                child:
                    _expanded
                        ? TextField(
                          controller: widget.controller,
                          focusNode: _focusNode,
                          textInputAction: TextInputAction.search,
                          onChanged: widget.onSearchChanged,
                          onTapOutside: (_) {
                            if (widget.controller.text.isEmpty) {
                              _closeSearch();
                            } else {
                              _focusNode.unfocus();
                            }
                          },
                          style: const TextStyle(fontSize: 14),
                          decoration: InputDecoration(
                            hintText: 'Search events, cities…',
                            filled: false,
                            border: InputBorder.none,
                            enabledBorder: InputBorder.none,
                            focusedBorder: InputBorder.none,
                            isDense: true,
                            contentPadding: const EdgeInsets.symmetric(
                              vertical: 10,
                            ),
                            prefixIcon: Icon(
                              Icons.search_rounded,
                              size: 19,
                              color: scheme.primary,
                            ),
                            suffixIcon: IconButton(
                              tooltip: 'Close search',
                              visualDensity: VisualDensity.compact,
                              onPressed: _closeSearch,
                              icon: const Icon(Icons.close_rounded, size: 18),
                            ),
                          ),
                        )
                        : IconButton(
                          tooltip: 'Search',
                          padding: EdgeInsets.zero,
                          onPressed: _openSearch,
                          icon: Icon(
                            Icons.search_rounded,
                            size: 20,
                            color: scheme.onSurface,
                          ),
                        ),
              ),
              const SizedBox(width: 6),
              SizedBox(
                width: 40,
                height: 40,
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    IconButton(
                      tooltip: 'Filter events',
                      padding: EdgeInsets.zero,
                      style: IconButton.styleFrom(
                        backgroundColor:
                            widget.hasExtraFilters
                                ? scheme.primary.withValues(alpha: 0.14)
                                : scheme.surfaceContainerHighest.withValues(
                                  alpha: 0.45,
                                ),
                      ),
                      onPressed: widget.onFilterTap,
                      icon: Icon(
                        Icons.tune_rounded,
                        size: 19,
                        color:
                            widget.hasExtraFilters
                                ? scheme.primary
                                : scheme.onSurface,
                      ),
                    ),
                    if (widget.hasExtraFilters)
                      Positioned(
                        top: 6,
                        right: 6,
                        child: Container(
                          width: 7,
                          height: 7,
                          decoration: BoxDecoration(
                            color: scheme.primary,
                            shape: BoxShape.circle,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
