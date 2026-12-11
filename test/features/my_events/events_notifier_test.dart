import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:qadam_events/core/api/api_client.dart';
import 'package:qadam_events/core/api/api_exception.dart';
import 'package:qadam_events/features/catalogue/data/demo_events.dart';
import 'package:qadam_events/features/my_events/data/http_personal_event_repository.dart';
import '../../support/harness.dart';

void main() {
  late Harness h;
  setUp(() async {
    h = Harness();
    await h.init();
    await h.secure.write('session');
  });
  tearDown(() => h.dispose());

  HttpPersonalEventRepository httpRepo(
    Future<http.Response> Function(http.Request) handler,
  ) => HttpPersonalEventRepository(
    ApiClient(
      MockClient(handler),
      host: 'example.com',
      store: h.secure,
      protected: true,
    ),
  );

  test(
    'EventsNotifier loads data and handles NoConnection then retry',
    () async {
      expect(await h.events.load(), isTrue);
      expect(h.events.items, isNotEmpty);
      h.eventRepo.failNext = const NoConnectionException();
      expect(await h.events.load(), isFalse);
      expect(h.events.error, isA<NoConnectionException>());
      expect(await h.events.load(), isTrue);
      expect(h.events.error, isNull);
    },
  );

  test(
    'HttpPersonalEventRepository CRUD uses expected HTTP methods and maps bad JSON',
    () async {
      final sample = DemoEvents.all.first.copyWith(id: 'evt-1');
      final repo = httpRepo((request) async {
        if (request.method == 'GET' && request.url.path == '/api/events') {
          return http.Response(jsonEncode([sample.toJson()]), 200);
        }
        if (request.method == 'POST' && request.url.path == '/api/events') {
          return http.Response(jsonEncode(sample.toJson()), 201);
        }
        if (request.method == 'PUT' &&
            request.url.path == '/api/events/evt-1') {
          return http.Response(
            jsonEncode(sample.copyWith(title: 'Updated').toJson()),
            200,
          );
        }
        if (request.method == 'DELETE' &&
            request.url.path == '/api/events/evt-1') {
          return http.Response('', 204);
        }
        return http.Response('{}', 404);
      });
      expect((await repo.getAll(Harness.organizer.id)).single.id, 'evt-1');
      expect((await repo.create(sample, Harness.organizer)).id, 'evt-1');
      expect((await repo.update(sample, Harness.organizer)).title, 'Updated');
      await repo.delete(sample, Harness.organizer);

      final badRepo = httpRepo(
        (_) async => http.Response(jsonEncode({'wrong': true}), 200),
      );
      await expectLater(
        badRepo.getAll(Harness.organizer.id),
        throwsA(isA<BadResponseException>()),
      );
    },
  );
}
