import 'dart:async';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:qadam_events/core/api/api_client.dart';
import 'package:qadam_events/core/api/api_exception.dart';
import 'package:qadam_events/core/api/error_message.dart';
import '../support/harness.dart';

void main() {
  ApiClient client(
    MockClient mock, {
    bool protected = false,
    Duration? timeout,
  }) => ApiClient(
    mock,
    host: 'example.com',
    store: MemorySecureStore()..token = 'secret',
    protected: protected,
    timeout: timeout ?? const Duration(seconds: 10),
  );
  for (final status in [401, 404, 422, 429, 500, 503]) {
    test('HTTP $status maps to the correct exception', () async {
      final api = client(
        MockClient(
          (_) async => http.Response(
            '{"error":"Rate limited"}',
            status,
            headers: status == 429 ? {'retry-after': '45'} : const {},
          ),
        ),
      );
      final type = switch (status) {
        401 => isA<UnauthorizedException>(),
        404 => isA<NotFoundException>(),
        422 => isA<ClientException>(),
        429 => isA<RateLimitException>(),
        _ => isA<ServerException>(),
      };
      await expectLater(api.send('GET', '/events'), throwsA(type));
    });
  }
  test('429 parses Retry-After header when body lacks error message', () async {
    final api = client(
      MockClient(
        (_) async => http.Response('', 429, headers: {'retry-after': '30'}),
      ),
    );
    await expectLater(
      api.send('GET', '/events'),
      throwsA(
        isA<RateLimitException>()
            .having((e) => e.retryAfterSeconds, 'retryAfterSeconds', 30)
            .having((e) => e.message, 'message', contains('30s')),
      ),
    );
  });
  test('Socket exception maps to offline', () async {
    final api = client(
      MockClient((_) async => throw const SocketException('offline')),
    );
    await expectLater(
      api.send('GET', '/events'),
      throwsA(isA<NoConnectionException>()),
    );
  });
  test('Timeout maps to offline', () async {
    final api = client(
      MockClient((_) => Completer<http.Response>().future),
      timeout: const Duration(milliseconds: 1),
    );
    await expectLater(
      api.send('GET', '/events'),
      throwsA(isA<NoConnectionException>()),
    );
  });
  test('Malformed JSON maps to bad response', () async {
    final api = client(MockClient((_) async => http.Response('{bad', 200)));
    await expectLater(
      api.send('GET', '/events'),
      throwsA(isA<BadResponseException>()),
    );
  });
  test('Public API never receives Bearer credentials', () async {
    final api = client(
      MockClient((request) async {
        expect(request.url.scheme, 'https');
        expect(request.headers.containsKey('Authorization'), isFalse);
        return http.Response('{}', 200);
      }),
    );
    await api.send('GET', '/events');
  });
  test('Protected API receives Bearer and JSON POST', () async {
    final api = client(
      MockClient((request) async {
        expect(request.method, 'POST');
        expect(request.headers['Authorization'], 'Bearer secret');
        expect(request.headers['Content-Type'], 'application/json');
        expect(request.body, '{"title":"Event"}');
        return http.Response('{"id":"1"}', 201);
      }),
      protected: true,
    );
    expect(await api.send('POST', '/events', body: {'title': 'Event'}), {
      'id': '1',
    });
  });
  test('DELETE accepts 204 without attempting JSON decode', () async {
    final api = client(
      MockClient((request) async {
        expect(request.method, 'DELETE');
        return http.Response('', 204);
      }),
    );
    expect(await api.send('DELETE', '/events/1'), isNull);
  });
  test('401 triggers session callback', () async {
    var expired = false;
    final api = ApiClient(
      MockClient((_) async => http.Response('{}', 401)),
      host: 'example.com',
      store: MemorySecureStore(),
      onUnauthorized: () => expired = true,
    );
    await expectLater(
      api.send('GET', '/me'),
      throwsA(isA<UnauthorizedException>()),
    );
    expect(expired, isTrue);
  });
  test('Missing backend fails honestly', () async {
    final api = ApiClient(
      MockClient((_) async => http.Response('{}', 200)),
      host: '',
      store: MemorySecureStore(),
    );
    await expectLater(
      api.send('GET', '/events'),
      throwsA(isA<ConfigurationException>()),
    );
  });
  test('Every exception has a specific user message', () {
    for (final error in [
      const NoConnectionException(),
      const UnauthorizedException(),
      const NotFoundException(),
      const RateLimitException('Too many requests', retryAfterSeconds: 30),
      const ClientException('Invalid title'),
      const ServerException(503),
      const BadResponseException('field'),
      const ConfigurationException('Setup required'),
    ]) {
      expect(errorMessage(error), isNotEmpty);
    }
    expect(errorMessage(const ServerException(503)), contains('503'));
  });
}
