import 'app_user.dart';

abstract interface class AuthRepository {
  Future<AppUser?> restore();
  Future<AppUser> login(String email, String password);
  Future<AppUser> register(String name, String email, String password);
  Future<AppUser> update(AppUser user);
  Future<void> requestVerification();
  Future<void> logout();
}
