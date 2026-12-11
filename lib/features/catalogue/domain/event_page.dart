import 'event.dart';

class EventPage {
  const EventPage(
    this.items, {
    this.hasMore = false,
    this.stale = false,
    this.attribution,
    required this.savedAt,
  });
  final List<Event> items;
  final bool hasMore, stale;
  final String? attribution;
  final DateTime savedAt;
}
