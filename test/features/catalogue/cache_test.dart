import 'dart:convert';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:qadam_events/core/api/api_client.dart';
import 'package:qadam_events/core/api/api_exception.dart';
import 'package:qadam_events/core/storage/json_store.dart';
import 'package:qadam_events/features/catalogue/data/http_catalogue_repository.dart';
import 'package:qadam_events/features/catalogue/domain/catalogue_query.dart';
import '../../support/harness.dart';

void main() {
  late Harness h;
  late Directory documents;
  setUp(() async {
    h = Harness();
    await h.init();
    await h.secure.write('session-token');
    documents = await Directory.systemTemp.createTemp('qadam-cache-test-');
  });
  tearDown(() async {
    h.dispose();
    final actual = documents.absolute.path.toLowerCase();
    final parent = Directory.systemTemp.absolute.path.toLowerCase();
    if (!actual.startsWith(parent)) {
      throw StateError('Unexpected cache-test cleanup path');
    }
    await for (final file in documents.list(followLinks: false)) {
      if (file is File) {
        await file.delete();
      } else {
        throw StateError('Unexpected entry in controlled test directory');
      }
    }
    await documents.delete();
  });

  Map<String, dynamic> fixture(String title) => <String, dynamic>{
    'data': [
      <String, dynamic>{
        'id': 'kd-cache-1',
        'title': title,
        'category': 'conference',
        'category_label': 'Conference',
        'start': '2027-02-12T10:00:00Z',
        'timezone': 'Europe/London',
        'venue': 'Hall',
        'city': 'London',
        'country': 'GB',
        'country_name': 'United Kingdom',
        'summary': 'A Kindred event.',
      },
    ],
    'pagination': {'page': 1, 'limit': 12, 'total': 1, 'has_more': false},
    'attribution': 'Powered by Kindred (https://www.kindredoo.com)',
  };

  HttpCatalogueRepository repo(
    Future<http.Response> Function(http.Request) response,
  ) {
    final client = MockClient((request) async {
      expect(request.url.scheme, 'https');
      expect(request.headers['Authorization'], 'Bearer session-token');
      return response(request);
    });
    final store = JsonStore(h.store.prefs, directory: () async => documents);
    return HttpCatalogueRepository(
      ApiClient(
        client,
        host: 'backend.example.test',
        store: h.secure,
        protected: true,
      ),
      store,
    );
  }

  test(
    'File cache survives repository restart and retains the last successful response',
    () async {
      final first = repo(
        (_) async => http.Response(jsonEncode(fixture('First title')), 200),
      );
      await first.search(const CatalogueQuery());
      final updated = repo(
        (_) async => http.Response(jsonEncode(fixture('Updated title')), 200),
      );
      final online = await updated.search(const CatalogueQuery());
      expect(online.savedAt.isUtc, isTrue);
      expect(online.attribution, contains('Kindred'));
      final restarted = repo(
        (_) async => throw const SocketException('offline'),
      );
      final fallback = await restarted.search(const CatalogueQuery());
      expect(fallback.stale, isTrue);
      expect(fallback.items.single.title, 'Updated title');
      expect(fallback.savedAt.isAtSameMomentAs(online.savedAt), isTrue);
    },
  );

  test(
    'Offline without any file cache stays a genuine connection error',
    () async {
      final offline = repo((_) async => throw const SocketException('offline'));
      await expectLater(
        offline.search(const CatalogueQuery()),
        throwsA(isA<NoConnectionException>()),
      );
    },
  );

  test(
    'Server, auth, and rate-limit failures do not silently serve cached data',
    () async {
      await repo(
        (_) async => http.Response(jsonEncode(fixture('Valid')), 200),
      ).search(const CatalogueQuery());
      await expectLater(
        repo(
          (_) async => http.Response('{}', 503),
        ).search(const CatalogueQuery()),
        throwsA(isA<ServerException>()),
      );
      await expectLater(
        repo(
          (_) async => http.Response('{}', 401),
        ).search(const CatalogueQuery()),
        throwsA(isA<UnauthorizedException>()),
      );
      await expectLater(
        repo(
          (_) async => http.Response('', 429, headers: {'retry-after': '15'}),
        ).search(const CatalogueQuery()),
        throwsA(isA<RateLimitException>()),
      );
    },
  );

  test(
    'Malformed nested JSON is reported as a bad response instead of stale success',
    () async {
      final bad = fixture('Valid');
      final events = bad['data'] as List;
      (events.first as Map<String, dynamic>)['title'] = 5;
      await expectLater(
        repo(
          (_) async => http.Response(jsonEncode(bad), 200),
        ).search(const CatalogueQuery()),
        throwsA(isA<BadResponseException>()),
      );
    },
  );

  test('Catalogue detail maps malformed JSON and 404 properly', () async {
    await expectLater(
      repo(
        (_) async => http.Response('{"data":{"id":1}}', 200),
      ).getById('kd-1'),
      throwsA(isA<BadResponseException>()),
    );
    await expectLater(
      repo((_) async => http.Response('{}', 404)).getById('missing'),
      throwsA(isA<NotFoundException>()),
    );
  });
}
