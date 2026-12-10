import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qadam_events/features/auth/presentation/login_screen.dart';
import 'package:qadam_events/features/catalogue/data/demo_events.dart';
import 'package:qadam_events/features/event_details/presentation/event_details_screen.dart';
import '../test/support/harness.dart';
import 'package:qadam_events/core/navigation/app_shell.dart';

void main() {
  testWidgets('Render actual Flutter screens for documentation', (
    tester,
  ) async {
    await tester.runAsync(() async {
      final font = FontLoader('Inter')
        ..addFont(rootBundle.load('assets/fonts/Inter.ttf'));
      await font.load();
      final icons = FontLoader('MaterialIcons')
        ..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'));
      await icons.load();
    });
    await tester.binding.setSurfaceSize(const Size(430, 932));
    final h = Harness();
    await h.init();
    final key = GlobalKey();
    final screens = <String, Widget>{
      'login': const LoginScreen(),
      'explore': const AppShell(),
      'create': const AppShell(initialIndex: 0),
      'profile': const AppShell(initialIndex: 3),
      'details': EventDetailsScreen(event: DemoEvents.all.first),
    };
    for (final entry in screens.entries) {
      await tester.pumpWidget(
        RepaintBoundary(
          key: key,
          child: KeyedSubtree(
            key: ValueKey(entry.key),
            child: h.wrap(entry.value),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      final boundary =
          key.currentContext?.findRenderObject() as RenderRepaintBoundary;
      await tester.runAsync(() async {
        final image = await boundary.toImage(pixelRatio: 2);
        final data = await image.toByteData(format: ui.ImageByteFormat.png);
        if (data != null) {
          final file = File('docs/screenshots/${entry.key}.png');
          await file.parent.create(recursive: true);
          await file.writeAsBytes(data.buffer.asUint8List());
        }
        image.dispose();
      });
    }
    await tester.pumpWidget(const SizedBox());
    h.dispose();
    await tester.binding.setSurfaceSize(null);
  });
}
