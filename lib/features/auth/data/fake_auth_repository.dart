import 'dart:convert';
import 'package:crypto/crypto.dart';
import '../../../core/api/api_exception.dart';
import '../../../core/storage/json_store.dart';
import '../../../core/storage/secure_store.dart';
import '../domain/app_user.dart';
import '../domain/auth_repository.dart';

class FakeAuthRepository implements AuthRepository {
  FakeAuthRepository(this.store, this.secure);
  final JsonStore store;
  final SecureStore secure;
  ApiException? failNext;
  void _check() {
    final failure = failNext;
    failNext = null;
    if (failure != null) throw failure;
  }

  @override
  Future<AppUser?> restore() async {
    _check();
    final token = await secure.read();
    final json = store.read('demo_user');
    return token == 'qadam-demo-session' && json is Map<String, dynamic>
        ? AppUser.fromJson(json)
        : null;
  }

  @override
  Future<AppUser> login(String email, String password) async {
    _check();
    await Future<void>.delayed(const Duration(milliseconds: 250));
    final normalized = email.trim().toLowerCase();
    final accounts = store.read('demo_accounts') as Map<String, dynamic>? ?? {};
    final account = accounts[normalized] as Map<String, dynamic>?;
    final demo =
        {'organizer@qadam.demo', 'student@qadam.demo'}.contains(normalized) &&
        password == 'Qadam2026!';
    if (!demo &&
        (account == null ||
            account['hash'] !=
                sha256.convert(utf8.encode(password)).toString())) {
      throw const ClientException(
        'Demo credentials: organizer@qadam.demo or student@qadam.demo / Qadam2026!',
      );
    }
    final storedProfile =
        store.read('demo_profile_$normalized') as Map<String, dynamic>?;
    final user =
        storedProfile != null
            ? AppUser.fromJson(storedProfile)
            : !demo
            ? AppUser.fromJson(account?['user'] as Map<String, dynamic>)
            : AppUser(
              id:
                  normalized.startsWith('organizer')
                      ? 'organizer-1'
                      : 'student-1',
              name:
                  normalized.startsWith('organizer')
                      ? 'Alex Morgan'
                      : 'Sam Lee',
              email: normalized,
              verified: normalized.startsWith('organizer'),
            );
    await secure.write('qadam-demo-session');
    await store.write('demo_user', user.toJson());
    return user;
  }

  @override
  Future<AppUser> register(String name, String email, String password) async {
    _check();
    final normalized = email.trim().toLowerCase();
    final accounts = store.read('demo_accounts') as Map<String, dynamic>? ?? {};
    if (accounts.containsKey(normalized) ||
        {'organizer@qadam.demo', 'student@qadam.demo'}.contains(normalized)) {
      throw const ClientException('An account with this email already exists.');
    }
    final user = AppUser(id: 'demo-$normalized', name: name, email: normalized);
    accounts[normalized] = {
      'hash': sha256.convert(utf8.encode(password)).toString(),
      'user': user.toJson(),
    };
    await store.write('demo_accounts', accounts);
    await secure.write('qadam-demo-session');
    await store.write('demo_user', user.toJson());
    return user;
  }

  @override
  Future<AppUser> update(AppUser user) async {
    _check();
    await store.write('demo_user', user.toJson());
    await store.write('demo_profile_${user.email}', user.toJson());
    return user;
  }

  @override
  Future<void> requestVerification() async {
    _check();
    await store.write('demo_verification_requested', true);
  }

  @override
  Future<void> logout() async {
    await secure.clear();
    await store.prefs.remove('demo_user');
  }
}
