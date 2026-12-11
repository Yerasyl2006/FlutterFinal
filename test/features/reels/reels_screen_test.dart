import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qadam_events/core/api/api_exception.dart';
import 'package:qadam_events/features/reels/data/local_reels_loader.dart';
import 'package:qadam_events/features/reels/presentation/reels_screen.dart';
import '../../support/harness.dart';

void main() {
  late Harness h;
  setUp(() async {
    h = Harness();
    await h.init();
  });
  tearDown(() => h.dispose());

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
    'Reels fits iPhone 13 viewport, toggles Like/Save independently, and opens info sheet',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(390, 844));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(h.wrap(const ReelsScreen(active: false)));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      final reel = h.community.reels.first;
      expect(reel.likes, isEmpty);
      expect(reel.saves, isEmpty);

      await tester.tap(find.text('Discover event').first);
      await tester.pumpAndSettle();
      expect(find.byType(DraggableScrollableSheet), findsOneWidget);
      expect(find.text('View event'), findsOneWidget);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('Like').first);
      await tester.pumpAndSettle();
      expect(h.community.reels.first.likes, contains(Harness.organizer.id));
      expect(h.community.reels.first.saves, isEmpty);

      h.communityRepo.failNext = const NoConnectionException();
      await tester.tap(find.byTooltip('Save').first);
      await tester.pumpAndSettle();
      expect(h.community.reels.first.saves, isEmpty);
    },
  );
  test(
    'LocalReelsLoader safely scans assets/reels/videos without throwing',
    () async {
      final items = await LocalReelsLoader.discover();
      expect(items.every((e) => (e.media ?? '').endsWith('.mp4')), isTrue);
    },
  );
}
