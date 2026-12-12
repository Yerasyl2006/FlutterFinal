import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qadam_events/core/api/api_exception.dart';
import 'package:qadam_events/features/catalogue/data/demo_events.dart';
import 'package:qadam_events/features/event_details/presentation/event_details_screen.dart';
import '../../support/harness.dart';

void main() {
  late Harness h;
  setUp(() async {
    h = Harness();
    await h.init();
  });
  tearDown(() => h.dispose());

  testWidgets(
    'Event details render nested venue and weather forecast with Open-Meteo attribution',
    (tester) async {
      await tester.pumpWidget(
        h.wrap(EventDetailsScreen(event: DemoEvents.all.first)),
      );
      await tester.pumpAndSettle();
      expect(find.text('Smart.Point'), findsOneWidget);
      expect(find.textContaining('Almaty'), findsWidgets);
      expect(find.text('Weather in Almaty'), findsOneWidget);
      expect(find.text('Weather data by Open-Meteo'), findsOneWidget);
    },
  );

  testWidgets(
    'Event details display current weather only for today events and forecast only for future events',
    (tester) async {
      final now = DateTime.now().toUtc();
      final todayEvent = DemoEvents.all.first.copyWith(
        startAt: now,
        endAt: now.add(const Duration(hours: 2)),
      );
      await tester.pumpWidget(h.wrap(EventDetailsScreen(event: todayEvent)));
      await tester.pumpAndSettle();
      expect(find.textContaining('Feels like'), findsOneWidget);
      expect(find.textContaining('Humidity'), findsOneWidget);

      final farEvent = DemoEvents.all.first.copyWith(
        startAt: now.add(const Duration(days: 25)),
        endAt: now.add(const Duration(days: 25, hours: 2)),
      );
      await tester.pumpWidget(h.wrap(EventDetailsScreen(event: farEvent)));
      await tester.pumpAndSettle();
      expect(find.textContaining('within 16 days'), findsOneWidget);
      expect(find.textContaining('Feels like'), findsNothing);
    },
  );

  testWidgets('Event details weather section shows error and Retry', (
    tester,
  ) async {
    h.weatherRepo.failNext = const NoConnectionException();
    await tester.pumpWidget(
      h.wrap(EventDetailsScreen(event: DemoEvents.all.first)),
    );
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Retry'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();
    expect(find.text('Weather data by Open-Meteo'), findsOneWidget);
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

  testWidgets('Save and Like buttons operate independently while in flight', (
    tester,
  ) async {
    h.favoritesRepo.delay = const Duration(milliseconds: 60);
    await tester.pumpWidget(
      h.wrap(EventDetailsScreen(event: DemoEvents.all.first)),
    );
    await tester.pumpAndSettle();

    // OutlinedButton.icon uses a private subtype on older Flutter SDKs.
    // Match the button contract rather than its exact runtime type.
    Finder actionButton(String label) => find.ancestor(
      of: find.text(label),
      matching: find.byWidgetPredicate((widget) => widget is OutlinedButton),
    );

    final saveBtn = actionButton('Save');
    final likeBtn = actionButton('Like');
    await tester.ensureVisible(likeBtn);
    await tester.tap(likeBtn);
    await tester.pump(const Duration(milliseconds: 10));

    final optimisticLikedBtn = actionButton('Liked');
    expect(tester.widget<OutlinedButton>(saveBtn).onPressed, isNotNull);
    expect(tester.widget<OutlinedButton>(optimisticLikedBtn).onPressed, isNull);

    await tester.pumpAndSettle();
    expect(h.favorites.isLiked(DemoEvents.all.first), isTrue);
    expect(h.favorites.isSaved(DemoEvents.all.first), isFalse);
  });
}
