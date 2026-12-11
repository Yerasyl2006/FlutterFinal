import 'package:flutter_test/flutter_test.dart';
import 'package:qadam_events/features/about/presentation/about_screen.dart';
import '../../support/harness.dart';

void main() {
  late Harness h;
  setUp(() async {
    h = Harness();
    await h.init();
  });
  tearDown(() => h.dispose());

  testWidgets(
    'About exposes Kindred source, Open-Meteo host, and environment',
    (tester) async {
      await tester.pumpWidget(h.wrap(const AboutScreen()));
      await tester.pumpAndSettle();
      expect(find.text('Catalogue source'), findsOneWidget);
      expect(find.text('Kindred Events (via Qadam backend)'), findsOneWidget);
      expect(find.text('Weather API host'), findsOneWidget);
      expect(find.text('api.open-meteo.com'), findsOneWidget);
    },
  );
}
