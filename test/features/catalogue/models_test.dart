import 'package:qadam_events/core/api/api_exception.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qadam_events/features/auth/domain/app_user.dart';
import 'package:qadam_events/features/catalogue/data/demo_events.dart';
import 'package:qadam_events/features/catalogue/data/ticketmaster_mapper.dart';
import 'package:qadam_events/features/catalogue/domain/event.dart';
import 'package:qadam_events/features/catalogue/domain/venue.dart';
import 'package:qadam_events/features/catalogue/domain/catalogue_query.dart';
import 'package:qadam_events/features/community/domain/community_item.dart';
import 'package:qadam_events/features/registration/domain/registration.dart';
import 'package:qadam_events/features/registration/domain/registered_event.dart';

void main() {
  test('Join selects the correct event from the independent catalogue', () {
    final r = Registration(
      id: 'r',
      userId: 'u',
      eventId: DemoEvents.all[1].id,
      createdAt: DateTime.utc(2026),
    );
    final joined = RegisteredEvent.join(r, DemoEvents.all);
    expect(joined.event.id, DemoEvents.all[1].id);
    expect(joined.matches, isTrue);
  });
  test('Join rejects a registration whose catalogue item is gone', () {
    final r = Registration(
      id: 'r',
      userId: 'u',
      eventId: 'gone',
      createdAt: DateTime.utc(2026),
    );
    expect(
      () => RegisteredEvent.join(r, DemoEvents.all),
      throwsA(isA<NotFoundException>()),
    );
  });

  test('Cache identity is stable SHA-256 and excludes page', () {
    const query = CatalogueQuery(keyword: 'design', city: 'Almaty');
    expect(query.cacheKey, matches(RegExp(r'^[a-f0-9]{64}$')));
    expect(query.copyWith(page: 4).cacheKey, query.cacheKey);
    expect(query.copyWith(city: 'Astana').cacheKey, isNot(query.cacheKey));
  });
  test('Provider price preserves actual currency', () {
    final event = TicketmasterMapper.parse({
      'id': 'tm-price',
      'name': 'Event',
      'priceRanges': [
        {'min': 20, 'currency': 'USD'},
      ],
    });
    expect(event.priceLabel, '20 USD');
  });
  test('Unknown provider price is not described as free', () {
    final event = TicketmasterMapper.parse({
      'id': 'tm-unknown',
      'name': 'Event',
    });
    expect(event.priceLabel, 'See event pricing');
    expect(event.tags, contains('Date TBA'));
  });
  test('Event serializes dates as UTC instants', () {
    final json = DemoEvents.all.first.toJson();
    expect(json['startAt'], endsWith('Z'));
    expect(json['endAt'], endsWith('Z'));
  });

  test('Event round trip includes nested venue', () {
    final e = DemoEvents.all.first;
    final round = Event.fromJson(e.toJson());
    expect(round.toJson(), e.toJson());
    expect(round.venue.city, 'Almaty');
  });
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
    });
    expect(event.capacity, isNull);
    expect(Event.fromJson(event.toJson()).url, isNull);
  });
  test(
    'Venue accepts integer coordinates',
    () => expect(
      Venue.fromJson({'latitude': 42, 'longitude': 76}).latitude,
      42.0,
    ),
  );
  test(
    'Venue rejects wrong city type',
    () => expect(() => Venue.fromJson({'city': 8}), throwsA(isA<TypeError>())),
  );
  test('Venue serialization is reversible', () {
    const v = Venue(name: 'Hub', city: 'Almaty');
    expect(Venue.fromJson(v.toJson()).toJson(), v.toJson());
  });
  test('User round trip preserves organizer status', () {
    const user = AppUser(id: 'a', name: 'A', email: 'a@b.c', verified: true);
    expect(AppUser.fromJson(user.toJson()).verified, isTrue);
  });
  test(
    'User invalid id rejected',
    () => expect(
      () => AppUser.fromJson({'id': 2, 'name': 'A', 'email': 'a@b.c'}),
      throwsA(isA<TypeError>()),
    ),
  );
  test('Community item round trip', () {
    final item = CommunityItem(
      id: 'p',
      kind: 'post',
      authorId: 'a',
      author: 'A',
      text: 'Hello',
      createdAt: DateTime.utc(2026),
    );
    expect(CommunityItem.fromJson(item.toJson()).toJson(), item.toJson());
  });
  test(
    'Community wrong text rejected',
    () => expect(
      () => CommunityItem.fromJson({
        'id': 'p',
        'kind': 'post',
        'authorId': 'a',
        'author': 'A',
        'text': 4,
        'createdAt': '2026-01-01',
      }),
      throwsA(isA<TypeError>()),
    ),
  );
  test('Registration round trip', () {
    final r = Registration(
      id: 'random',
      userId: 'u',
      eventId: 'demo-0',
      createdAt: DateTime.utc(2026),
    );
    expect(Registration.fromJson(r.toJson()).toJson(), r.toJson());
  });
  test(
    'Registration wrong user rejected',
    () => expect(
      () => Registration.fromJson({
        'id': 'r',
        'userId': 2,
        'eventId': 'e',
        'createdAt': '2026-01-01',
      }),
      throwsA(isA<TypeError>()),
    ),
  );
  test('Ticket payload contains no email or personal name', () {
    final r = Registration(
      id: 'random',
      userId: 'sam@example.com',
      eventId: 'demo-0',
      createdAt: DateTime.utc(2026),
    );
    expect(r.payload, 'qadam:v1:demo-0:random');
    expect(r.payload, isNot(contains('@')));
  });
  test('Resource join matches registration with catalogue', () {
    final event = DemoEvents.all.first;
    final joined = RegisteredEvent(
      Registration(
        id: 'r',
        userId: 'u',
        eventId: event.id,
        createdAt: DateTime.utc(2026),
      ),
      event,
    );
    expect(joined.matches, isTrue);
    expect(joined.title, event.title);
  });
  test('Resource join detects mismatch', () {
    final joined = RegisteredEvent(
      Registration(
        id: 'r',
        userId: 'u',
        eventId: 'wrong',
        createdAt: DateTime.utc(2026),
      ),
      DemoEvents.all.first,
    );
    expect(joined.matches, isFalse);
  });
  test('Search emits provider query with actual page', () {
    final q = CatalogueQuery(
      keyword: 'design',
      city: 'London',
      page: 2,
      feed: 'Upcoming',
    );
    expect(q.parameters(), containsPair('keyword', 'design'));
    expect(q.parameters(), containsPair('page', '2'));
    expect(q.parameters(), containsPair('sort', 'date,asc'));
  });
  test('Ticketmaster nested JSON and nullable values', () {
    final event = TicketmasterMapper.parse({
      'id': 'tm',
      'name': 'Conference',
      'dates': {
        'start': {'dateTime': '2027-01-01T10:00:00Z'},
      },
      '_embedded': {
        'venues': [
          {
            'name': 'Hall',
            'city': {'name': 'London'},
            'location': {'latitude': '51.5', 'longitude': '-0.1'},
          },
        ],
      },
      'images': [
        {'url': 'https://example.com/cover.jpg'},
      ],
      'classifications': [
        {
          'genre': {'name': 'Technology'},
        },
      ],
    });
    expect(event.venue.latitude, 51.5);
    expect(event.category, 'Technology');
    expect(event.capacity, isNull);
  });
  test(
    'Archived events are not published',
    () => expect(
      DemoEvents.all.first.copyWith(archived: true).published,
      isFalse,
    ),
  );
}
