import 'package:flutter_test/flutter_test.dart';
import 'package:qadam_events/core/api/api_exception.dart';
import 'package:qadam_events/features/catalogue/data/demo_events.dart';
import '../../support/harness.dart';

void main() {
  late Harness h;
  setUp(() async {
    h = Harness();
    await h.init();
  });
  tearDown(() => h.dispose());

  test('Catalogue loading transitions and data', () async {
    final transitions = <bool>[];
    h.catalogue.addListener(() => transitions.add(h.catalogue.busy));
    await h.catalogue.load();
    expect(transitions, [true, false]);
    expect(h.catalogue.items, isNotEmpty);
  });
  test('Catalogue no connection then retry succeeds', () async {
    h.catalogueRepo.failNext = const NoConnectionException();
    expect(await h.catalogue.load(), isFalse);
    expect(h.catalogue.error, isA<NoConnectionException>());
    expect(await h.catalogue.load(), isTrue);
    expect(h.catalogue.error, isNull);
  });
  test('Catalogue prevents duplicate requests', () async {
    h.catalogueRepo.delay = const Duration(milliseconds: 5);
    final first = h.catalogue.load();
    expect(await h.catalogue.load(), isFalse);
    await first;
  });
  test('Pagination grows list without resetting first page', () async {
    final first = h.catalogue.items.first.id;
    final initialCount = h.catalogue.items.length;
    await h.catalogue.load(more: true);
    expect(h.catalogue.items.length, DemoEvents.all.length);
    expect(h.catalogue.items.length, greaterThan(initialCount));
    expect(h.catalogue.items.first.id, first);
  });
  test('Disposed catalogue ignores notifications', () async {
    final local = Harness();
    await local.init();
    local.catalogueRepo.delay = const Duration(milliseconds: 5);
    final pending = local.catalogue.load();
    local.catalogue.dispose();
    expect(await pending, isFalse);
    local.auth.dispose();
    local.settings.dispose();
    local.events.dispose();
    local.community.dispose();
    local.registrations.dispose();
    local.favorites.dispose();
  });
  test(
    'Filter transitions keep items visible and avoid redundant reloads',
    () async {
      final beforeIds = h.catalogue.items.map((e) => e.id).toList();
      expect(beforeIds, isNotEmpty);

      h.catalogueRepo.failNext = const NoConnectionException();
      h.catalogue.apply(h.catalogue.query.copyWith(feed: 'Popular'));
      expect(h.catalogue.items, isNotEmpty);
      expect(h.catalogue.items.map((e) => e.id).toList(), beforeIds.reversed);
      expect(h.catalogue.error, isNull);

      h.catalogue.apply(h.catalogue.query.copyWith(feed: ''));
      expect(h.catalogue.items.map((e) => e.id).toList(), beforeIds);

      // Server query change keeps existing items visible while request is in flight.
      h.catalogueRepo.failNext = null;
      h.catalogueRepo.delay = const Duration(milliseconds: 25);
      h.catalogue.apply(h.catalogue.query.copyWith(country: 'NG'));
      expect(h.catalogue.items, isNotEmpty);
      await Future<void>.delayed(const Duration(milliseconds: 60));
      expect(h.catalogue.items.every((e) => e.venue.country == 'NG'), isTrue);
    },
  );
}
