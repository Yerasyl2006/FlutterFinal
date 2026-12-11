import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qadam_events/core/api/api_exception.dart';
import 'package:qadam_events/core/widgets/async_view.dart';
import 'package:qadam_events/core/widgets/event_card.dart';
import 'package:qadam_events/features/catalogue/domain/catalogue_query.dart';
import 'package:qadam_events/features/catalogue/presentation/explore_filter_bar.dart';
import 'package:qadam_events/features/catalogue/presentation/explore_screen.dart';
import '../../support/harness.dart';

void main() {
  late Harness h;
  setUp(() async {
    h = Harness();
    await h.init();
  });
  tearDown(() => h.dispose());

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
    expect(find.textContaining('Powered by Kindred'), findsOneWidget);
  });

  testWidgets('Explore filters by country and category through repository', (
    tester,
  ) async {
    await tester.pumpWidget(h.wrap(const ExploreScreen()));
    await tester.pumpAndSettle();
    h.catalogue.apply(const CatalogueQuery(country: 'NG'));
    await tester.pumpAndSettle();
    expect(h.catalogue.items, isNotEmpty);
    expect(h.catalogue.items.every((e) => e.venue.country == 'NG'), isTrue);
    expect(find.text('NG'), findsOneWidget);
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

  testWidgets(
    'Explore removes promotional headers, expands search, and resets filter via X on iPhone 13',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(390, 844));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(h.wrap(const ExploreScreen()));
      await tester.pumpAndSettle();

      expect(find.textContaining('Go where'), findsNothing);
      expect(find.textContaining('Find your people'), findsNothing);
      expect(find.text('Everywhere'), findsOneWidget);

      await tester.tap(find.byTooltip('Search'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'Founders');
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pumpAndSettle();
      expect(find.byTooltip('Close search'), findsOneWidget);

      await tester.tap(find.byTooltip('Close search'));
      await tester.pumpAndSettle();
      expect(find.byType(TextField), findsNothing);

      final barFinder = find.byType(ExploreFilterBar);
      final barRect = tester.getRect(barFinder);
      final forYouBeforeDx = tester.getTopLeft(find.text('For you')).dx;
      final popularBeforeDx = tester.getTopLeft(find.text('Popular')).dx;
      final upcomingBeforeDx = tester.getTopLeft(find.text('Upcoming')).dx;
      final nearbyBeforeDx = tester.getTopLeft(find.text('Nearby')).dx;

      await tester.tap(find.text('For you'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 120));
      // Mid-animation: neighbors are actively sliding right.
      expect(
        tester.getTopLeft(find.text('Popular')).dx,
        greaterThan(popularBeforeDx),
      );
      await tester.pumpAndSettle();

      expect(h.catalogue.query.feed, 'For you');
      final forYouAfterRect = tester.getRect(find.text('For you'));
      expect((forYouAfterRect.left - forYouBeforeDx).abs(), lessThan(1.0));

      final resetFinder = find.byTooltip('Reset filter');
      expect(resetFinder, findsOneWidget);
      expect(
        tester.getTopLeft(resetFinder).dx,
        greaterThanOrEqualTo(forYouAfterRect.right),
      );

      for (final other in ['Popular', 'Upcoming', 'Nearby']) {
        expect(
          tester.getTopLeft(find.text(other)).dx,
          greaterThanOrEqualTo(barRect.right),
        );
      }

      await tester.tap(resetFinder);
      await tester.pumpAndSettle();
      expect(h.catalogue.query.feed, '');
      expect(find.byTooltip('Reset filter'), findsNothing);
      expect(
        (tester.getTopLeft(find.text('Popular')).dx - popularBeforeDx).abs(),
        lessThan(1.0),
      );
      expect(
        (tester.getTopLeft(find.text('Upcoming')).dx - upcomingBeforeDx).abs(),
        lessThan(1.0),
      );
      expect(
        (tester.getTopLeft(find.text('Nearby')).dx - nearbyBeforeDx).abs(),
        lessThan(1.0),
      );

      await tester.tap(find.text('Popular'));
      await tester.pumpAndSettle();
      expect(h.catalogue.query.feed, 'Popular');
      expect(find.byTooltip('Reset filter'), findsOneWidget);
      expect(
        (tester.getTopLeft(find.text('Popular')).dx - popularBeforeDx).abs(),
        lessThan(1.0),
      );
      for (final other in ['For you', 'Upcoming', 'Nearby']) {
        expect(
          tester.getTopLeft(find.text(other)).dx,
          greaterThanOrEqualTo(barRect.right),
        );
      }

      await tester.tap(find.byTooltip('Reset filter'));
      await tester.pumpAndSettle();
      expect(h.catalogue.query.feed, '');
      expect(find.byTooltip('Reset filter'), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Explore preserves content, scroll position, and full card width without flickering on filter change',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(390, 844));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(h.wrap(const ExploreScreen()));
      await tester.pumpAndSettle();

      final list = tester.widget<ListView>(find.byType(ListView).first);
      final controller = list.controller!;
      controller.jumpTo(40);
      await tester.pump();
      expect(controller.offset, 40);

      final fullWidthCard = find.byType(EventCard).last;
      expect(tester.getSize(fullWidthCard).width, greaterThanOrEqualTo(360));

      await tester.tap(find.text('Popular'));
      await tester.pump();
      expect(find.text('A little quiet here'), findsNothing);
      expect(find.byType(EventCard), findsWidgets);
      expect(controller.offset, 40);

      await tester.pumpAndSettle();
      expect(controller.offset, 40);
      expect(find.text('A little quiet here'), findsNothing);

      await tester.tap(find.byTooltip('Reset filter'));
      await tester.pump();
      expect(find.text('A little quiet here'), findsNothing);
      expect(controller.offset, 40);
      await tester.pumpAndSettle();
      expect(controller.offset, 40);
    },
  );
}

void _noop() {}
