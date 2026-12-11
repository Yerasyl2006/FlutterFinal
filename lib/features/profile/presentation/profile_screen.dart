import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/navigation/routes.dart';
import '../../../core/widgets/async_view.dart';
import '../../../core/widgets/event_card.dart';
import '../../../core/widgets/ui_actions.dart';
import '../../auth/presentation/auth_notifier.dart';
import '../../catalogue/domain/event.dart';
import '../../create_event/presentation/create_event_screen.dart';
import '../../favorites/presentation/favorites_notifier.dart';
import '../../my_events/presentation/events_notifier.dart';
import '../../registration/presentation/registration_notifier.dart';
import '../../registration/presentation/ticket_screen.dart';
import '../../settings/presentation/settings_screen.dart';
import 'profile_header_delegate.dart';
import 'profile_section_bar.dart';
import 'saved_count.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});
  @override
  State<ProfileScreen> createState() => ProfileScreenState();
}

class ProfileScreenState extends State<ProfileScreen> {
  final _scrollController = ScrollController();
  int _section = 0;

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void showMyEvents() {
    if (mounted) {
      setState(() => _section = 0);
    }
  }

  void _openSettings() {
    Navigator.push(
      context,
      MaterialPageRoute<void>(
        settings: const RouteSettings(name: Routes.settings),
        builder: (_) => const SettingsScreen(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthNotifier>();
    final events = context.watch<EventsNotifier>();
    final favorites = context.watch<FavoritesNotifier>();
    final registrations = context.watch<RegistrationNotifier>();
    final user = auth.user;
    final padding = MediaQuery.paddingOf(context);
    final theme = Theme.of(context);

    return Scaffold(
      body: RefreshIndicator(
        onRefresh: () async {
          await context.read<EventsNotifier>().load();
          if (!context.mounted) return;
          await context.read<FavoritesNotifier>().load();
        },
        child: CustomScrollView(
          controller: _scrollController,
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            SliverPersistentHeader(
              pinned: true,
              delegate: ProfileHeaderDelegate(
                user: user,
                topPadding: padding.top,
                scheme: theme.colorScheme,
                scaffoldColor: theme.scaffoldBackgroundColor,
                onOpenSettings: _openSettings,
              ),
            ),
            SliverPadding(
              padding: EdgeInsets.fromLTRB(16, 12, 16, padding.bottom + 104),
              sliver: SliverToBoxAdapter(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        vertical: 14,
                        horizontal: 12,
                      ),
                      decoration: BoxDecoration(
                        color: theme.colorScheme.surface,
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceAround,
                        children: [
                          _stat(
                            '${events.items.where((e) => !e.archived).length}',
                            'Created',
                          ),
                          const SavedCount(),
                          _stat('${registrations.items.length}', 'Joined'),
                        ],
                      ),
                    ),
                    const SizedBox(height: 18),
                    ProfileSectionBar(
                      selectedIndex: _section,
                      onSelect: (index) => setState(() => _section = index),
                    ),
                    const SizedBox(height: 14),
                    _eventList(events, favorites),
                    const SizedBox(height: 24),
                    Text(
                      'Your tickets & event groups',
                      style: theme.textTheme.titleLarge,
                    ),
                    const SizedBox(height: 10),
                    if (registrations.items.isEmpty)
                      const Padding(
                        padding: EdgeInsets.all(14),
                        child: Text(
                          'Join an event to find your ticket and meet the group.',
                        ),
                      ),
                    for (final ticket in registrations.items)
                      ListTile(
                        leading: const Icon(Icons.qr_code_rounded),
                        title: Text(ticket.eventId),
                        subtitle: const Text('Open ticket and group chat'),
                        trailing: const Icon(Icons.chevron_right_rounded),
                        onTap: () async {
                          try {
                            final event =
                                events.items
                                    .where((e) => e.id == ticket.eventId)
                                    .firstOrNull ??
                                await resolveEventById(context, ticket.eventId);
                            if (context.mounted) {
                              await Navigator.push(
                                context,
                                MaterialPageRoute<void>(
                                  settings: const RouteSettings(
                                    name: Routes.ticket,
                                  ),
                                  builder:
                                      (_) => TicketScreen(
                                        event: event,
                                        registration: ticket,
                                      ),
                                ),
                              );
                            }
                          } catch (error) {
                            if (context.mounted) {
                              ScaffoldMessenger.of(
                                context,
                              ).showSnackBar(SnackBar(content: Text('$error')));
                            }
                          }
                        },
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _eventList(EventsNotifier events, FavoritesNotifier favorites) {
    final own = _section == 0 || _section == 3;
    final items =
        own
            ? events.items.where((e) => e.archived == (_section == 3)).toList()
            : _section == 1
            ? favorites.saved
            : favorites.liked;
    return AsyncView(
      busy: own ? events.busy : favorites.busy,
      error: own ? events.error : favorites.error,
      empty: items.isEmpty,
      retry: () {
        if (own) {
          context.read<EventsNotifier>().load();
        } else {
          context.read<FavoritesNotifier>().load();
        }
      },
      emptyTitle:
          _section == 3 ? 'Nothing in the archive' : 'Make this space yours',
      emptyText:
          own
              ? 'Your events will appear here once you create one.'
              : 'Discover an event and give it a little love.',
      emptyLabel: 'Refresh',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final event in items)
            Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  EventCard(event: event, compact: true),
                  if (own) _management(event, events),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _management(Event event, EventsNotifier vm) => Padding(
    padding: const EdgeInsets.only(top: 8),
    child: Wrap(
      spacing: 8,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Chip(label: Text(event.status, style: const TextStyle(fontSize: 11))),
        TextButton.icon(
          onPressed:
              vm.busy
                  ? null
                  : () async {
                    final saved = await Navigator.push<Event>(
                      context,
                      MaterialPageRoute(
                        settings: const RouteSettings(name: Routes.edit),
                        builder: (_) => CreateEventScreen(event: event),
                      ),
                    );
                    if (saved != null && mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Event updated.')),
                      );
                    }
                  },
          icon: const Icon(Icons.edit_outlined, size: 17),
          label: const Text('Edit'),
        ),
        TextButton.icon(
          onPressed:
              vm.busy
                  ? null
                  : () async {
                    if (!await confirm(
                          context,
                          event.archived ? 'Restore event?' : 'Archive event?',
                          event.archived
                              ? 'Move this event back to My Events.'
                              : 'Hide this event without deleting its data.',
                          action: event.archived ? 'Restore' : 'Archive',
                        ) ||
                        !mounted) {
                      return;
                    }
                    final state = context.read<EventsNotifier>();
                    await state.archive(event);
                    if (mounted) showFailure(context, state.error);
                  },
          icon:
              vm.busy
                  ? const SizedBox(
                    width: 14,
                    height: 14,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                  : Icon(
                    event.archived
                        ? Icons.unarchive_outlined
                        : Icons.archive_outlined,
                    size: 17,
                  ),
          label: Text(event.archived ? 'Restore' : 'Archive'),
        ),
        TextButton.icon(
          onPressed:
              vm.busy
                  ? null
                  : () async {
                    if (!await confirm(
                          context,
                          'Delete event permanently?',
                          'This cannot be undone.',
                        ) ||
                        !mounted) {
                      return;
                    }
                    final state = context.read<EventsNotifier>();
                    await state.delete(event);
                    if (mounted) showFailure(context, state.error);
                  },
          icon:
              vm.busy
                  ? const SizedBox(
                    width: 14,
                    height: 14,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                  : Icon(
                    Icons.delete_outline,
                    size: 17,
                    color: Theme.of(context).colorScheme.error,
                  ),
          label: Text(
            'Delete',
            style: TextStyle(color: Theme.of(context).colorScheme.error),
          ),
        ),
      ],
    ),
  );

  Widget _stat(String value, String label) => Column(
    children: [
      Text(
        value,
        style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
      ),
      Text(
        label,
        style: const TextStyle(fontSize: 11, color: Color(0xFF7B8AA0)),
      ),
    ],
  );
}
