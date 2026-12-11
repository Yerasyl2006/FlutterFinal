import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/widgets/async_view.dart';
import '../../../core/widgets/event_card.dart';
import '../../../core/widgets/ui_actions.dart';
import '../../community/presentation/community_feed.dart';
import '../domain/catalogue_query.dart';
import 'catalogue_notifier.dart';
import 'explore_filter_bar.dart';
import 'explore_location_sheet.dart';
import 'explore_top_bar.dart';

class ExploreScreen extends StatefulWidget {
  const ExploreScreen({super.key});
  @override
  State<ExploreScreen> createState() => _ExploreScreenState();
}

class _ExploreScreenState extends State<ExploreScreen> {
  final _search = TextEditingController();
  final _scrollController = ScrollController();
  bool _usingCurrentLocation = false;

  @override
  void dispose() {
    _search.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<CatalogueNotifier>();
    final locationParts = [
      if (vm.query.city.isNotEmpty) vm.query.city,
      if (vm.query.country.isNotEmpty) vm.query.country,
    ];
    final locationLabel =
        locationParts.isEmpty ? 'Everywhere' : locationParts.join(', ');
    final extraLabels = [if (vm.query.category.isNotEmpty) vm.query.category];
    final bottomInset = MediaQuery.paddingOf(context).bottom;

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: RefreshIndicator(
          onRefresh: () => context.read<CatalogueNotifier>().load(),
          child: LayoutBuilder(
            builder: (context, viewport) {
              const horizontalPadding = 12.0;
              final contentWidth = viewport.maxWidth - (horizontalPadding * 2);

              return ListView(
                controller: _scrollController,
                padding: EdgeInsets.fromLTRB(
                  horizontalPadding,
                  8,
                  horizontalPadding,
                  bottomInset + 104,
                ),
                children: [
                  ExploreTopBar(
                    locationLabel: locationLabel,
                    usingCurrentLocation: _usingCurrentLocation,
                    controller: _search,
                    hasExtraFilters:
                        vm.query.category.isNotEmpty ||
                        vm.query.country.isNotEmpty ||
                        vm.query.city.isNotEmpty,
                    onLocationTap: _openLocationSheet,
                    onFilterTap: _filters,
                    onSearchChanged:
                        (text) =>
                            context.read<CatalogueNotifier>().search(text),
                    onClearSearch: () {
                      _search.clear();
                      context.read<CatalogueNotifier>().apply(
                        vm.query.copyWith(keyword: ''),
                      );
                    },
                  ),
                  const SizedBox(height: 12),
                  ExploreFilterBar(
                    activeFeed: vm.query.feed,
                    extraLabels: extraLabels,
                    onSelectFeed: (feed) {
                      if (feed == 'Nearby' && vm.query.city.isEmpty) {
                        _openLocationSheet();
                      } else {
                        context.read<CatalogueNotifier>().apply(
                          vm.query.copyWith(
                            feed: feed,
                            clearDate: feed != 'Upcoming',
                          ),
                        );
                      }
                    },
                    onResetFeed:
                        () => context.read<CatalogueNotifier>().apply(
                          vm.query.copyWith(feed: '', clearDate: true),
                        ),
                    onClearExtra:
                        () => context.read<CatalogueNotifier>().apply(
                          vm.query.copyWith(category: ''),
                        ),
                  ),
                  const SizedBox(height: 8),
                  SizedBox(
                    height: 2,
                    child:
                        vm.busy && vm.items.isNotEmpty
                            ? const LinearProgressIndicator(minHeight: 2)
                            : null,
                  ),
                  const SizedBox(height: 10),
                  if (vm.stale)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 14),
                      child: MaterialBanner(
                        content: Text(
                          'Offline · saved ${DateTime.now().difference(vm.savedAt ?? DateTime.now()).inMinutes} min ago',
                        ),
                        actions: [
                          TextButton(
                            onPressed:
                                vm.busy
                                    ? null
                                    : () =>
                                        context
                                            .read<CatalogueNotifier>()
                                            .load(),
                            child: const Text('Retry'),
                          ),
                        ],
                      ),
                    ),
                  AsyncView(
                    busy: vm.busy,
                    error: vm.error,
                    empty: vm.items.isEmpty,
                    retry: () => context.read<CatalogueNotifier>().load(),
                    emptyAction: _reset,
                    emptyLabel: 'Clear filters',
                    child: _catalogue(vm, contentWidth),
                  ),
                  const SizedBox(height: 28),
                  Text(
                    'Explore by topic',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final interest in [
                        'Technology',
                        'Design',
                        'Business',
                        'Art',
                        'Programming',
                        'Education',
                      ])
                        ActionChip(
                          label: Text(interest),
                          onPressed: () {
                            _search.text = interest;
                            context.read<CatalogueNotifier>().apply(
                              vm.query.copyWith(
                                keyword: interest,
                                category: '',
                              ),
                            );
                          },
                        ),
                    ],
                  ),
                  const SizedBox(height: 28),
                  Text(
                    'Community',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 12),
                  const CommunityFeed(),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _catalogue(CatalogueNotifier vm, double contentWidth) {
    final cardWidth = (contentWidth * 0.86).clamp(250.0, 360.0);
    final textScale = MediaQuery.textScalerOf(context).scale(1).clamp(1.0, 2.0);
    final featuredHeight = 308.0 + (textScale - 1.0) * 124.0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (vm.items.isNotEmpty) ...[
          Text('Featured', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 12),
          SizedBox(
            height: featuredHeight,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: vm.items.take(3).length,
              separatorBuilder: (_, _) => const SizedBox(width: 12),
              itemBuilder:
                  (context, index) => SizedBox(
                    width: cardWidth,
                    child: EventCard(event: vm.items[index], compact: true),
                  ),
            ),
          ),
          const SizedBox(height: 22),
        ],
        Text('All events', style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 12),
        if (contentWidth >= 600)
          Wrap(
            spacing: 14,
            runSpacing: 14,
            children: [
              for (final event in vm.items)
                SizedBox(
                  width: (contentWidth - 14) / 2,
                  child: EventCard(event: event),
                ),
            ],
          )
        else
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final event in vm.items)
                Padding(
                  padding: const EdgeInsets.only(bottom: 14),
                  child: SizedBox(
                    width: contentWidth,
                    child: EventCard(event: event),
                  ),
                ),
            ],
          ),
        if (vm.hasMore)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: OutlinedButton.icon(
              onPressed:
                  vm.busy
                      ? null
                      : () =>
                          context.read<CatalogueNotifier>().load(more: true),
              icon:
                  vm.busy
                      ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                      : const Icon(Icons.expand_more_rounded),
              label: Text(vm.busy ? 'Loading…' : 'Show more'),
            ),
          ),
        if (vm.attribution != null)
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton(
              style: TextButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
              ),
              onPressed: () => openLink(context, 'https://www.kindredoo.com'),
              child: Text(
                vm.attribution ?? 'Powered by Kindred',
                style: TextStyle(
                  fontSize: 12,
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
            ),
          ),
      ],
    );
  }

  void _reset() {
    _search.clear();
    setState(() => _usingCurrentLocation = false);
    context.read<CatalogueNotifier>().apply(const CatalogueQuery());
  }

  Future<void> _openLocationSheet() async {
    final vm = context.read<CatalogueNotifier>();
    final selection = await showExploreLocationSheet(
      context,
      currentCity: vm.query.city,
      currentCountry: vm.query.country,
      countries: vm.countries,
    );
    if (selection == null || !mounted) return;
    setState(() => _usingCurrentLocation = selection.usingCurrentLocation);
    context.read<CatalogueNotifier>().apply(
      vm.query.copyWith(
        city: selection.city,
        country: selection.country,
        feed:
            selection.city.isNotEmpty && vm.query.feed == 'Nearby'
                ? 'Nearby'
                : vm.query.feed,
      ),
    );
  }

  Future<void> _filters() async {
    final vm = context.read<CatalogueNotifier>();
    final city = TextEditingController(text: vm.query.city);
    var country = vm.query.country;
    var category = vm.query.category;
    var upcoming = vm.query.feed == 'Upcoming';
    final categoryItems =
        vm.categories.isNotEmpty
            ? vm.categories.map((c) => (c.slug, c.label)).toList()
            : const [
              ('hackathon', 'Hackathon'),
              ('conference', 'Conference'),
              ('workshop', 'Workshop'),
              ('meetup', 'Meetup'),
              ('festival', 'Festivals'),
            ];
    final countryItems = vm.countries.isNotEmpty ? vm.countries : const [];
    final result = await showModalBottomSheet<CatalogueQuery>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder:
          (sheet) => StatefulBuilder(
            builder:
                (sheet, update) => Padding(
                  padding: EdgeInsets.fromLTRB(
                    20,
                    4,
                    20,
                    MediaQuery.viewInsetsOf(sheet).bottom + 24,
                  ),
                  child: SingleChildScrollView(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          'Filter events',
                          style: Theme.of(sheet).textTheme.titleLarge,
                        ),
                        const SizedBox(height: 16),
                        if (countryItems.isNotEmpty) ...[
                          DropdownButtonFormField<String>(
                            // Keep Flutter 3.29 compatibility (initialValue added in 3.33).
                            // ignore: deprecated_member_use
                            value:
                                countryItems.any((c) => c.code == country)
                                    ? country
                                    : '',
                            isExpanded: true,
                            decoration: const InputDecoration(
                              labelText: 'Country',
                            ),
                            items: [
                              const DropdownMenuItem(
                                value: '',
                                child: Text('All countries'),
                              ),
                              for (final item in countryItems)
                                DropdownMenuItem(
                                  value: item.code,
                                  child: Text('${item.name} (${item.code})'),
                                ),
                            ],
                            onChanged: (s) => update(() => country = s ?? ''),
                          ),
                          const SizedBox(height: 14),
                        ],
                        TextField(
                          controller: city,
                          decoration: const InputDecoration(
                            labelText: 'City',
                            hintText: 'Almaty, Lagos, London…',
                          ),
                        ),
                        const SizedBox(height: 14),
                        DropdownButtonFormField<String>(
                          // Keep Flutter 3.29 compatibility (initialValue added in 3.33).
                          // ignore: deprecated_member_use
                          value:
                              categoryItems.any((c) => c.$1 == category)
                                  ? category
                                  : '',
                          isExpanded: true,
                          decoration: const InputDecoration(
                            labelText: 'Category',
                          ),
                          items: [
                            const DropdownMenuItem(
                              value: '',
                              child: Text('All categories'),
                            ),
                            for (final item in categoryItems)
                              DropdownMenuItem(
                                value: item.$1,
                                child: Text(item.$2),
                              ),
                          ],
                          onChanged: (s) => update(() => category = s ?? ''),
                        ),
                        const SizedBox(height: 6),
                        SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          title: const Text('Upcoming first'),
                          value: upcoming,
                          onChanged: (v) => update(() => upcoming = v),
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: OutlinedButton(
                                onPressed:
                                    () => Navigator.pop(
                                      sheet,
                                      const CatalogueQuery(),
                                    ),
                                child: const Text('Reset'),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: FilledButton(
                                onPressed:
                                    () => Navigator.pop(
                                      sheet,
                                      CatalogueQuery(
                                        keyword: _search.text,
                                        country: country,
                                        city: city.text.trim(),
                                        category: category,
                                        feed: upcoming ? 'Upcoming' : '',
                                        date:
                                            upcoming
                                                ? DateTime.now().toUtc()
                                                : null,
                                      ),
                                    ),
                                child: const Text('Apply'),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
          ),
    );
    city.dispose();
    if (result != null && mounted) {
      if (result.keyword.isEmpty) _search.clear();
      setState(() => _usingCurrentLocation = false);
      context.read<CatalogueNotifier>().apply(result);
    }
  }
}
