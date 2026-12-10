import 'dart:developer' as developer;
import '../../../core/state/feature_notifier.dart';
import '../domain/app_user.dart';
import '../domain/auth_repository.dart';

class AuthNotifier extends FeatureNotifier {
  AuthNotifier(this.repository);
  final AuthRepository repository;
  AppUser? user;
  bool resolved = false;
  Future<void> restore() async {
    await run(() async {
      user = await repository.restore();
    });
    resolved = true;
    emit();
  }

  Future<bool> submit(String email, String password, {String? name}) =>
      run(() async {
        user =
            name == null
                ? await repository.login(email, password)
                : await repository.register(name, email, password);
      });
  Future<bool> update(AppUser value) => run(() async {
    user = await repository.update(value);
  });
  Future<bool> verify() => run(repository.requestVerification);
  Future<void> logout() async {
    await run(() async {
      await repository.logout();
      user = null;
    });
  }

  // Session revocation must bypass the normal in-flight operation guard.
  Future<void> expireSession() async {
    user = null;
    resolved = true;
    emit();
    try {
      await repository.logout();
    } catch (failure, stack) {
      developer.log(
        'Could not clear the revoked local session',
        error: failure,
        stackTrace: stack,
        name: 'auth',
      );
    }
  }
}
