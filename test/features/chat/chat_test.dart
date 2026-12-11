import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qadam_events/core/api/api_exception.dart';
import 'package:qadam_events/features/catalogue/data/demo_events.dart';
import 'package:qadam_events/features/chat/presentation/chat_notifier.dart';
import 'package:qadam_events/features/chat/presentation/chat_screen.dart';
import '../../support/harness.dart';

void main() {
  late Harness h;
  setUp(() async {
    h = Harness();
    await h.init();
  });
  tearDown(() => h.dispose());

  test(
    'Chat gates users without a registration and handles NoConnection',
    () async {
      final chat = ChatNotifier(
        h.communityRepo,
        h.registrationRepo,
        Harness.student.id,
        'demo-0',
      );
      expect(await chat.load(), isFalse);
      expect(chat.error, isA<ClientException>());
      await h.registrationRepo.register(DemoEvents.all.first, Harness.student);
      h.communityRepo.failNext = const NoConnectionException();
      expect(await chat.load(), isFalse);
      expect(chat.error, isA<NoConnectionException>());
      expect(await chat.load(), isTrue);
      expect(chat.error, isNull);
      chat.dispose();
    },
  );
  testWidgets('Chat refuses unregistered participants', (tester) async {
    await tester.pumpWidget(h.wrap(ChatScreen(event: DemoEvents.all.first)));
    await tester.pumpAndSettle();
    expect(
      find.text('Register for this event to join the group.'),
      findsOneWidget,
    );
    await tester.pumpWidget(const SizedBox());
  });
}
