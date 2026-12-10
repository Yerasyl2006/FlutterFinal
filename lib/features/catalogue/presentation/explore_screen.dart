import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/widgets/async_view.dart';
import '../../../core/widgets/event_card.dart';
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
                      vm.query.city.isEmpty ? 'Everywhere' : vm.query.city,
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
                                vm.query.copyWith(feed: feed),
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
        OutlinedButton(
          onPressed:
              vm.busy
                  ? null
                  : () => context.read<CatalogueNotifier>().load(more: true),
          child: Text(vm.busy ? 'Loading…' : 'Discover more'),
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
    var category = vm.query.category;
    var upcoming = vm.query.feed == 'Upcoming';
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
                        TextField(
                          controller: city,
                          decoration: const InputDecoration(
                            labelText: 'City',
                            hintText: 'Almaty, Astana, London…',
                          ),
                        ),
                        const SizedBox(height: 16),
                        DropdownButtonFormField<String>(
                          value:
                              [
                                    '',
                                    'Hackathon',
                                    'Conference',
                                    'Workshop',
                                    'Meetup',
                                    'Lecture',
                                    'Other',
                                  ].contains(category)
                                  ? category
                                  : '',
                          isExpanded: true,
                          decoration: const InputDecoration(
                            labelText: 'Category',
                          ),
                          items: [
                            for (final value in [
                              '',
                              'Hackathon',
                              'Conference',
                              'Workshop',
                              'Meetup',
                              'Lecture',
                              'Other',
                            ])
                              DropdownMenuItem(
                                value: value,
                                child: Text(
                                  value.isEmpty ? 'All categories' : value,
                                ),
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
