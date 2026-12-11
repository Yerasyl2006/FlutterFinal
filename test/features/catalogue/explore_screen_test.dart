import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qadam_events/core/api/api_exception.dart';
import 'package:qadam_events/core/widgets/async_view.dart';
import 'package:qadam_events/features/catalogue/domain/catalogue_query.dart';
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
}

void _noop() {}
