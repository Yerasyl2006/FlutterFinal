import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../api/api_exception.dart';
import '../../features/catalogue/domain/catalogue_repository.dart';
import '../../features/catalogue/domain/event.dart';
import '../../features/favorites/presentation/favorites_notifier.dart';
import '../../features/event_details/presentation/event_details_screen.dart';
import '../../features/my_events/domain/personal_event_repository.dart';
import '../navigation/routes.dart';
import 'event_artwork.dart';
import 'ui_actions.dart';

String shortDate(DateTime date) {
  const months = [
    'JAN',
    'FEB',
    'MAR',
    'APR',
    'MAY',
    'JUN',
    'JUL',
    'AUG',
    'SEP',
    'OCT',
    'NOV',
    'DEC',
  ];
  return '${months[date.month - 1]} ${date.day}';
}

String eventDate(Event event) =>
    event.tags.contains('Date TBA')
        ? 'DATE TBA'
        : shortDate(event.startAt.toLocal());

Future<Event> resolveEventById(BuildContext context, String id) async {
  final catalogue = context.read<CatalogueRepository>();
  final personal = context.read<PersonalEventRepository>();
  try {
    return await catalogue.getById(id);
  } on NotFoundException {
    return personal.getById(id);
  } on ConfigurationException {
    return personal.getById(id);
  }
}

void openEvent(BuildContext context, Event event) {
  Navigator.of(context).push(
    MaterialPageRoute<void>(
      settings: const RouteSettings(name: Routes.details),
      builder: (_) => EventDetailsScreen(event: event),
    ),
  );
}

class EventCard extends StatelessWidget {
  const EventCard({super.key, required this.event, this.compact = false});
  final Event event;
  final bool compact;
  @override
  Widget build(BuildContext context) => _screen(context);

  Widget _screen(BuildContext context) {
    final favorites = context.watch<FavoritesNotifier>();
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => openEvent(context, event),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Stack(
              children: [
                EventArtwork(
                  seed: event.id,
                  cover: event.cover,
                  height: compact ? 150 : 190,
                  label:
                      event.category == 'Hackathon'
                          ? 'Build.\nConnect.\nRepeat.'
                          : null,
                ),
                Positioned(
                  top: 12,
                  left: 12,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 7,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      eventDate(event),
                      style: const TextStyle(
                        color: Color(0xFF2E3768),
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),
                Positioned(
                  top: 8,
                  right: 8,
                  child: IconButton.filledTonal(
                    tooltip:
                        favorites.isSaved(event)
                            ? 'Unsave event'
                            : 'Save event',
                    onPressed:
                        favorites.busy
                            ? null
                            : () async {
                              final vm = context.read<FavoritesNotifier>();
                              await vm.toggle(event);
                              if (context.mounted) {
                                showFailure(context, vm.error);
                              }
                            },
                    icon:
                        favorites.busy
                            ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                            : Icon(
                              favorites.isSaved(event)
                                  ? Icons.bookmark_rounded
                                  : Icons.bookmark_border_rounded,
                            ),
                  ),
                ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    event.category.toUpperCase(),
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.primary,
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.5,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    event.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 10),
                  Text(
                    '${event.venue.locationLabel.isEmpty ? event.venue.city : event.venue.locationLabel} · ${event.venue.name}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Color(0xFF7B8AA0),
                      fontSize: 12,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          event.priceLabel,
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 12,
                          ),
                        ),
                      ),
                      const Icon(Icons.arrow_outward_rounded, size: 18),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
