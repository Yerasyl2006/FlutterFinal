import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:qadam_events/core/api/api_client.dart';
import 'package:qadam_events/core/api/api_exception.dart';
import 'package:qadam_events/features/catalogue/data/demo_events.dart';
import 'package:qadam_events/features/favorites/data/http_favorites_repository.dart';
import '../../support/harness.dart';

void main() {
  late Harness h;
  setUp(() async {
    h = Harness();
    await h.init();
    await h.secure.write('session');
  });
  tearDown(() => h.dispose());

  test('Favorites loads saved events and handles NoConnection', () async {
    await h.favorites.toggle(DemoEvents.all.first);
    expect(h.favorites.saved.length, 1);
    h.favoritesRepo.failNext = const NoConnectionException();
    expect(await h.favorites.load(), isFalse);
    expect(h.favorites.error, isA<NoConnectionException>());
    expect(await h.favorites.load(), isTrue);
    expect(h.favorites.saved.length, 1);
  });
  test('Favorites failure keeps previous server state', () async {
    await h.favorites.toggle(DemoEvents.all.first);
    h.favoritesRepo.failNext = const NoConnectionException();
    expect(await h.favorites.toggle(DemoEvents.all.first), isFalse);
    expect(h.favorites.saved.length, 1);
  });
  test(
    'Like and Save run independently with optimistic update and rollback',
    () async {
      final event = DemoEvents.all.first;
      h.favoritesRepo.delay = const Duration(milliseconds: 25);
      final likeFuture = h.favorites.toggle(event, like: true);
      expect(h.favorites.isLiking(event.id), isTrue);
      expect(h.favorites.isSaving(event.id), isFalse);
      expect(h.favorites.isLiked(event), isTrue);
      expect(h.favorites.isSaved(event), isFalse);

      final saveFuture = h.favorites.toggle(event);
      expect(h.favorites.isSaving(event.id), isTrue);
      expect(await likeFuture, isTrue);
      expect(await saveFuture, isTrue);
      expect(h.favorites.isLiked(event), isTrue);
      expect(h.favorites.isSaved(event), isTrue);

      h.favoritesRepo.failNext = const NoConnectionException();
      expect(await h.favorites.toggle(event, like: true), isFalse);
      expect(h.favorites.isLiked(event), isTrue);
      expect(h.favorites.isSaved(event), isTrue);
    },
  );
  test(
    'HttpFavoritesRepository maps malformed responses to BadResponseException',
    () async {
      final repo = HttpFavoritesRepository(
        ApiClient(
          MockClient(
            (_) async => http.Response(
              jsonEncode([
                {'id': 123},
              ]),
              200,
            ),
          ),
          host: 'example.com',
          store: h.secure,
          protected: true,
        ),
      );
      await expectLater(
        repo.list(Harness.organizer.id, 'saves'),
        throwsA(isA<BadResponseException>()),
      );
    },
  );
}
