import 'dart:developer' as developer;
import '../../../core/api/api_client.dart';
import '../../../core/api/api_exception.dart';
import '../../../core/env.dart';
import '../../../core/storage/json_store.dart';
import '../domain/catalogue_query.dart';
import '../domain/catalogue_repository.dart';
import '../domain/event.dart';
import '../domain/event_page.dart';
import 'ticketmaster_mapper.dart';

class HttpCatalogueRepository implements CatalogueRepository {
  HttpCatalogueRepository(
    this.api,
    this.store, {
    this.apiKey = Env.catalogueKey,
  });
  final String apiKey;
  final ApiClient api;
  final JsonStore store;
  @override
  Future<EventPage> search(CatalogueQuery query) async {
    if (apiKey.isEmpty) {
      throw const ConfigurationException(
        'Supply CATALOGUE_API_KEY to load live events. Demo mode works offline.',
      );
    }
    final key = 'catalogue_${query.cacheKey}_${query.page}';
    try {
      final json =
          await api.send(
                'GET',
                '/discovery/v2/events.json',
                query: {...query.parameters(), 'apikey': apiKey},
              )
              as Map<String, dynamic>;
      final page = _parse(json);
      await store.cache(key, {
        'response': json,
        'savedAt': page.savedAt.toIso8601String(),
      });
      return page;
    } on NoConnectionException {
      final cached = await store.cached(key);
      if (cached is! Map<String, dynamic>) rethrow;
      final parsed = _parse(cached['response'] as Map<String, dynamic>);
      return EventPage(
        parsed.items,
        hasMore: parsed.hasMore,
        stale: true,
        savedAt: DateTime.parse(cached['savedAt'] as String),
      );
    } on TypeError catch (error) {
      developer.log('Catalogue response field', error: error, name: 'api');
      throw BadResponseException('Catalogue field: $error');
    } on FormatException catch (error) {
      throw BadResponseException('Catalogue date: $error');
    }
  }

  EventPage _parse(Map<String, dynamic> json) {
    final embedded = json['_embedded'] as Map<String, dynamic>? ?? {};
    final items =
        (embedded['events'] as List? ?? [])
            .map((e) => TicketmasterMapper.parse(e as Map<String, dynamic>))
            .toList();
    final page = json['page'] as Map<String, dynamic>? ?? {};
    return EventPage(
      List.unmodifiable(items),
      hasMore:
          ((page['number'] as num?)?.toInt() ?? 0) + 1 <
          ((page['totalPages'] as num?)?.toInt() ?? 0),
      savedAt: DateTime.now().toUtc(),
    );
  }

  @override
  Future<Event> getById(String id) async {
    try {
      return TicketmasterMapper.parse(
        await api.send(
              'GET',
              '/discovery/v2/events/$id.json',
              query: {'apikey': apiKey},
            )
            as Map<String, dynamic>,
      );
    } on TypeError catch (error) {
      throw BadResponseException('Event detail field: $error');
    }
  }
}
