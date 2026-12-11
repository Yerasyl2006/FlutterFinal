import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qadam_events/features/community/domain/community_item.dart';
import 'package:qadam_events/features/community/presentation/comments_screen.dart';
import 'package:qadam_events/features/community/presentation/community_feed.dart';
import 'package:qadam_events/core/api/api_exception.dart';
import '../../support/harness.dart';

void main() {
  late Harness h;
  setUp(() async {
    h = Harness();
    await h.init();
  });
  tearDown(() => h.dispose());

  test('Community item round trip', () {
    final item = CommunityItem(
      id: 'p',
      kind: 'post',
      authorId: 'a',
      author: 'A',
      text: 'Hello',
      createdAt: DateTime.utc(2026),
    );
    expect(CommunityItem.fromJson(item.toJson()).toJson(), item.toJson());
  });
  test(
    'Community wrong text rejected',
    () => expect(
      () => CommunityItem.fromJson({
        'id': 'p',
        'kind': 'post',
        'authorId': 'a',
        'author': 'A',
        'text': 4,
        'createdAt': '2026-01-01',
      }),
      throwsA(isA<TypeError>()),
    ),
  );
  test('Community offline and retry', () async {
    h.communityRepo.failNext = const NoConnectionException();
    expect(await h.community.load(), isFalse);
    expect(await h.community.load(), isTrue);
  });
  testWidgets('Community posts render repository data', (tester) async {
    await tester.pumpWidget(
      h.wrap(
        const Scaffold(body: SingleChildScrollView(child: CommunityFeed())),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Mira Chen'), findsOneWidget);
  });
  testWidgets('Comments have a genuine empty state', (tester) async {
    await tester.pumpWidget(h.wrap(const CommentsScreen(parentId: 'post-1')));
    await tester.pumpAndSettle();
    expect(find.text('Be the first to say hello'), findsOneWidget);
  });
}
