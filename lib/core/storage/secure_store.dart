import 'dart:convert';
import 'package:crypto/crypto.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../api/api_exception.dart';

class SecureStore {
  SecureStore([FlutterSecureStorage? storage])
    : _storage = storage ?? const FlutterSecureStorage();
  final FlutterSecureStorage _storage;
  static const _demoToken = 'qadam-demo-session';
  Future<String?> read() => _storage.read(key: 'qadam_token');
  Future<void> write(String token) =>
      _storage.write(key: 'qadam_token', value: token);
  Future<void> clear() => _storage.delete(key: 'qadam_token');

  Future<bool> hasToken() async {
    final token = await read();
    return token != null && token.isNotEmpty;
  }

  Future<String?> tokenFingerprint() async {
    final token = await read();
    if (token == null || token.isEmpty) return null;
    return sha256.convert(utf8.encode(token)).toString();
  }

  Future<void> saveDemoSession() => write(_demoToken);

  Future<void> saveFromAuthResponse(dynamic response) async {
    if (response is! Map<String, dynamic> ||
        response['token'] is! String ||
        (response['token'] as String).isEmpty) {
      throw const BadResponseException('Auth response: missing token.');
    }
    await write(response['token'] as String);
  }
}
