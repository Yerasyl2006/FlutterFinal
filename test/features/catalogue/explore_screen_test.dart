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
      final initialDx = <String, double>{
        for (final f in ExploreFilterBar.feeds)
          f: tester.getTopLeft(find.text(f)).dx,
      };
      expect(initialDx['For you']!, lessThan(initialDx['Popular']!));
      expect(initialDx['Popular']!, lessThan(initialDx['Upcoming']!));
      expect(initialDx['Upcoming']!, lessThan(initialDx['Nearby']!));

      // Verify no underline / bottom indicator exists inside ExploreFilterBar.
      expect(
        find.descendant(
          of: barFinder,
          matching: find.byWidgetPredicate(
            (w) =>
                w is AnimatedContainer &&
                w.constraints?.maxHeight != null &&
                w.constraints!.maxHeight <= 4,
          ),
        ),
        findsNothing,
      );

      // Avoid hitting the network on non-server feed changes.
      h.catalogueRepo.failNext = const NoConnectionException();

      for (final target in ExploreFilterBar.feeds) {
        await tester.tap(find.text(target));
        await tester.pump();
        // Intermediate frame (~170ms): selected moves left (if not first),
        // non-selected filters actively slide right and fade out.
        await tester.pump(const Duration(milliseconds: 170));
        if (target != 'For you') {
          expect(
            tester.getTopLeft(find.text(target)).dx,
            lessThan(initialDx[target]!),
          );
        }
        final firstOther = ExploreFilterBar.feeds.firstWhere(
          (f) => f != target,
        );
        expect(
          tester.getTopLeft(find.text(firstOther)).dx,
          greaterThan(initialDx[firstOther]!),
        );

        await tester.pumpAndSettle();
        expect(h.catalogue.query.feed, target);

        // Selected pill rests at the first (leftmost) slot; X sits to its right.
        final selectedPill = find.byKey(ValueKey('explore-filter-$target'));
        final selectedRect = tester.getRect(selectedPill);
        expect((selectedRect.left - barRect.left).abs(), lessThan(1.0));

        final resetFinder = find.byKey(const Key('explore-filter-reset'));
        expect(resetFinder, findsOneWidget);
        expect(
          tester.getTopLeft(resetFinder).dx,
          greaterThanOrEqualTo(selectedRect.right),
        );

        // All remaining pills moved completely outside visible viewport & faded out.
        for (final other in ExploreFilterBar.feeds.where((f) => f != target)) {
          final otherPill = find.byKey(ValueKey('explore-filter-$other'));
          expect(
            tester.getTopLeft(otherPill).dx,
            greaterThanOrEqualTo(barRect.right),
          );
          final opacityWidget = tester.widget<Opacity>(
            find
                .descendant(of: otherPill, matching: find.byType(Opacity))
                .first,
          );
          expect(opacityWidget.opacity, 0.0);
        }

        // Press X -> reverse animation restores every filter to exact original slot.
        await tester.tap(resetFinder);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 180));
        final returningPill = find.byKey(
          ValueKey('explore-filter-$firstOther'),
        );
        expect(
          tester.getTopLeft(returningPill).dx,
          greaterThan(initialDx[firstOther]!),
        );

        await tester.pumpAndSettle();
        expect(h.catalogue.query.feed, '');
        expect(find.byKey(const Key('explore-filter-reset')), findsNothing);
        for (final f in ExploreFilterBar.feeds) {
          expect(
            (tester.getTopLeft(find.text(f)).dx - initialDx[f]!).abs(),
            lessThan(1.0),
          );
        }
      }

      // No repository failure was triggered because feed switching didn't reload API.
      expect(h.catalogueRepo.failNext, isNotNull);
      h.catalogueRepo.failNext = null;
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
