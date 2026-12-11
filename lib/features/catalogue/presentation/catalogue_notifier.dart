import 'dart:async';
import 'dart:developer' as developer;
import 'package:flutter/foundation.dart';
import '../../../core/state/feature_notifier.dart';
import '../domain/catalogue_query.dart';
import '../domain/catalogue_repository.dart';
import '../domain/event.dart';
import '../domain/kindred_category.dart';
import '../domain/kindred_country.dart';

class CatalogueNotifier extends FeatureNotifier {
  CatalogueNotifier(this.repository, {String defaultCategory = ''})
    : query = CatalogueQuery(category: defaultCategory);

  final CatalogueRepository repository;
  CatalogueQuery query;
  List<Event> items = const [];
  List<Event> _fetchedItems = const [];
  List<KindredCategory> categories = const [];
  List<KindredCountry> countries = const [];
  bool hasMore = false, stale = false;
  DateTime? savedAt;
  String? attribution;
  Timer? _debounce;
  int _revision = 0;

  Future<bool> load({bool more = false}) => run(() async {
    final revision = _revision;
    final requested = query.copyWith(page: more ? query.page + 1 : 0);
    final result = await repository.search(requested);
    if (revision != _revision) return;
    query = requested;
    _fetchedItems = List.unmodifiable(
      more ? [..._fetchedItems, ...result.items] : result.items,
    );
    items = _orderForFeed(_fetchedItems, query.feed);
    hasMore = result.hasMore;
    stale = result.stale;
    savedAt = result.savedAt;
    attribution = result.attribution;
    if (categories.isEmpty && countries.isEmpty) {
      try {
        categories = await repository.categories();
        countries = await repository.countries();
      } catch (error, stack) {
        if (kDebugMode) {
          developer.log(
            'Optional catalogue metadata unavailable',
            error: error,
            stackTrace: stack,
            name: 'api',
          );
        }
      }
    }
  });

  void search(String value) {
    _debounce?.cancel();
    _debounce = Timer(
      const Duration(milliseconds: 350),
      () => apply(query.copyWith(keyword: value)),
    );
  }

  void apply(CatalogueQuery value) {
    final previous = query;
    final sameServerQuery =
        mapEquals(previous.parameters(), value.parameters()) &&
        previous.city.toLowerCase() == value.city.toLowerCase();
    _debounce?.cancel();

    if (sameServerQuery && _fetchedItems.isNotEmpty) {
      query = value.copyWith(page: previous.page);
      items = _orderForFeed(_fetchedItems, value.feed);
      emit();
      return;
    }

    _revision++;
    query = value.copyWith(page: 0);
    if (busy) {
      _debounce = Timer(const Duration(milliseconds: 100), () => apply(value));
      return;
    }
    unawaited(load());
  }

  List<Event> _orderForFeed(List<Event> source, String feed) {
    if (feed == 'Popular') {
      return List<Event>.unmodifiable(source.reversed);
    }
    if (feed == 'Upcoming') {
      final copy = [...source]..sort((a, b) => a.startAt.compareTo(b.startAt));
      return List<Event>.unmodifiable(copy);
    }
    return List<Event>.unmodifiable(source);
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _revision++;
    super.dispose();
  }
}
