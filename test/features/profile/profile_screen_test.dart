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
}
