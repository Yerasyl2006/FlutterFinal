import '../domain/event.dart';
import '../domain/kindred_category.dart';
import '../domain/kindred_country.dart';
import '../domain/venue.dart';

abstract final class KindredMapper {
  static String? _image(Map<String, dynamic>? images) {
    if (images == null) return null;
    final card = images['card'] as String?;
    if (card != null && card.isNotEmpty) return card;
    final og = images['og'] as String?;
    return (og != null && og.isNotEmpty) ? og : null;
  }

  static Event parseEvent(Map<String, dynamic> j) {
    final startRaw = j['start'] as String?;
    final endRaw = j['end'] as String?;
    final startAt =
        startRaw == null ? DateTime.utc(2100) : DateTime.parse(startRaw);
    final endAt =
        endRaw == null
            ? startAt.add(const Duration(hours: 2))
            : DateTime.parse(endRaw);
    final timeKnown = j['time_known'] as bool? ?? true;
    final images = j['images'] as Map<String, dynamic>?;
    final priceRaw = j['price'];
    final priceText =
        priceRaw is String && priceRaw.isNotEmpty ? priceRaw : null;
    final numericPrice = priceRaw is num ? priceRaw.toDouble() : 0.0;
    final categorySlug = j['category'] as String?;
    final categoryLabel = j['category_label'] as String?;
    final ticketUrl = j['ticket_url'] as String?;
    final kindredUrl = j['kindred_url'] as String?;
    final officialUrl = j['official_url'] as String?;
    return Event(
      id: j['id'] as String,
      title: j['title'] as String,
      description:
          j['summary'] as String? ?? 'View the official Kindred event page.',
      category: categoryLabel ?? categorySlug ?? 'Other',
      categorySlug: categorySlug,
      startAt: startAt,
      endAt: endAt,
      timeKnown: timeKnown,
      timezone: j['timezone'] as String?,
      venue: Venue(
        name: j['venue'] as String? ?? 'Venue to be announced',
        city: j['city'] as String? ?? '',
        region: j['region'] as String?,
        country: j['country'] as String?,
        countryName: j['country_name'] as String?,
      ),
      cover: _image(images),
      url: officialUrl ?? ticketUrl ?? kindredUrl,
      ticketUrl: ticketUrl,
      kindredUrl: kindredUrl,
      price: numericPrice,
      priceKnown: priceRaw != null,
      priceText: priceText,
      organizer: 'Kindred Events',
      source: 'kindred',
      tags: [
        if (!timeKnown) 'Time TBA',
        if (j['country_name'] is String) j['country_name'] as String,
      ],
    );
  }

  static List<KindredCategory> parseCategories(dynamic json) {
    final list =
        json is Map<String, dynamic> ? json['data'] as List? : json as List?;
    return List.unmodifiable(
      (list ?? []).map((e) {
        if (e is String) return KindredCategory(slug: e, label: e);
        return KindredCategory.fromJson(e as Map<String, dynamic>);
      }),
    );
  }

  static List<KindredCountry> parseCountries(dynamic json) {
    final list =
        json is Map<String, dynamic> ? json['data'] as List? : json as List?;
    return List.unmodifiable(
      (list ?? []).map(
        (e) => KindredCountry.fromJson(e as Map<String, dynamic>),
      ),
    );
  }
}
