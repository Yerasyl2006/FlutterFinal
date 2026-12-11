import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qadam_events/core/navigation/app_shell.dart';
import 'package:qadam_events/features/create_event/presentation/create_event_screen.dart';
import '../../support/harness.dart';

void main() {
  late Harness h;
  setUp(() async {
    h = Harness();
    await h.init();
  });
  tearDown(() => h.dispose());

  testWidgets('Any signed-in user can access Create Event form directly', (
    tester,
  ) async {
    h.auth.user = Harness.student;
    await tester.pumpWidget(h.wrap(const CreateEventScreen()));
    await tester.pumpAndSettle();
    expect(find.text('Submit for review'), findsOneWidget);
    expect(find.text('Request organizer verification'), findsNothing);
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
  testWidgets('Dirty pushed form confirms before discarding via PopScope', (
    tester,
  ) async {
    await tester.pumpWidget(
      h.wrap(
        Builder(
          builder:
              (context) => Scaffold(
                body: Center(
                  child: FilledButton(
                    onPressed:
                        () => Navigator.push<void>(
                          context,
                          MaterialPageRoute<void>(
                            builder: (_) => const CreateEventScreen(),
                          ),
                        ),
                    child: const Text('Open form'),
                  ),
                ),
              ),
        ),
      ),
    );
    await tester.tap(find.text('Open form'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Event title'),
      'Unsaved draft',
    );
    await tester.pump();
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Discard your changes?'), findsOneWidget);
    await tester.tap(find.text('Discard'));
    await tester.pumpAndSettle();
    expect(find.text('Open form'), findsOneWidget);
  });
}
