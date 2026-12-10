// Explicit online check, excluded from the required fast offline suite.
// Run: flutter test tool/live_backend_test.dart --dart-define-from-file=env/live.local.json
import 'dart:convert';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:qadam_events/core/api/api_client.dart';
import 'package:qadam_events/core/api/api_exception.dart';
import 'package:qadam_events/core/env.dart';
import 'package:qadam_events/features/auth/data/http_auth_repository.dart';
import 'package:qadam_events/features/catalogue/domain/venue.dart';
import 'package:qadam_events/features/catalogue/domain/event.dart';
import 'package:qadam_events/features/community/data/http_community_repository.dart';
import 'package:qadam_events/features/community/domain/community_item.dart';
import 'package:qadam_events/features/favorites/data/http_favorites_repository.dart';
import 'package:qadam_events/features/my_events/data/http_personal_event_repository.dart';
import 'package:qadam_events/features/registration/data/http_registration_repository.dart';
import '../test/support/harness.dart';

class RealHttp extends HttpOverrides {}

class RecordedClient extends http.BaseClient {
  final delegate = http.Client();
  final calls = <Map<String, Object>>[];
  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    final response = await delegate.send(request);
    calls.add({
      'method': request.method,
      'path': request.url.path,
      'status': response.statusCode,
    });
    return response;
  }

  @override
  void close() => delegate.close();
}

void main() {
  test(
    'Actual Flutter repositories complete the HTTPS backend flow',
    () async {
      if (Env.useFakes || Env.backendHost.isEmpty) {
        fail('Run explicitly with the generated live environment.');
      }
      await HttpOverrides.runWithHttpOverrides(() async {
        final h = Harness();
        await h.init();
        final client = RecordedClient();
        final dir = await Directory.systemTemp.createTemp('qadam-live-smoke-');
        final public = ApiClient(
          client,
          host: Env.backendHost,
          store: h.secure,
        );
        var expired = false;
        final protected = ApiClient(
          client,
          host: Env.backendHost,
          store: h.secure,
          protected: true,
          onUnauthorized: () => expired = true,
        );
        final auth = HttpAuthRepository(public, protected, h.secure, h.store);
        final events = HttpPersonalEventRepository(protected);
        final favorites = HttpFavoritesRepository(protected);
        final registrations = HttpRegistrationRepository(protected);
        final community = HttpCommunityRepository(protected);
        Event? created;
        try {
          final user = await auth.login('organizer@qadam.demo', 'Qadam2026!');
          expect(user.verified, isTrue);
          expect((await auth.restore())?.id, user.id);
          expect(await events.getAll(user.id), isNotEmpty);
          final start = DateTime.now().toUtc().add(const Duration(days: 10));
          final photo = File('${dir.path}/pixel.png');
          await photo.writeAsBytes(
            base64Decode(
              'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mP8/x8AAwMCAO+aV6sAAAAASUVORK5CYII=',
            ),
          );
          created = await events.save(
            Event(
              id: '',
              title: 'HTTPS integration workshop',
              description:
                  'Actual network integration check; temporary demo item.',
              category: 'Workshop',
              startAt: start,
              endAt: start.add(const Duration(hours: 2)),
              venue: const Venue(name: 'Demo room', city: 'Almaty'),
              ownerId: user.id,
              organizer: user.name,
              cover: photo.path,
            ),
            user,
            creating: true,
          );
          expect(created.status, 'pending');
          expect(created.cover, startsWith('https://'));
          final image = await client.get(Uri.parse(created.cover ?? ''));
          expect(image.statusCode, 200);
          expect(image.headers['content-type'], 'image/png');
          final updated = await events.save(
            created.copyWith(title: 'Updated HTTPS workshop'),
            user,
            creating: false,
          );
          expect(updated.title, 'Updated HTTPS workshop');
          expect((await events.getById(created.id)).id, created.id);
          await favorites.toggle(user.id, updated, 'saves');
          expect(
            (await favorites.list(
              user.id,
              'saves',
            )).any((e) => e.id == created?.id),
            isTrue,
          );
          await favorites.toggle(user.id, updated, 'saves');
          final workshop = await events.getById('local-workshop');
          final existing = await registrations.list(user.id);
          final ticket =
              existing.where((r) => r.eventId == workshop.id).firstOrNull ??
              await registrations.register(workshop, user);
          expect(ticket.eventId, workshop.id);
          await expectLater(
            registrations.register(workshop, user),
            throwsA(isA<ClientException>()),
          );
          await community.create(
            CommunityItem(
              id: 'ignored-client-id',
              kind: 'message',
              authorId: user.id,
              author: user.name,
              text: 'Verified HTTPS group message',
              createdAt: DateTime.now().toUtc(),
              eventId: workshop.id,
              parentId: workshop.id,
            ),
          );
          expect(
            await community.list('message', parentId: workshop.id),
            isNotEmpty,
          );
          await events.delete(created, user);
          final deletedId = created.id;
          created = null;
          await expectLater(
            events.getById(deletedId),
            throwsA(isA<NotFoundException>()),
          );
          final logout = await client.post(
            Uri.https(Env.backendHost, '${Env.backendPath}/auth/logout'),
            headers: {'Authorization': 'Bearer ${await h.secure.read()}'},
          );
          expect(logout.statusCode, 204);
          await expectLater(
            protected.send('GET', '${Env.backendPath}/me'),
            throwsA(isA<UnauthorizedException>()),
          );
          expect(expired, isTrue);
          await auth.logout();
          final report = File('docs/validation/https-backend-smoke.json');
          await report.writeAsString(
            const JsonEncoder.withIndent('  ').convert({
              'checkedAt': DateTime.now().toUtc().toIso8601String(),
              'transport': 'HTTPS with normal certificate validation',
              'host': Env.backendHost,
              'target':
                  'Actual Flutter HTTP repositories and SQLite course backend',
              'publicCatalogue':
                  'Not part of this check; Ticketmaster key still required',
              'calls': client.calls,
              'passed': true,
            }),
          );
        } finally {
          if (created != null) {
            final current = await auth.restore();
            if (current != null) await events.delete(created, current);
          }
          client.close();
          h.dispose();
          await dir.delete(recursive: true);
        }
      }, RealHttp());
    },
    timeout: const Timeout(Duration(minutes: 3)),
  );
}
