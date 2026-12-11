import 'dart:convert';
import 'package:crypto/crypto.dart';

class CatalogueQuery {
  const CatalogueQuery({
    this.keyword = '',
    this.country = '',
    this.city = '',
    this.category = '',
    this.feed = 'For you',
    this.page = 0,
    this.date,
  });
  final String keyword, country, city, category, feed;
  final int page;
  final DateTime? date;

  CatalogueQuery copyWith({
    String? keyword,
    String? country,
    String? city,
    String? category,
    String? feed,
    int? page,
    DateTime? date,
    bool clearDate = false,
  }) => CatalogueQuery(
    keyword: keyword ?? this.keyword,
    country: country ?? this.country,
    city: city ?? this.city,
    category: category ?? this.category,
    feed: feed ?? this.feed,
    page: page ?? this.page,
    date: clearDate ? null : (date ?? this.date),
  );

  Map<String, String> parameters() => {
    if (keyword.isNotEmpty) 'q': keyword,
    if (country.isNotEmpty) 'country': country,
    if (city.isNotEmpty) 'city': city,
    if (category.isNotEmpty) 'category': category,
    'page': '${page + 1}',
    'limit': '12',
    'sort': 'start',
    if (date != null)
      'from': '${date?.toUtc().toIso8601String().substring(0, 10)}T00:00:00Z',
  };

  String get cacheKey =>
      sha256
          .convert(
            utf8.encode(
              Uri(queryParameters: parameters()..remove('page')).query,
            ),
          )
          .toString();
}
