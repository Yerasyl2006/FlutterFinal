import 'package:flutter_test/flutter_test.dart';
import 'package:qadam_events/features/catalogue/data/demo_events.dart';
import 'package:qadam_events/features/catalogue/data/kindred_mapper.dart';
import 'package:qadam_events/features/catalogue/domain/catalogue_query.dart';
import 'package:qadam_events/features/catalogue/domain/event.dart';
import 'package:qadam_events/features/catalogue/domain/venue.dart';

void main() {
  test('Cache identity is stable SHA-256 and excludes page', () {
    const query = CatalogueQuery(
      keyword: 'design',
      country: 'KZ',
      city: 'Almaty',
    );
    expect(query.cacheKey, matches(RegExp(r'^[a-f0-9]{64}$')));
    expect(query.copyWith(page: 4).cacheKey, query.cacheKey);
    expect(query.copyWith(city: 'Astana').cacheKey, isNot(query.cacheKey));
    expect(query.copyWith(country: 'NG').cacheKey, isNot(query.cacheKey));
  });

  test(
    'Query emits Kindred 1-based page, country, category, q and clears date',
    () {
      final dated = CatalogueQuery(
        keyword: 'festival',
        country: 'NG',
        city: 'Lagos',
        category: 'music',
        page: 2,
        feed: 'Upcoming',
        date: DateTime.utc(2026, 12, 11),
      );
      final params = dated.parameters();
      expect(params, containsPair('q', 'festival'));
      expect(params, containsPair('country', 'NG'));
      expect(params, containsPair('city', 'Lagos'));
      expect(params, containsPair('category', 'music'));
      expect(params, containsPair('page', '3'));
      expect(params, containsPair('from', '2026-12-11T00:00:00Z'));

      final cleared = dated.copyWith(feed: 'For you', clearDate: true);
      expect(cleared.date, isNull);
      expect(cleared.parameters().containsKey('from'), isFalse);
    },
  );

  test(
    'Kindred event JSON parses nested images, timezone, links and nullable fields',
    () {
      final event = KindredMapper.parseEvent({
        'id': 'dx-mi3k2a-7f2q1c',
        'title': "FutureFest '26 Convergence",
        'category': 'festival',
        'category_label': 'Festivals',
        'start': '2026-12-11T16:00:00+01:00',
        'end': '2026-12-20T23:00:00+01:00',
        'time_known': true,
        'timezone': 'Africa/Lagos',
        'venue': 'Eko Atlantic',
        'city': 'Lagos',
        'region': null,
        'country': 'NG',
        'country_name': 'Nigeria',
        'summary': 'Ten days of music, tech talks and art installations.',
        'price': 'From ₦25,000',
        'images': {
          'card': 'https://www.kindredoo.com/events/card-k3f9.webp',
          'og': 'https://www.kindredoo.com/events/og-k3f9.jpg',
        },
        'kindred_url': 'https://www.kindredoo.com/events/futurefest-26',
        'ticket_url': 'https://app.futurefest.live/tickets',
        'official_url': 'https://app.futurefest.live/',
      });
      expect(event.id, 'dx-mi3k2a-7f2q1c');
      expect(event.category, 'Festivals');
      expect(event.categorySlug, 'festival');
      expect(event.timezone, 'Africa/Lagos');
      expect(event.venue.name, 'Eko Atlantic');
      expect(event.venue.city, 'Lagos');
      expect(event.venue.country, 'NG');
      expect(event.venue.countryName, 'Nigeria');
      expect(event.venue.locationLabel, 'Lagos, Nigeria');
      expect(event.priceLabel, 'From ₦25,000');
      expect(event.cover, 'https://www.kindredoo.com/events/card-k3f9.webp');
      expect(event.ticketUrl, 'https://app.futurefest.live/tickets');
      expect(
        event.kindredUrl,
        'https://www.kindredoo.com/events/futurefest-26',
      );
      expect(event.url, 'https://app.futurefest.live/');
      expect(event.source, 'kindred');
      expect(event.startAt.isUtc, isTrue);
      expect(event.startAt, DateTime.utc(2026, 12, 11, 15));
    },
  );

  test(
    'Kindred mapper handles nullable images, missing end date, and time_known=false',
    () {
      final event = KindredMapper.parseEvent({
        'id': 'kd-min',
        'title': 'Minimal Event',
        'start': '2026-12-15T00:00:00Z',
        'time_known': false,
        'images': {'card': null, 'og': 'https://www.kindredoo.com/og.jpg'},
        'venue': null,
        'price': null,
      });
      expect(event.cover, 'https://www.kindredoo.com/og.jpg');
      expect(event.venue.name, 'Venue to be announced');
      expect(event.endAt, DateTime.utc(2026, 12, 15, 2));
      expect(event.timeKnown, isFalse);
      expect(event.tags, contains('Time TBA'));
      expect(event.priceLabel, 'See event pricing');

      final noImages = KindredMapper.parseEvent({
        'id': 'kd-no-img',
        'title': 'No Image Event',
      });
      expect(noImages.cover, isNull);
      expect(noImages.startAt, DateTime.utc(2100));
    },
  );

  test('Kindred categories and countries parse cleanly', () {
    final cats = KindredMapper.parseCategories({
      'data': [
        {'slug': 'music', 'label': 'Music'},
        'festival',
      ],
    });
    expect(cats.length, 2);
    expect(cats.first.slug, 'music');
    expect(cats.last.label, 'festival');

    final countries = KindredMapper.parseCountries({
      'data': [
        {'code': 'NG', 'name': 'Nigeria'},
      ],
    });
    expect(countries.single.code, 'NG');
    expect(countries.single.name, 'Nigeria');
  });

  test(
    'Event serializes dates as UTC instants and round-trips Kindred fields',
    () {
      final e = DemoEvents.all.first;
      final json = e.toJson();
      expect(json['startAt'], endsWith('Z'));
      expect(json['endAt'], endsWith('Z'));
      final round = Event.fromJson(json);
      expect(round.toJson(), json);
      expect(round.venue.city, 'Almaty');
      expect(round.timezone, 'Asia/Almaty');
    },
  );

  test(
    'Event wrong title type is rejected',
    () => expect(
      () => Event.fromJson({...DemoEvents.all.first.toJson(), 'title': 3}),
      throwsA(isA<TypeError>()),
    ),
  );

  test('Nullable event fields survive round trip', () {
    final event = Event.fromJson({
      ...DemoEvents.all.first.toJson(),
      'capacity': null,
      'cover': null,
      'url': null,
      'ticketUrl': null,
      'kindredUrl': null,
      'timezone': null,
      'priceText': null,
    });
    expect(event.capacity, isNull);
    expect(event.ticketUrl, isNull);
    expect(Event.fromJson(event.toJson()).url, isNull);
  });

  test('Venue accepts integer coordinates and rejects wrong city type', () {
    expect(Venue.fromJson({'latitude': 42, 'longitude': 76}).latitude, 42.0);
    expect(() => Venue.fromJson({'city': 8}), throwsA(isA<TypeError>()));
    const v = Venue(name: 'Hub', city: 'Almaty', country: 'KZ');
    expect(Venue.fromJson(v.toJson()).toJson(), v.toJson());
  });

  test(
    'Archived events are not published',
    () => expect(
      DemoEvents.all.first.copyWith(archived: true).published,
      isFalse,
    ),
  );
}
