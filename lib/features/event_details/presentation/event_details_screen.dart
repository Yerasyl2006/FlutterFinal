import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/navigation/routes.dart';
import '../../../core/widgets/event_artwork.dart';
import '../../../core/widgets/event_card.dart';
import '../../../core/widgets/ui_actions.dart';
import '../../auth/presentation/auth_notifier.dart';
import '../../catalogue/domain/event.dart';
import '../../favorites/presentation/favorites_notifier.dart';
import '../../registration/presentation/registration_notifier.dart';
import '../../registration/presentation/ticket_screen.dart';
import '../../registration/presentation/scanner_screen.dart';
import '../../chat/presentation/chat_screen.dart';
import '../../community/presentation/community_notifier.dart';
import '../../weather/presentation/weather_section.dart';

class EventDetailsScreen extends StatelessWidget {
  const EventDetailsScreen({super.key, required this.event});
  final Event event;
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('The next step'),
      actions: [
        IconButton(
          tooltip: 'Share event',
          onPressed:
              () => shareText(
                context,
                '${event.title}\n${event.startAt}\n${event.venue.name}, ${event.venue.city}\n${event.url ?? ''}',
              ),
          icon: const Icon(Icons.ios_share_rounded),
        ),
      ],
    ),
    body: SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        20,
        16,
        20,
        MediaQuery.paddingOf(context).bottom + 32,
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1000),
          child: LayoutBuilder(
            builder:
                (context, constraints) =>
                    constraints.maxWidth >= 600
                        ? Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(child: _visual()),
                            const SizedBox(width: 28),
                            Expanded(child: _content(context)),
                          ],
                        )
                        : Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            _visual(),
                            const SizedBox(height: 24),
                            _content(context),
                          ],
                        ),
          ),
        ),
      ),
    ),
  );
  Widget _visual() => ClipRRect(
    borderRadius: BorderRadius.circular(28),
    child: EventArtwork(
      seed: event.id,
      cover: event.cover,
      height: 330,
      label: event.title.replaceAll(' ', '\n'),
    ),
  );
  Widget _content(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Text(
        event.category.toUpperCase(),
        style: TextStyle(
          color: Theme.of(context).colorScheme.primary,
          fontWeight: FontWeight.w800,
          letterSpacing: 2,
          fontSize: 11,
        ),
      ),
      const SizedBox(height: 12),
      Text(event.title, style: Theme.of(context).textTheme.headlineLarge),
      const SizedBox(height: 18),
      _line(
        Icons.calendar_month_outlined,
        event.tags.contains('Date TBA')
            ? 'Date to be announced'
            : '${eventDate(event)} ${event.startAt.toLocal().year}',
        !event.timeKnown || event.tags.contains('Date TBA')
            ? 'Time TBA${event.timezone == null ? '' : ' · ${event.timezone}'}'
            : '${TimeOfDay.fromDateTime(event.startAt.toLocal()).format(context)} — ${TimeOfDay.fromDateTime(event.endAt.toLocal()).format(context)}${event.timezone == null ? ' · local time' : ' · ${event.timezone}'}',
      ),
      _line(
        Icons.location_on_outlined,
        event.venue.name,
        '${event.venue.locationLabel.isEmpty ? event.venue.city : event.venue.locationLabel}${event.venue.address == null ? '' : ' · ${event.venue.address}'}',
      ),
      _line(
        Icons.confirmation_number_outlined,
        event.priceLabel,
        '${event.format}${event.capacity == null ? '' : ' · ${event.capacity} spots'}',
      ),
      const SizedBox(height: 20),
      WeatherSection(event: event),
      const SizedBox(height: 24),
      Text(
        'A little more about it',
        style: Theme.of(context).textTheme.titleLarge,
      ),
      const SizedBox(height: 12),
      Text(event.description, style: const TextStyle(height: 1.65)),
      const SizedBox(height: 20),
      Wrap(
        spacing: 8,
        children: [for (final tag in event.tags) Chip(label: Text(tag))],
      ),
      const SizedBox(height: 20),
      ListTile(
        contentPadding: EdgeInsets.zero,
        leading: const CircleAvatar(child: Icon(Icons.hub_outlined)),
        title: Text(event.organizer),
        subtitle: const Text('Meet your organizer'),
        trailing: const Icon(Icons.north_east_rounded),
        onTap: () => _organizer(context),
      ),
      if (event.contactEmail.isNotEmpty)
        TextButton.icon(
          onPressed: () => openLink(context, 'mailto:${event.contactEmail}'),
          icon: const Icon(Icons.mail_outline),
          label: const Text('Contact organizer'),
        ),
      if (event.ticketUrl != null)
        TextButton.icon(
          onPressed: () => openLink(context, event.ticketUrl ?? ''),
          icon: const Icon(Icons.confirmation_number_outlined),
          label: const Text('Get event tickets'),
        ),
      if (event.url != null)
        TextButton.icon(
          onPressed: () => openLink(context, event.url ?? ''),
          icon: const Icon(Icons.open_in_new_rounded),
          label: const Text('Official event website'),
        ),
      if (event.kindredUrl != null)
        TextButton.icon(
          onPressed: () => openLink(context, event.kindredUrl ?? ''),
          icon: const Icon(Icons.public_outlined),
          label: const Text('View on Kindred'),
        ),
      const SizedBox(height: 24),
      _actions(context),
      const SizedBox(height: 32),
    ],
  );
  Widget _line(IconData icon, String title, String subtitle) => Padding(
    padding: const EdgeInsets.only(bottom: 15),
    child: Row(
      children: [
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: const Color(0xFF6840E8).withValues(alpha: .08),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Icon(icon, color: const Color(0xFF6840E8)),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
              Text(
                subtitle,
                style: const TextStyle(color: Color(0xFF7B8AA0), fontSize: 12),
              ),
            ],
          ),
        ),
      ],
    ),
  );
  Widget _actions(BuildContext context) {
    final favorites = context.watch<FavoritesNotifier>();
    final registrations = context.watch<RegistrationNotifier>();
    final ticket = registrations.forEvent(event.id);
    final user = context.watch<AuthNotifier>().user;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        FilledButton.icon(
          onPressed:
              registrations.busy || !event.published
                  ? null
                  : () async {
                    final vm = context.read<RegistrationNotifier>();
                    final value = ticket ?? await vm.register(event);
                    if (!context.mounted) return;
                    if (value != null) {
                      await Navigator.push(
                        context,
                        MaterialPageRoute<void>(
                          settings: const RouteSettings(name: Routes.ticket),
                          builder:
                              (_) => TicketScreen(
                                event: event,
                                registration: value,
                              ),
                        ),
                      );
                    } else {
                      showFailure(context, vm.error);
                    }
                  },
          icon:
              registrations.busy
                  ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                  : const Icon(Icons.qr_code_rounded),
          label: Text(
            ticket != null
                ? 'Open your ticket'
                : event.published
                ? 'Join this experience'
                : 'Awaiting publication',
          ),
        ),
        const SizedBox(height: 10),
        Builder(
          builder: (context) {
            final saving = favorites.isSaving(event.id);
            final liking = favorites.isLiking(event.id);
            final saved = favorites.isSaved(event);
            final liked = favorites.isLiked(event);
            return Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed:
                        saving
                            ? null
                            : () async {
                              final vm = context.read<FavoritesNotifier>();
                              await vm.toggle(event);
                              if (context.mounted) {
                                showFailure(context, vm.error);
                              }
                            },
                    icon:
                        saving
                            ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                            : AnimatedScale(
                              scale: saved ? 1.15 : 1.0,
                              duration: const Duration(milliseconds: 180),
                              curve: Curves.easeOutBack,
                              child: Icon(
                                saved
                                    ? Icons.bookmark_rounded
                                    : Icons.bookmark_border_rounded,
                              ),
                            ),
                    label: Text(saved ? 'Saved' : 'Save'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed:
                        liking
                            ? null
                            : () async {
                              final vm = context.read<FavoritesNotifier>();
                              await vm.toggle(event, like: true);
                              if (context.mounted) {
                                showFailure(context, vm.error);
                              }
                            },
                    icon:
                        liking
                            ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                            : AnimatedScale(
                              scale: liked ? 1.15 : 1.0,
                              duration: const Duration(milliseconds: 180),
                              curve: Curves.easeOutBack,
                              child: Icon(
                                liked
                                    ? Icons.favorite_rounded
                                    : Icons.favorite_border_rounded,
                                color: liked ? const Color(0xFFE11D48) : null,
                              ),
                            ),
                    label: Text(liked ? 'Liked' : 'Like'),
                  ),
                ),
              ],
            );
          },
        ),
        if (ticket != null)
          OutlinedButton.icon(
            onPressed:
                () => Navigator.push(
                  context,
                  MaterialPageRoute<void>(
                    settings: const RouteSettings(name: Routes.chat),
                    builder: (_) => ChatScreen(event: event),
                  ),
                ),
            icon: const Icon(Icons.chat_bubble_outline),
            label: const Text('Meet the event group'),
          ),
        if (user?.verified == true && event.ownerId == user?.id)
          TextButton.icon(
            onPressed:
                () => Navigator.push(
                  context,
                  MaterialPageRoute<void>(
                    settings: const RouteSettings(name: Routes.scanner),
                    builder: (_) => ScannerScreen(event: event),
                  ),
                ),
            icon: const Icon(Icons.qr_code_scanner),
            label: const Text('Check in attendees'),
          ),
      ],
    );
  }

  Future<void> _organizer(BuildContext context) async {
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder:
          (sheet) => SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(28),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const CircleAvatar(
                    radius: 35,
                    child: Icon(Icons.hub_outlined, size: 32),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    event.organizer,
                    style: Theme.of(sheet).textTheme.headlineSmall,
                  ),
                  const SizedBox(height: 8),
                  const Text('Creating space for people and ideas.'),
                  const SizedBox(height: 20),
                  Consumer<CommunityNotifier>(
                    builder:
                        (sheetContext, community, _) => FilledButton.icon(
                          onPressed:
                              community.busy
                                  ? null
                                  : () async {
                                    final vm =
                                        context.read<CommunityNotifier>();
                                    final ok = await vm.follow(
                                      event.ownerId.isEmpty
                                          ? event.organizer
                                          : event.ownerId,
                                    );
                                    if (sheet.mounted) {
                                      if (ok) {
                                        Navigator.pop(sheet);
                                        ScaffoldMessenger.of(
                                          context,
                                        ).showSnackBar(
                                          const SnackBar(
                                            content: Text(
                                              'You are now following this organizer.',
                                            ),
                                          ),
                                        );
                                      } else {
                                        showFailure(sheet, vm.error);
                                      }
                                    }
                                  },
                          icon:
                              community.busy
                                  ? const SizedBox(
                                    width: 16,
                                    height: 16,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  )
                                  : const Icon(Icons.person_add_alt_1_outlined),
                          label: Text(
                            community.busy ? 'Following…' : 'Follow organizer',
                          ),
                        ),
                  ),
                ],
              ),
            ),
          ),
    );
  }
}
