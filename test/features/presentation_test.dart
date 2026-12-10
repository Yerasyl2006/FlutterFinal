import 'package:flutter/services.dart';
import 'package:qadam_events/features/registration/presentation/scanner_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qadam_events/core/api/api_exception.dart';
import 'package:qadam_events/core/navigation/app_shell.dart';
import 'package:qadam_events/core/widgets/async_view.dart';
import 'package:qadam_events/features/auth/presentation/login_screen.dart';
import 'package:qadam_events/features/catalogue/presentation/explore_screen.dart';
import 'package:qadam_events/features/catalogue/data/demo_events.dart';
import 'package:qadam_events/features/create_event/presentation/create_event_screen.dart';
import 'package:qadam_events/features/event_details/presentation/event_details_screen.dart';
import 'package:qadam_events/features/profile/presentation/profile_screen.dart';
import 'package:qadam_events/features/settings/presentation/settings_screen.dart';
import 'package:qadam_events/features/community/presentation/community_feed.dart';
import 'package:qadam_events/features/community/presentation/comments_screen.dart';
import 'package:qadam_events/features/chat/presentation/chat_screen.dart';
import 'package:qadam_events/features/registration/presentation/ticket_screen.dart';
import 'package:qadam_events/features/registration/domain/registration.dart';
import 'package:qadam_events/features/reels/presentation/reels_screen.dart';
import 'package:qadam_events/features/about/presentation/about_screen.dart';
import 'package:qadam_events/main.dart';
import '../support/harness.dart';

void main() {
  late Harness h;
  setUp(() async {
    h = Harness();
    await h.init();
  });
  tearDown(() => h.dispose());
  testWidgets('Auth gate displays login without a session', (tester) async {
    h.auth.user = null;
    await tester.pumpWidget(h.wrap(const AuthGate()));
    await tester.pumpAndSettle();
    expect(find.text('Welcome back.'), findsOneWidget);
  });
  testWidgets('Login validates next to fields', (tester) async {
    await tester.pumpWidget(h.wrap(const LoginScreen()));
    await tester.tap(find.text('Let’s go'));
    await tester.pump();
    expect(find.text('Enter a valid email.'), findsOneWidget);
    expect(find.text('Use at least 8 characters.'), findsOneWidget);
  });
  testWidgets('Catalogue displays offline error and working Retry', (
    tester,
  ) async {
    h.catalogueRepo.failNext = const NoConnectionException();
    await h.catalogue.load();
    await tester.pumpWidget(h.wrap(const ExploreScreen()));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Retry').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Retry').first);
    await tester.pumpAndSettle();
    expect(h.catalogue.error, isNull);
    expect(find.text('Build the next big thing'), findsWidgets);
  });
  testWidgets('My Events displays 503 error and working Retry', (tester) async {
    h.eventRepo.failNext = const ServerException(503);
    await h.events.load();
    await tester.pumpWidget(h.wrap(const ProfileScreen()));
    await tester.pumpAndSettle();
    expect(find.textContaining('503'), findsOneWidget);
    await tester.ensureVisible(find.text('Retry'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();
    expect(h.events.error, isNull);
  });
  testWidgets('Shared empty state offers action', (tester) async {
    var tapped = false;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: AsyncView(
            busy: false,
            error: null,
            empty: true,
            retry: () => tapped = true,
            child: const Text('Data'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Explore events'));
    expect(tapped, isTrue);
  });
  testWidgets('Shared loading state is visible', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: AsyncView(
          busy: true,
          error: null,
          empty: true,
          retry: _noop,
          child: SizedBox(),
        ),
      ),
    );
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
  });
  testWidgets('Unverified users see organizer verification', (tester) async {
    h.auth.user = Harness.student;
    await tester.pumpWidget(h.wrap(const CreateEventScreen()));
    await tester.pumpAndSettle();
    expect(find.text('Request organizer verification'), findsOneWidget);
    expect(find.text('Submit for review'), findsNothing);
  });
  testWidgets('Submit button is disabled while saving', (tester) async {
    h.events.busy = true;
    await tester.pumpWidget(h.wrap(const CreateEventScreen()));
    await tester.pump();
    final button = tester.widget<FilledButton>(
      find
          .ancestor(
            of: find.text('Saving…'),
            matching: find.byWidgetPredicate((w) => w is FilledButton),
          )
          .first,
    );
    expect(button.onPressed, isNull);
  });
  testWidgets('Event form preserves fields when switching tabs', (
    tester,
  ) async {
    await tester.pumpWidget(h.wrap(const AppShell()));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Create').last);
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Event title'),
      'My draft',
    );
    await tester.tap(find.text('Explore').last);
    await tester.pumpAndSettle();
    expect(find.text('Discard your changes?'), findsNothing);
    await tester.tap(find.text('Create').last);
    await tester.pumpAndSettle();
    expect(find.text('My draft'), findsOneWidget);
  });
  testWidgets('Event details render nested venue', (tester) async {
    await tester.pumpWidget(
      h.wrap(EventDetailsScreen(event: DemoEvents.all.first)),
    );
    await tester.pumpAndSettle();
    expect(find.text('Smart.Point'), findsOneWidget);
    expect(find.textContaining('Almaty'), findsWidgets);
  });
  testWidgets('Settings exposes persistent dark mode', (tester) async {
    await tester.pumpWidget(h.wrap(const SettingsScreen()));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(Switch).first);
    await tester.pumpAndSettle();
    expect(h.settings.dark, isTrue);
  });
  testWidgets('Community posts render repository data', (tester) async {
    await tester.pumpWidget(
      h.wrap(
        const Scaffold(body: SingleChildScrollView(child: CommunityFeed())),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Mira Chen'), findsOneWidget);
  });
  testWidgets('Comments have a genuine empty state', (tester) async {
    await tester.pumpWidget(h.wrap(const CommentsScreen(parentId: 'post-1')));
    await tester.pumpAndSettle();
    expect(find.text('Be the first to say hello'), findsOneWidget);
  });
  testWidgets('Chat refuses unregistered participants', (tester) async {
    await tester.pumpWidget(h.wrap(ChatScreen(event: DemoEvents.all.first)));
    await tester.pumpAndSettle();
    expect(
      find.text('Register for this event to join the group.'),
      findsOneWidget,
    );
    await tester.pumpWidget(const SizedBox());
  });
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
  testWidgets('Inactive Reels shows controls without fetching network video', (
    tester,
  ) async {
    await tester.pumpWidget(h.wrap(const ReelsScreen(active: false)));
    await tester.pumpAndSettle();
    expect(find.text('For you'), findsOneWidget);
    expect(find.text('Discover event'), findsWidgets);
  });

  testWidgets(
    'Changing Reel categories returns the visible feed to its first video',
    (tester) async {
      await tester.pumpWidget(h.wrap(const ReelsScreen(active: false)));
      await tester.pumpAndSettle();
      await tester.drag(find.byType(PageView), const Offset(0, -550));
      await tester.pumpAndSettle();
      expect(
        find
            .text(
              'Make room for ideas worth sharing. Meet the builders of tomorrow.',
            )
            .hitTestable(),
        findsOneWidget,
      );
      await tester.tap(find.text('Events'));
      await tester.pumpAndSettle();
      expect(
        find
            .text('A little spark. A big idea. Your next chapter starts here.')
            .hitTestable(),
        findsOneWidget,
      );
    },
  );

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

  testWidgets(
    'A successful create opens My Events even if Profile was showing Settings and Saves',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(800, 1100));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final saved = DemoEvents.all.first.copyWith(
        id: 'navigation-result',
        title: 'Organizer save result',
      );
      h.events.items = [saved];
      await tester.pumpWidget(h.wrap(const AppShell()));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Profile').last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('SAVES'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Settings'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Create').last);
      await tester.pumpAndSettle();
      tester
          .widget<CreateEventScreen>(find.byType(CreateEventScreen))
          .onSaved
          ?.call(saved);
      await tester.pumpAndSettle();
      expect(find.text('Make yourself at home'), findsNothing);
      expect(find.text('Organizer save result'), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
    },
  );
  testWidgets('About exposes environment and host', (tester) async {
    await tester.pumpWidget(h.wrap(const AboutScreen()));
    await tester.pumpAndSettle();
    expect(find.text('Catalogue API host'), findsOneWidget);
    expect(find.text('app.ticketmaster.com'), findsOneWidget);
  });
  testWidgets('Catalogue remains usable at 360px and largest font', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(360, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      h.wrap(
        MediaQuery(
          data: const MediaQueryData(textScaler: TextScaler.linear(2)),
          child: const ExploreScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
  testWidgets('Details adapt at tablet width', (tester) async {
    await tester.binding.setSurfaceSize(const Size(900, 1100));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      h.wrap(EventDetailsScreen(event: DemoEvents.all.first)),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}

void _noop() {}
