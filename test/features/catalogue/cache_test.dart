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
  Map<String, dynamic> fixture(String title) => {
    '_embedded': {
      'events': [
        {
          'id': 'cache-event',
          'name': title,
          'dates': {
            'start': {'dateTime': '2027-02-12T10:00:00Z'},
          },
          '_embedded': {
            'venues': [
              {
                'name': 'Hall',
                'city': {'name': 'London'},
              },
            ],
          },
        },
      ],
    },
    'page': {'number': 0, 'totalPages': 1},
  };
  HttpCatalogueRepository repo(
    Future<http.Response> Function(http.Request) response,
  ) {
    final client = MockClient((request) async {
      expect(request.url.scheme, 'https');
      expect(request.url.queryParameters['apikey'], 'unit-test-only');
      return response(request);
    });
    final store = JsonStore(h.store.prefs, directory: () async => documents);
    return HttpCatalogueRepository(
      ApiClient(client, host: 'example.com', store: h.secure),
      store,
      apiKey: 'unit-test-only',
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
    'A server failure does not silently replace the response with cached data',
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
    },
  );
  test(
    'Malformed nested JSON is reported as a bad response instead of stale success',
    () async {
      final bad = fixture('Valid');
      final events =
          (bad['_embedded'] as Map<String, dynamic>)['events'] as List;
      (events.first as Map<String, dynamic>)['name'] = 5;
      await expectLater(
        repo(
          (_) async => http.Response(jsonEncode(bad), 200),
        ).search(const CatalogueQuery()),
        throwsA(isA<BadResponseException>()),
      );
    },
  );
}
