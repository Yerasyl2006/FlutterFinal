import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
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
}
