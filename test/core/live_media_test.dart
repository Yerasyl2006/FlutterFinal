import 'dart:convert';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:qadam_events/core/api/api_client.dart';
import 'package:qadam_events/core/api/api_exception.dart';
import 'package:qadam_events/core/storage/live_media.dart';
import '../support/harness.dart';

void main() {
  late Harness h;
  late Directory directory;
  setUp(() async {
    h = Harness();
    await h.init();
    directory = await Directory.systemTemp.createTemp('qadam-media-test-');
  });
  tearDown(() async {
    h.dispose();
    await directory.delete(recursive: true);
  });
  ApiClient api(http.Client client) => ApiClient(
    client,
    host: 'backend.example.test',
    store: h.secure,
    protected: true,
  );

  test('Existing HTTPS photo is reused without an upload request', () async {
    final client = MockClient(
      (_) async => throw StateError('Unexpected upload'),
    );
    expect(
      await LiveMedia.upload(api(client), 'https://example.test/photo.png'),
      'https://example.test/photo.png',
    );
    expect(await LiveMedia.upload(api(client), null), isNull);
  });
  test(
    'Local photo is uploaded with session and replaced by HTTPS URL',
    () async {
      await h.secure.write('test-session');
      final file = File('${directory.path}/photo.png');
      await file.writeAsBytes([137, 80, 78, 71]);
      final client = MockClient((request) async {
        expect(request.method, 'POST');
        expect(request.url.path, '/api/media');
        expect(request.headers['Authorization'], 'Bearer test-session');
        expect(
          base64Decode((jsonDecode(request.body) as Map)['base64'] as String),
          [137, 80, 78, 71],
        );
        return http.Response(
          '{"url":"https://backend.example.test/api/media/id"}',
          201,
        );
      });
      expect(
        await LiveMedia.upload(api(client), file.path),
        'https://backend.example.test/api/media/id',
      );
    },
  );
  test('An oversized image is rejected before sending it', () async {
    final file = File('${directory.path}/large.png');
    await file.writeAsBytes(List.filled(5000001, 0));
    final client = MockClient(
      (_) async => throw StateError('Unexpected upload'),
    );
    await expectLater(
      LiveMedia.upload(api(client), file.path),
      throwsA(isA<ClientException>()),
    );
  });
  test('A server media response without HTTPS is a bad response', () async {
    await h.secure.write('test-session');
    final file = File('${directory.path}/photo.png');
    await file.writeAsBytes([137, 80, 78, 71]);
    final client = MockClient(
      (_) async => http.Response('{"url":"http://unsafe.test/image"}', 201),
    );
    await expectLater(
      LiveMedia.upload(api(client), file.path),
      throwsA(isA<BadResponseException>()),
    );
  });
}
