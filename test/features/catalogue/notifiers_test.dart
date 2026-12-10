import 'package:flutter_test/flutter_test.dart';
import 'package:qadam_events/core/api/api_exception.dart';
import 'package:qadam_events/features/catalogue/data/demo_events.dart';
import 'package:qadam_events/features/chat/presentation/chat_notifier.dart';
import '../../support/harness.dart';

void main() {
  late Harness h;
  setUp(() async {
    h = Harness();
    await h.init();
  });
  tearDown(() => h.dispose());
  test('Catalogue loading transitions and data', () async {
    final transitions = <bool>[];
    h.catalogue.addListener(() => transitions.add(h.catalogue.busy));
    await h.catalogue.load();
    expect(transitions, [true, false]);
    expect(h.catalogue.items, isNotEmpty);
  });
  test('Catalogue no connection then retry succeeds', () async {
    h.catalogueRepo.failNext = const NoConnectionException();
    expect(await h.catalogue.load(), isFalse);
    expect(h.catalogue.error, isA<NoConnectionException>());
    expect(await h.catalogue.load(), isTrue);
    expect(h.catalogue.error, isNull);
  });
  test('Catalogue prevents duplicate requests', () async {
    h.catalogueRepo.delay = const Duration(milliseconds: 5);
    final first = h.catalogue.load();
    expect(await h.catalogue.load(), isFalse);
    await first;
  });
  test('Pagination grows list without resetting first page', () async {
    final first = h.catalogue.items.first.id;
    await h.catalogue.load(more: true);
    expect(h.catalogue.items.length, 12);
    expect(h.catalogue.items.first.id, first);
  });
  test('Disposed catalogue ignores notifications', () async {
    final local = Harness();
    await local.init();
    local.catalogueRepo.delay = const Duration(milliseconds: 5);
    final pending = local.catalogue.load();
    local.catalogue.dispose();
    expect(await pending, isFalse);
    local.auth.dispose();
    local.settings.dispose();
    local.events.dispose();
    local.community.dispose();
    local.registrations.dispose();
    local.favorites.dispose();
  });
  test('Collection no connection and retry', () async {
    h.eventRepo.failNext = const NoConnectionException();
    expect(await h.events.load(), isFalse);
    expect(h.events.error, isA<NoConnectionException>());
    expect(await h.events.load(), isTrue);
  });
  test('Favorites failure keeps previous server state', () async {
    await h.favorites.toggle(DemoEvents.all.first);
    h.favoritesRepo.failNext = const NoConnectionException();
    expect(await h.favorites.toggle(DemoEvents.all.first), isFalse);
    expect(h.favorites.saved.length, 1);
  });
  test('Community offline and retry', () async {
    h.communityRepo.failNext = const NoConnectionException();
    expect(await h.community.load(), isFalse);
    expect(await h.community.load(), isTrue);
  });
  test('Registration offline and retry', () async {
    h.registrationRepo.failNext = const NoConnectionException();
    expect(await h.registrations.load(), isFalse);
    expect(await h.registrations.load(), isTrue);
  });
  test('Chat gates users without a registration', () async {
    final chat = ChatNotifier(
      h.communityRepo,
      h.registrationRepo,
      Harness.student.id,
      'demo-0',
    );
    expect(await chat.load(), isFalse);
    expect(chat.error, isA<ClientException>());
    await h.registrationRepo.register(DemoEvents.all.first, Harness.student);
    expect(await chat.load(), isTrue);
    chat.dispose();
  });

  test('Forced session revocation bypasses an active auth request', () async {
    await h.secure.write('existing-session');
    h.auth.busy = true;
    await h.auth.expireSession();
    expect(h.auth.user, isNull);
    expect(await h.secure.read(), isNull);
    expect(h.auth.resolved, isTrue);
  });
  test('Forced session revocation is idempotent', () async {
    await h.auth.expireSession();
    await h.auth.expireSession();
    expect(h.auth.user, isNull);
    expect(await h.secure.read(), isNull);
  });
  test('Auth reports credential errors without signing in', () async {
    h.auth.user = null;
    expect(await h.auth.submit('bad@example.com', 'badpassword'), isFalse);
    expect(h.auth.user, isNull);
  });
  test('Auth controlled offline error and retry', () async {
    h.authRepo.failNext = const NoConnectionException();
    expect(await h.auth.submit('student@qadam.demo', 'Qadam2026!'), isFalse);
    expect(await h.auth.submit('student@qadam.demo', 'Qadam2026!'), isTrue);
  });
}
