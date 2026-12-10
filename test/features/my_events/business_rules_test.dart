import 'package:flutter_test/flutter_test.dart';
import 'package:qadam_events/core/api/api_exception.dart';
import 'package:qadam_events/features/catalogue/data/demo_events.dart';
import 'package:qadam_events/features/catalogue/domain/catalogue_query.dart';
import 'package:qadam_events/features/community/data/fake_community_repository.dart';
import 'package:qadam_events/features/favorites/data/fake_favorites_repository.dart';
import 'package:qadam_events/features/my_events/domain/event_rules.dart';
import 'package:qadam_events/features/my_events/data/fake_personal_event_repository.dart';
import 'package:qadam_events/features/settings/presentation/settings_notifier.dart';
import '../../support/harness.dart';

void main() {
  late Harness h;
  setUp(() async {
    h = Harness();
    await h.init();
  });
  tearDown(() => h.dispose());
  test('End time must follow start time', () {
    final now = DateTime.utc(2027);
    expect(EventRules.endTime(now, now), isNotNull);
    expect(EventRules.endTime(now, now.add(const Duration(hours: 1))), isNull);
  });
  test('Online registration URL must be HTTPS', () {
    expect(EventRules.url('', required: true), isNotNull);
    expect(EventRules.url('http://example.com'), isNotNull);
    expect(EventRules.url('https://example.com'), isNull);
  });
  test('Capacity must be a positive integer', () {
    expect(EventRules.capacity('0'), isNotNull);
    expect(EventRules.capacity('-2'), isNotNull);
    expect(EventRules.capacity('20'), isNull);
  });
  test(
    'Unverified participant cannot publish',
    () => expect(
      () => EventRules.authorize(DemoEvents.all.first, Harness.student),
      throwsA(isA<ClientException>()),
    ),
  );
  test(
    'Organizer cannot edit another ownerвЂ™s event',
    () => expect(
      () => EventRules.authorize(DemoEvents.all[3], Harness.organizer),
      throwsA(isA<ClientException>()),
    ),
  );
  test('New submissions retain owner and enter moderation', () async {
    final saved = await h.eventRepo.save(
      DemoEvents.all.first,
      Harness.organizer,
      creating: true,
    );
    expect(saved.ownerId, Harness.organizer.id);
    expect(saved.status, 'pending');
  });
  test('Archive retains the record and restores correctly', () async {
    final event = (await h.eventRepo.getAll(Harness.organizer.id)).first;
    await h.eventRepo.save(
      event.copyWith(archived: true),
      Harness.organizer,
      creating: false,
    );
    expect((await h.eventRepo.getById(event.id)).archived, isTrue);
    await h.eventRepo.save(event, Harness.organizer, creating: false);
    expect((await h.eventRepo.getById(event.id)).archived, isFalse);
  });
  test('Delete removes backend record', () async {
    final event = h.events.items.first;
    await h.events.delete(event);
    expect(h.events.items.any((e) => e.id == event.id), isFalse);
    await expectLater(
      h.eventRepo.getById(event.id),
      throwsA(isA<NotFoundException>()),
    );
  });
  test('Fake collection survives repository recreation', () async {
    final event = await h.eventRepo.save(
      DemoEvents.all.first,
      Harness.organizer,
      creating: true,
    );
    expect(
      (await FakePersonalEventRepository(h.store).getById(event.id)).id,
      event.id,
    );
  });

  test(
    'Capacity rejects a registration after the final place is taken',
    () async {
      final event = DemoEvents.all.first.copyWith(capacity: 1);
      await h.registrationRepo.register(event, Harness.student);
      await expectLater(
        h.registrationRepo.register(event, Harness.organizer),
        throwsA(isA<ClientException>()),
      );
    },
  );
  test('Duplicate registration is rejected', () async {
    await h.registrationRepo.register(DemoEvents.all.first, Harness.student);
    await expectLater(
      h.registrationRepo.register(DemoEvents.all.first, Harness.student),
      throwsA(isA<ClientException>()),
    );
  });
  test('Wrong event QR rejected and duplicate check-in rejected', () async {
    final event = DemoEvents.all.first;
    final registration = await h.registrationRepo.register(
      event,
      Harness.student,
    );
    await expectLater(
      h.registrationRepo.checkIn(
        registration.payload,
        DemoEvents.all[1],
        Harness.organizer,
      ),
      throwsA(isA<ClientException>()),
    );
    final checked = await h.registrationRepo.checkIn(
      registration.payload,
      event,
      Harness.organizer,
    );
    expect(checked.attended, isTrue);
    await expectLater(
      h.registrationRepo.checkIn(
        registration.payload,
        event,
        Harness.organizer,
      ),
      throwsA(isA<ClientException>()),
    );
  });
  test('Favorites are isolated between users and persist', () async {
    await h.favorites.toggle(DemoEvents.all.first);
    expect(h.favorites.saved.length, 1);
    expect(await h.favoritesRepo.list(Harness.student.id, 'saves'), isEmpty);
    expect(
      (await FakeFavoritesRepository(
        h.store,
      ).list(Harness.organizer.id, 'saves')).length,
      1,
    );
  });
  test('Community likes use repository response and persist', () async {
    final post = h.community.posts.first;
    await h.community.react(post);
    expect(h.community.posts.first.likes, contains(Harness.organizer.id));
    expect(
      (await FakeCommunityRepository(h.store).list('post')).first.likes,
      contains(Harness.organizer.id),
    );
  });
  test('Failed message is not reported as sent', () async {
    h.communityRepo.failNext = const NoConnectionException();
    expect(
      await h.community.send('message', 'Hello', parentId: 'demo-0'),
      isFalse,
    );
    expect(await h.communityRepo.list('message', parentId: 'demo-0'), isEmpty);
  });
  test('Registration never grants organizer permissions', () async {
    final user = await h.authRepo.register(
      'New User',
      'new@example.com',
      'password123',
    );
    expect(user.verified, isFalse);
    await h.authRepo.logout();
    expect(
      (await h.authRepo.login('new@example.com', 'password123')).id,
      user.id,
    );
  });
  test('Secure session restores and logout removes token', () async {
    await h.authRepo.login('organizer@qadam.demo', 'Qadam2026!');
    expect(await h.authRepo.restore(), isNotNull);
    await h.authRepo.logout();
    expect(await h.secure.read(), isNull);
    expect(await h.authRepo.restore(), isNull);
  });
  test('Settings survive recreation', () async {
    await h.settings.setDark(true);
    await h.settings.setCategory('Meetup');
    final restored = SettingsNotifier(h.store.prefs);
    expect(restored.dark, isTrue);
    expect(restored.category, 'Meetup');
    restored.dispose();
  });
  test('Search is server-shaped and fake filter deterministic', () async {
    final a = await h.catalogueRepo.search(
      const CatalogueQuery(keyword: 'Design'),
    );
    final b = await h.catalogueRepo.search(
      const CatalogueQuery(keyword: 'Design'),
    );
    expect(a.items.map((e) => e.id), b.items.map((e) => e.id));
    expect(a.items.every((e) => e.title.contains('Design')), isTrue);
  });
}
