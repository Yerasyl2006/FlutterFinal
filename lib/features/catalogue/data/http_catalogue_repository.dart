import 'dart:developer' as developer;
import '../../../core/api/api_client.dart';
import '../../../core/api/api_exception.dart';
import '../../../core/env.dart';
import '../../../core/storage/json_store.dart';
import '../domain/catalogue_query.dart';
import '../domain/catalogue_repository.dart';
import '../domain/event.dart';
import '../domain/event_page.dart';
import '../domain/kindred_category.dart';
import '../domain/kindred_country.dart';
import 'kindred_mapper.dart';

class HttpCatalogueRepository implements CatalogueRepository {
  HttpCatalogueRepository(this.api, this.store);
  final ApiClient api;
  final JsonStore store;

  String get _base => '${Env.backendPath}/catalogue';

  @override
  Future<EventPage> search(CatalogueQuery query) async {
    final key = 'catalogue_${query.cacheKey}_${query.page}';
    try {
      final json =
          await api.send('GET', '$_base/events', query: query.parameters())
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
        attribution: parsed.attribution,
        savedAt: DateTime.parse(cached['savedAt'] as String),
      );
    } on TypeError catch (error) {
      developer.log(
        'Kindred catalogue response field',
        error: error,
        name: 'api',
      );
      throw BadResponseException('Catalogue field: $error');
    } on FormatException catch (error) {
      throw BadResponseException('Catalogue date: $error');
    }
  }

  EventPage _parse(Map<String, dynamic> json) {
    final rawItems = json['data'] as List?;
    if (rawItems == null) {
      throw const BadResponseException(
        'Catalogue response: missing data array.',
      );
    }
    final items =
        rawItems
            .map((e) => KindredMapper.parseEvent(e as Map<String, dynamic>))
            .toList();
    final pagination = json['pagination'] as Map<String, dynamic>? ?? {};
    return EventPage(
      List.unmodifiable(items),
      hasMore: pagination['has_more'] as bool? ?? false,
      attribution:
          json['attribution'] as String? ??
          'Powered by Kindred (https://www.kindredoo.com)',
      savedAt: DateTime.now().toUtc(),
    );
  }

  @override
  Future<Event> getById(String id) async {
    try {
      final json =
          await api.send('GET', '$_base/events/$id') as Map<String, dynamic>;
      final raw =
          json['data'] is Map<String, dynamic>
              ? json['data'] as Map<String, dynamic>
              : json;
      return KindredMapper.parseEvent(raw);
    } on TypeError catch (error) {
      throw BadResponseException('Event detail field: $error');
    } on FormatException catch (error) {
      throw BadResponseException('Event detail date: $error');
    }
  }

  @override
  Future<List<KindredCategory>> categories() async {
    try {
      final json = await api.send('GET', '$_base/categories');
      return KindredMapper.parseCategories(json);
    } on TypeError catch (error) {
      throw BadResponseException('Categories field: $error');
    }
  }

  @override
  Future<List<KindredCountry>> countries() async {
    try {
      final json = await api.send('GET', '$_base/countries');
      return KindredMapper.parseCountries(json);
    } on TypeError catch (error) {
      throw BadResponseException('Countries field: $error');
    }
  }
}
