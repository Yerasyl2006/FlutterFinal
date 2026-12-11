import '../../../core/api/api_client.dart';
import '../../../core/api/api_exception.dart';
import '../../../core/env.dart';
import '../../../core/storage/json_store.dart';
import '../../../core/storage/live_media.dart';
import '../../../core/storage/secure_store.dart';
import '../domain/app_user.dart';
import '../domain/auth_repository.dart';

class HttpAuthRepository implements AuthRepository {
  HttpAuthRepository(this.public, this.api, this.secure, this.store);
  final ApiClient public, api;
  final SecureStore secure;
  final JsonStore store;
  String get _path => Env.backendPath;
  AppUser _parse(dynamic value) {
    try {
      return AppUser.fromJson(value as Map<String, dynamic>);
    } on TypeError catch (error) {
      throw BadResponseException('User field: $error');
    } on FormatException catch (error) {
      throw BadResponseException('User format: $error');
    }
  }

  Future<void> _cache(AppUser user) async {
    final fingerprint = await secure.tokenFingerprint();
    if (fingerprint != null) {
      await store.write('live_identity', {
        'fingerprint': fingerprint,
        'user': user.toJson(),
      });
    }
  }

  @override
  Future<AppUser?> restore() async {
    final fingerprint = await secure.tokenFingerprint();
    if (fingerprint == null) return null;
    try {
      final user = _parse(await api.send('GET', '$_path/me'));
      await _cache(user);
      return user;
    } on UnauthorizedException {
      await logout();
      return null;
    } on NoConnectionException {
      final cached = store.read('live_identity');
      // A cached profile may only accompany the exact session that cached it.
      if (cached is Map<String, dynamic> &&
          cached['fingerprint'] == fingerprint) {
        return _parse(cached['user']);
      }
      rethrow;
    }
  }

  Future<AppUser> _auth(String route, Map<String, String> body) async {
    final response = await public.send(
      'POST',
      '$_path/auth/$route',
      body: body,
    );
    await secure.saveFromAuthResponse(response);
    final user = _parse((response as Map<String, dynamic>)['user']);
    await _cache(user);
    return user;
  }

  @override
  Future<AppUser> login(String email, String password) =>
      _auth('login', {'email': email, 'password': password});
  @override
  Future<AppUser> register(String name, String email, String password) =>
      _auth('register', {'name': name, 'email': email, 'password': password});
  @override
  Future<AppUser> update(AppUser user) async {
    final body = user.toJson();
    body['photo'] = await LiveMedia.upload(api, user.photo);
    final saved = _parse(await api.send('PUT', '$_path/me', body: body));
    await _cache(saved);
    return saved;
  }

  @override
  Future<void> requestVerification() async {
    await api.send('POST', '$_path/verification-requests', body: {});
  }

  @override
  Future<void> logout() async {
    try {
      await secure.clear();
    } finally {
      await store.prefs.remove('live_identity');
    }
  }
}
