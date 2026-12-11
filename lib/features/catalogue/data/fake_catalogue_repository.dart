import '../../../core/api/api_exception.dart';
import '../domain/catalogue_query.dart';
import '../domain/catalogue_repository.dart';
import '../domain/event.dart';
import '../domain/event_page.dart';
import '../domain/kindred_category.dart';
import '../domain/kindred_country.dart';
import 'demo_events.dart';

class FakeCatalogueRepository implements CatalogueRepository {
  ApiException? failNext;
  Duration delay = const Duration(milliseconds: 180);

  @override
  Future<EventPage> search(CatalogueQuery query) async {
    if (delay != Duration.zero) await Future<void>.delayed(delay);
    final failure = failNext;
    failNext = null;
    if (failure != null) throw failure;
    var events =
        DemoEvents.all
            .where(
              (e) =>
                  '${e.title} ${e.description} ${e.tags.join(' ')} ${e.category} ${e.venue.city} ${e.venue.countryName ?? ''}'
                      .toLowerCase()
                      .contains(query.keyword.toLowerCase()) &&
                  (query.country.isEmpty ||
                      (e.venue.country ?? '').toLowerCase() ==
                          query.country.toLowerCase()) &&
                  (query.city.isEmpty ||
                      e.venue.city.toLowerCase().contains(
                        query.city.toLowerCase(),
                      )) &&
                  (query.category.isEmpty ||
                      e.category.toLowerCase() ==
                          query.category.toLowerCase() ||
                      (e.categorySlug ?? '').toLowerCase() ==
                          query.category.toLowerCase() ||
                      e.tags.contains(query.category)) &&
                  (query.date == null ||
                      !e.startAt.isBefore(query.date ?? DateTime(2000))),
            )
            .toList();
    if (query.feed == 'Upcoming') {
      events.sort((a, b) => a.startAt.compareTo(b.startAt));
    }
    if (query.feed == 'Popular') events = events.reversed.toList();
    final start = query.page * 6;
    return EventPage(
      List.unmodifiable(events.skip(start).take(6)),
      hasMore: start + 6 < events.length,
      attribution: 'Powered by Kindred (https://www.kindredoo.com)',
      savedAt: DateTime.utc(2026, 12, 10),
    );
  }

  @override
  Future<Event> getById(String id) async => DemoEvents.all.firstWhere(
    (e) => e.id == id,
    orElse: () => throw const NotFoundException(),
  );

  @override
  Future<List<KindredCategory>> categories() async => DemoEvents.demoCategories;

  @override
  Future<List<KindredCountry>> countries() async => DemoEvents.demoCountries;
}
