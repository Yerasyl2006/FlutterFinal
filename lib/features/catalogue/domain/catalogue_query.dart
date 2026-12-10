import 'dart:convert';
import 'package:crypto/crypto.dart';

class CatalogueQuery {
  const CatalogueQuery({
    this.keyword = '',
    this.city = '',
    this.category = '',
    this.feed = 'For you',
    this.page = 0,
    this.date,
  });
  final String keyword, city, category, feed;
  final int page;
  final DateTime? date;
  CatalogueQuery copyWith({
    String? keyword,
    String? city,
    String? category,
    String? feed,
    int? page,
    DateTime? date,
  }) => CatalogueQuery(
    keyword: keyword ?? this.keyword,
    city: city ?? this.city,
    category: category ?? this.category,
    feed: feed ?? this.feed,
    page: page ?? this.page,
    date: date ?? this.date,
  );
  Map<String, String> parameters() => {
    'keyword': [keyword, category].where((s) => s.isNotEmpty).join(' '),
    if (city.isNotEmpty) 'city': city,
    'page': '$page',
    'size': '12',
    'sort': feed == 'Upcoming' ? 'date,asc' : 'relevance,desc',
    if (date != null)
      'startDateTime': '${date.toString().substring(0, 10)}T00:00:00Z',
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
