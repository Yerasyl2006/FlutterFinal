import 'package:flutter_test/flutter_test.dart';
import 'package:qadam_events/core/api/api_exception.dart';
import 'package:qadam_events/features/auth/domain/app_user.dart';
import 'package:qadam_events/features/auth/presentation/auth_gate.dart';
import 'package:qadam_events/features/auth/presentation/login_screen.dart';
import '../../support/harness.dart';

void main() {
  late Harness h;
  setUp(() async {
    h = Harness();
    await h.init();
  });
  tearDown(() => h.dispose());

  test('User round trip preserves organizer status', () {
    const user = AppUser(id: 'a', name: 'A', email: 'a@b.c', verified: true);
    expect(AppUser.fromJson(user.toJson()).verified, isTrue);
  });
  test(
    'User invalid id rejected',
    () => expect(
      () => AppUser.fromJson({'id': 2, 'name': 'A', 'email': 'a@b.c'}),
      throwsA(isA<TypeError>()),
    ),
  );
  test('Forced session revocation bypasses an active auth request', () async {
    await h.secure.write('existing-session');
    h.auth.busy = true;
    await h.auth.expireSession();
    expect(h.auth.user, isNull);
    expect(await h.secure.hasToken(), isFalse);
    expect(h.auth.resolved, isTrue);
  });
  test('Forced session revocation is idempotent', () async {
    await h.auth.expireSession();
    await h.auth.expireSession();
    expect(h.auth.user, isNull);
    expect(await h.secure.hasToken(), isFalse);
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
  testWidgets('Auth gate displays login without a session', (tester) async {
    h.auth.user = null;
    await tester.pumpWidget(h.wrap(const AuthGate()));
    await tester.pumpAndSettle();
    expect(find.text('Welcome back.'), findsOneWidget);
  });
  testWidgets('Login validates next to fields', (tester) async {
    await tester.pumpWidget(h.wrap(const LoginScreen()));
    await tester.tap(find.text('Let’s go'));
    await tester.pump();
    expect(find.text('Enter a valid email.'), findsOneWidget);
    expect(find.text('Use at least 8 characters.'), findsOneWidget);
  });
}
