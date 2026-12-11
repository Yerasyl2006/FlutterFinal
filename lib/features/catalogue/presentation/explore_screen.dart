import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/widgets/async_view.dart';
import '../../../core/widgets/event_card.dart';
import '../../../core/widgets/ui_actions.dart';
import '../../auth/presentation/auth_notifier.dart';
import '../../community/presentation/community_feed.dart';
import '../domain/catalogue_query.dart';
import 'catalogue_notifier.dart';

class ExploreScreen extends StatefulWidget {
  const ExploreScreen({super.key});
  @override
  State<ExploreScreen> createState() => _ExploreScreenState();
}

class _ExploreScreenState extends State<ExploreScreen> {
  final _search = TextEditingController();
  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => _screen(context);

  Widget _screen(BuildContext context) {
    final vm = context.watch<CatalogueNotifier>();
    final user = context.watch<AuthNotifier>().user;
    return Scaffold(
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: () async {
            await context.read<CatalogueNotifier>().load();
          },
          child: ListView(
            padding: const EdgeInsets.fromLTRB(22, 24, 22, 30),
            children: [
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 20,
                children: [
                  const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.north_east_rounded,
                        color: Color(0xFF6840E8),
                        size: 32,
                      ),
                      SizedBox(width: 8),
                      Text(
                        'qadam',
                        style: TextStyle(
                          fontSize: 28,
                          fontWeight: FontWeight.w900,
                          letterSpacing: -1,
                        ),
                      ),
                    ],
                  ),
                  TextButton.icon(
                    onPressed: _filters,
                    icon: const Icon(Icons.location_on_outlined, size: 17),
                    label: Text(
                      [
                            if (vm.query.city.isNotEmpty) vm.query.city,
                            if (vm.query.country.isNotEmpty) vm.query.country,
                          ].isEmpty
                          ? 'Everywhere'
                          : [
                            if (vm.query.city.isNotEmpty) vm.query.city,
                            if (vm.query.country.isNotEmpty) vm.query.country,
                          ].join(', '),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 28),
              Text(
                'Hey, ${user?.name.split(' ').first ?? 'there'}',
                style: const TextStyle(color: Color(0xFF7B8AA0)),
              ),
              const SizedBox(height: 8),
              Text(
                'Go where\nyou grow.',
                style: Theme.of(
                  context,
                ).textTheme.headlineLarge?.copyWith(fontSize: 40),
              ),
              const SizedBox(height: 12),
              const Text(
                'Discover experiences. Find your people.',
                style: TextStyle(color: Color(0xFF7B8AA0)),
              ),
              const SizedBox(height: 24),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _search,
                      onChanged:
                          (text) =>
                              context.read<CatalogueNotifier>().search(text),
                      decoration: const InputDecoration(
                        hintText: 'Events, topics, places…',
                        prefixIcon: Icon(Icons.search_rounded),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  IconButton.filled(
                    tooltip: 'Filter events',
                    onPressed: _filters,
                    icon: const Icon(Icons.tune_rounded),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    for (final feed in [
                      'For you',
                      'Popular',
                      'Upcoming',
                      'Nearby',
                    ])
                      Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ChoiceChip(
                          label: Text(feed),
                          selected: vm.query.feed == feed,
                          onSelected: (_) {
                            if (feed == 'Nearby' && vm.query.city.isEmpty) {
                              _filters();
                            } else {
                              context.read<CatalogueNotifier>().apply(
                                vm.query.copyWith(
                                  feed: feed,
                                  clearDate: feed != 'Upcoming',
                                ),
                              );
                            }
                          },
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 28),
              _heading('Made for your next step', 'THE DISCOVERY EDIT'),
              const SizedBox(height: 16),
              if (vm.stale)
                MaterialBanner(
                  content: Text(
                    'Offline · saved ${DateTime.now().difference(vm.savedAt ?? DateTime.now()).inMinutes} min ago',
                  ),
                  actions: [
                    TextButton(
                      onPressed:
                          vm.busy
                              ? null
                              : () => context.read<CatalogueNotifier>().load(),
                      child: const Text('Retry'),
                    ),
                  ],
                ),
              AsyncView(
                busy: vm.busy,
                error: vm.error,
                empty: vm.items.isEmpty,
                retry: () => context.read<CatalogueNotifier>().load(),
                emptyAction: _reset,
                emptyLabel: 'Clear filters',
                child: _catalogue(vm),
              ),
              const SizedBox(height: 32),
              _heading('Follow your curiosity', 'EXPLORE BY INTEREST'),
              const SizedBox(height: 14),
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
                      avatar: const Icon(Icons.north_east_rounded, size: 14),
                      label: Text(interest),
                      onPressed: () {
                        _search.text = interest;
                        context.read<CatalogueNotifier>().apply(
                          vm.query.copyWith(keyword: interest, category: ''),
                        );
                      },
                    ),
                ],
              ),
              const SizedBox(height: 32),
              _heading('Better, together', 'FROM THE COMMUNITY'),
              const SizedBox(height: 16),
              const CommunityFeed(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _heading(String title, String eyebrow) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        eyebrow,
        style: const TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w700,
          letterSpacing: 2,
          color: Color(0xFF7B8AA0),
        ),
      ),
      const SizedBox(height: 6),
      Text(title, style: Theme.of(context).textTheme.headlineSmall),
    ],
  );
  Widget _catalogue(CatalogueNotifier vm) => Column(
    children: [
      if (vm.items.isNotEmpty)
        SizedBox(
          height: 355 * MediaQuery.textScalerOf(context).scale(1),
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: vm.items.take(3).length,
            separatorBuilder: (_, index) => const SizedBox(width: 16),
            itemBuilder:
                (context, index) => SizedBox(
                  width: 290,
                  child: EventCard(event: vm.items[index], compact: true),
                ),
          ),
        ),
      const SizedBox(height: 24),
      Align(
        alignment: Alignment.centerLeft,
        child: Text(
          'All experiences',
          style: Theme.of(context).textTheme.titleLarge,
        ),
      ),
      const SizedBox(height: 16),
      LayoutBuilder(
        builder: (context, constraints) {
          if (constraints.maxWidth >= 600) {
            return Wrap(
              spacing: 16,
              runSpacing: 16,
              children: [
                for (final event in vm.items)
                  SizedBox(
                    width: (constraints.maxWidth - 16) / 2,
                    child: EventCard(event: event),
                  ),
              ],
            );
          }
          return Column(
            children: [
              for (final event in vm.items)
                Padding(
                  padding: const EdgeInsets.only(bottom: 16),
                  child: EventCard(event: event),
                ),
            ],
          );
        },
      ),
      if (vm.hasMore)
        OutlinedButton.icon(
          onPressed:
              vm.busy
                  ? null
                  : () => context.read<CatalogueNotifier>().load(more: true),
          icon:
              vm.busy
                  ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                  : const Icon(Icons.expand_more_rounded),
          label: Text(vm.busy ? 'Loading…' : 'Discover more'),
        ),
      if (vm.attribution != null)
        Padding(
          padding: const EdgeInsets.only(top: 12),
          child: TextButton(
            onPressed: () => openLink(context, 'https://www.kindredoo.com'),
            child: Text(
              vm.attribution ?? 'Powered by Kindred',
              style: const TextStyle(fontSize: 12),
            ),
          ),
        ),
    ],
  );
  void _reset() {
    _search.clear();
    context.read<CatalogueNotifier>().apply(const CatalogueQuery());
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
    final result = await showDialog<CatalogueQuery>(
      context: context,
      builder:
          (dialog) => StatefulBuilder(
            builder:
                (dialog, update) => AlertDialog(
                  title: const Text('Find your kind of event'),
                  content: SingleChildScrollView(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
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
                          const SizedBox(height: 16),
                        ],
                        TextField(
                          controller: city,
                          decoration: const InputDecoration(
                            labelText: 'City',
                            hintText: 'Almaty, Lagos, London…',
                          ),
                        ),
                        const SizedBox(height: 16),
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
                        SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          title: const Text('Upcoming first'),
                          value: upcoming,
                          onChanged: (v) => update(() => upcoming = v),
                        ),
                      ],
                    ),
                  ),
                  actions: [
                    TextButton(
                      onPressed:
                          () => Navigator.pop(dialog, const CatalogueQuery()),
                      child: const Text('Reset'),
                    ),
                    FilledButton(
                      onPressed:
                          () => Navigator.pop(
                            dialog,
                            CatalogueQuery(
                              keyword: _search.text,
                              country: country,
                              city: city.text.trim(),
                              category: category,
                              feed: upcoming ? 'Upcoming' : 'For you',
                              date: upcoming ? DateTime.now().toUtc() : null,
                            ),
                          ),
                      child: const Text('Apply filters'),
                    ),
                  ],
                ),
          ),
    );
    city.dispose();
    if (result != null && mounted) {
      if (result.keyword.isEmpty) _search.clear();
      context.read<CatalogueNotifier>().apply(result);
    }
  }
}
