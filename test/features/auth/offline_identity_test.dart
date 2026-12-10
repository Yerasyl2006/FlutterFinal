import 'dart:convert';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:qadam_events/core/api/api_client.dart';
import 'package:qadam_events/core/api/api_exception.dart';
import 'package:qadam_events/features/auth/data/http_auth_repository.dart';
import '../../support/harness.dart';

void main() {
  late Harness h;
  setUp(() async {
    h = Harness();
    await h.init();
    await h.secure.write('test-session');
  });
  tearDown(() => h.dispose());
  HttpAuthRepository repo({bool offline = false, bool revoked = false}) {
    final client = MockClient((request) async {
      if (offline) throw const SocketException('offline');
      return revoked
          ? http.Response('{}', 401)
          : http.Response(jsonEncode(Harness.organizer.toJson()), 200);
    });
    final api = ApiClient(
      client,
      host: 'example.com',
      store: h.secure,
      protected: true,
    );
    return HttpAuthRepository(api, api, h.secure, h.store);
  }

  test(
    'Live session can reopen offline using its previously verified identity',
    () async {
      expect((await repo().restore())?.id, Harness.organizer.id);
      expect((await repo(offline: true).restore())?.id, Harness.organizer.id);
      expect(
        jsonEncode(h.store.read('live_identity')),
        isNot(contains('test-session')),
      );
    },
  );
  test(
    'An identity cached for another token cannot be reused offline',
    () async {
      await repo().restore();
      await h.secure.write('different-session');
      await expectLater(
        repo(offline: true).restore(),
        throwsA(isA<NoConnectionException>()),
      );
    },
  );
  test('Revocation deletes both secure session and cached identity', () async {
    await repo().restore();
    expect(await repo(revoked: true).restore(), isNull);
    expect(await h.secure.read(), isNull);
    expect(h.store.read('live_identity'), isNull);
  });
  test(
    'Offline without verified cached identity remains an honest error',
    () async {
      await expectLater(
        repo(offline: true).restore(),
        throwsA(isA<NoConnectionException>()),
      );
    },
  );
}
