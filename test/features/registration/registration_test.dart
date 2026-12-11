import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:qadam_events/core/api/api_client.dart';
import 'package:qadam_events/core/api/api_exception.dart';
import 'package:qadam_events/features/catalogue/data/demo_events.dart';
import 'package:qadam_events/features/registration/data/http_registration_repository.dart';
import 'package:qadam_events/features/registration/domain/registered_event.dart';
import 'package:qadam_events/features/registration/domain/registration.dart';
import 'package:qadam_events/features/registration/presentation/scanner_screen.dart';
import 'package:qadam_events/features/registration/presentation/ticket_screen.dart';
import '../../support/harness.dart';

void main() {
  late Harness h;
  setUp(() async {
    h = Harness();
    await h.init();
    await h.secure.write('session');
  });
  tearDown(() => h.dispose());

  test('Registration round trip', () {
    final r = Registration(
      id: 'random',
      userId: 'u',
      eventId: 'demo-0',
      createdAt: DateTime.utc(2026),
    );
    expect(Registration.fromJson(r.toJson()).toJson(), r.toJson());
  });
  test(
    'Registration wrong user rejected',
    () => expect(
      () => Registration.fromJson({
        'id': 'r',
        'userId': 2,
        'eventId': 'e',
        'createdAt': '2026-01-01',
      }),
      throwsA(isA<TypeError>()),
    ),
  );
  test('Ticket payload contains no email or personal name', () {
    final r = Registration(
      id: 'random',
      userId: 'sam@example.com',
      eventId: 'demo-0',
      createdAt: DateTime.utc(2026),
    );
    expect(r.payload, 'qadam:v1:demo-0:random');
    expect(r.payload, isNot(contains('@')));
  });
  test('Join selects the correct event from the independent catalogue', () {
    final r = Registration(
      id: 'r',
      userId: 'u',
      eventId: DemoEvents.all[1].id,
      createdAt: DateTime.utc(2026),
    );
    final joined = RegisteredEvent.join(r, DemoEvents.all);
    expect(joined.event.id, DemoEvents.all[1].id);
    expect(joined.matches, isTrue);
  });
  test('Join rejects a registration whose catalogue item is gone', () {
    final r = Registration(
      id: 'r',
      userId: 'u',
      eventId: 'gone',
      createdAt: DateTime.utc(2026),
    );
    expect(
      () => RegisteredEvent.join(r, DemoEvents.all),
      throwsA(isA<NotFoundException>()),
    );
  });
  test(
    'Resource join matches registration with catalogue and detects mismatch',
    () {
      final event = DemoEvents.all.first;
      final matched = RegisteredEvent(
        Registration(
          id: 'r',
          userId: 'u',
          eventId: event.id,
          createdAt: DateTime.utc(2026),
        ),
        event,
      );
      expect(matched.matches, isTrue);
      expect(matched.title, event.title);
      final mismatched = RegisteredEvent(
        Registration(
          id: 'r',
          userId: 'u',
          eventId: 'wrong',
          createdAt: DateTime.utc(2026),
        ),
        event,
      );
      expect(mismatched.matches, isFalse);
    },
  );
  test('Registration offline and retry', () async {
    h.registrationRepo.failNext = const NoConnectionException();
    expect(await h.registrations.load(), isFalse);
    expect(await h.registrations.load(), isTrue);
    final created = await h.registrations.register(DemoEvents.all.first);
    expect(created, isNotNull);
    expect(h.registrations.forEvent(DemoEvents.all.first.id), isNotNull);
  });
  test(
    'HttpRegistrationRepository maps malformed JSON to BadResponseException',
    () async {
      final repo = HttpRegistrationRepository(
        ApiClient(
          MockClient((_) async => http.Response(jsonEncode({'id': 42}), 201)),
          host: 'example.com',
          store: h.secure,
          protected: true,
        ),
      );
      await expectLater(
        repo.register(DemoEvents.all.first, Harness.student),
        throwsA(isA<BadResponseException>()),
      );
    },
  );
  testWidgets('Ticket renders personal QR and event title', (tester) async {
    await tester.pumpWidget(
      h.wrap(
        TicketScreen(
          event: DemoEvents.all.first,
          registration: Registration(
            id: 'r',
            userId: 'u',
            eventId: 'demo-0',
            createdAt: DateTime.utc(2026),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('You’re on the list.'), findsOneWidget);
    expect(find.text(DemoEvents.all.first.title), findsOneWidget);
  });
  testWidgets(
    'Scanner exposes recoverable feedback if the camera request fails',
    (tester) async {
      const channel = MethodChannel('flutter.baseflow.com/permissions/methods');
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(
            channel,
            (call) async => throw PlatformException(code: 'camera_unavailable'),
          );
      addTearDown(
        () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(channel, null),
      );
      await tester.pumpWidget(
        h.wrap(ScannerScreen(event: DemoEvents.all.first)),
      );
      await tester.tap(find.text('Enable scanner'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Camera could not start.'), findsOneWidget);
      expect(find.text('Enable scanner'), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
    },
  );
}
