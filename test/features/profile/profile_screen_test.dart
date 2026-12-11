import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qadam_events/core/api/api_exception.dart';
import 'package:qadam_events/core/navigation/app_shell.dart';
import 'package:qadam_events/features/catalogue/data/demo_events.dart';
import 'package:qadam_events/features/create_event/presentation/create_event_screen.dart';
import 'package:qadam_events/features/profile/presentation/profile_screen.dart';
import '../../support/harness.dart';

void main() {
  late Harness h;
  setUp(() async {
    h = Harness();
    await h.init();
  });
  tearDown(() => h.dispose());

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
      await tester.tap(find.byTooltip('Saved'));
      await tester.pumpAndSettle();
      expect(find.text('Saved'), findsAtLeastNWidgets(1));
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
  testWidgets(
    'ProfileSectionBar animates active label switch cleanly at iPhone 13 width',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(390, 844));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(h.wrap(const ProfileScreen()));
      await tester.pumpAndSettle();

      expect(find.text('Your corner'), findsNothing);
      expect(find.text('My Events'), findsOneWidget);
      expect(find.text('SAVES'), findsNothing);

      final myEventsIconCenterX =
          tester.getCenter(find.byTooltip('My Events')).dx;
      final myEventsLabelCenterX = tester.getCenter(find.text('My Events')).dx;
      expect((myEventsLabelCenterX - myEventsIconCenterX).abs(), lessThan(1.0));

      await tester.tap(find.byTooltip('Saved'));
      await tester.pumpAndSettle();
      expect(find.text('Saved'), findsAtLeastNWidgets(1));
      final savedIconCenterX = tester.getCenter(find.byTooltip('Saved')).dx;
      final savedLabelCenterX = tester.getCenter(find.text('Saved').last).dx;
      expect((savedLabelCenterX - savedIconCenterX).abs(), lessThan(1.0));

      await tester.tap(find.byTooltip('Likes'));
      await tester.pumpAndSettle();
      expect(find.text('Likes'), findsOneWidget);

      await tester.tap(find.byTooltip('My Events'));
      await tester.pumpAndSettle();

      // Verify collapsing header shrinks avatar and keeps user name pinned.
      final expandedAvatarSize =
          tester.getSize(find.byType(CircleAvatar).first).width;
      expect(expandedAvatarSize, greaterThanOrEqualTo(70));

      await tester.drag(find.byType(CustomScrollView), const Offset(0, -400));
      await tester.pumpAndSettle();
      expect(
        tester.getSize(find.byType(CircleAvatar).first).width,
        lessThanOrEqualTo(38),
      );
      expect(
        tester.getTopLeft(find.text(Harness.organizer.name)).dy,
        lessThan(80),
      );

      await tester.drag(find.byType(CustomScrollView), const Offset(0, 400));
      await tester.pumpAndSettle();
      expect(
        tester.getSize(find.byType(CircleAvatar).first).width,
        greaterThanOrEqualTo(70),
      );
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets(
    'AppShell renders glass bottom bar and all 4 tabs cleanly at iPhone 13 width',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(390, 844));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(h.wrap(const AppShell()));
      await tester.pumpAndSettle();
      expect(find.byType(BackdropFilter), findsOneWidget);
      for (final tab in ['Create', 'Reels', 'Profile', 'Explore']) {
        await tester.tap(find.text(tab).last);
        await tester.pumpAndSettle();
      }
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    },
  );
}
