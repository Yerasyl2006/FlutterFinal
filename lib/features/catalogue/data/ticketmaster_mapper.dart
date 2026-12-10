import '../domain/event.dart';
import '../domain/venue.dart';

abstract final class TicketmasterMapper {
  static Event parse(Map<String, dynamic> j) {
    final embedded = j['_embedded'] as Map<String, dynamic>? ?? {};
    final venues = embedded['venues'] as List? ?? [];
    final v =
        venues.isEmpty
            ? <String, dynamic>{}
            : venues.first as Map<String, dynamic>;
    final dates = j['dates'] as Map<String, dynamic>? ?? {};
    final start = dates['start'] as Map<String, dynamic>? ?? {};
    final date = start['dateTime'] as String? ?? start['localDate'] as String?;
    final end = dates['end'] as Map<String, dynamic>? ?? {};
    final images = j['images'] as List? ?? [];
    final classifications = j['classifications'] as List? ?? [];
    final classification =
        classifications.isEmpty
            ? <String, dynamic>{}
            : classifications.first as Map<String, dynamic>;
    final genre = classification['genre'] as Map<String, dynamic>? ?? {};
    final prices = j['priceRanges'] as List? ?? [];
    final price =
        prices.isEmpty
            ? 0.0
            : ((prices.first as Map<String, dynamic>)['min'] as num?)
                    ?.toDouble() ??
                0;
    final location = v['location'] as Map<String, dynamic>? ?? {};
    final parsedDate = date == null ? DateTime.utc(2100) : DateTime.parse(date);
    return Event(
      id: j['id'] as String,
      title: j['name'] as String,
      description:
          j['info'] as String? ??
          j['pleaseNote'] as String? ??
          'View the official event page for the full programme.',
      category: genre['name'] as String? ?? 'Other',
      startAt: parsedDate,
      endAt:
          end['dateTime'] == null
              ? parsedDate.add(const Duration(hours: 2))
              : DateTime.parse(end['dateTime'] as String),
      venue: Venue(
        name: v['name'] as String? ?? 'To be announced',
        city: (v['city'] as Map<String, dynamic>?)?['name'] as String? ?? '',
        address: (v['address'] as Map<String, dynamic>?)?['line1'] as String?,
        latitude: double.tryParse('${location['latitude']}'),
        longitude: double.tryParse('${location['longitude']}'),
      ),
      cover:
          images.isEmpty
              ? null
              : (images.first as Map<String, dynamic>)['url'] as String?,
      url: j['url'] as String?,
      price: price,
      priceKnown: prices.isNotEmpty,
      currency:
          prices.isEmpty
              ? ''
              : (prices.first as Map<String, dynamic>)['currency'] as String? ??
                  '',
      organizer: 'Ticketmaster partner',
      source: 'ticketmaster',
      tags: [if (date == null) 'Date TBA'],
    );
  }
}
