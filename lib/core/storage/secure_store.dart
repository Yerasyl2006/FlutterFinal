import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class SecureStore {
  SecureStore([FlutterSecureStorage? storage])
    : _storage = storage ?? const FlutterSecureStorage();
  final FlutterSecureStorage _storage;
  Future<String?> read() => _storage.read(key: 'qadam_token');
  Future<void> write(String token) =>
      _storage.write(key: 'qadam_token', value: token);
  Future<void> clear() => _storage.delete(key: 'qadam_token');
}
