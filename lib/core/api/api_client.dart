import 'dart:async';
import 'dart:convert';
import 'dart:developer' as developer;
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import '../storage/secure_store.dart';
import 'api_exception.dart';

http.Client createHttpClient() => http.Client();

class ApiClient {
  ApiClient(
    this.client, {
    required this.host,
    required this.store,
    this.protected = false,
    this.onUnauthorized,
    this.timeout = const Duration(seconds: 10),
  });
  final http.Client client;
  final String host;
  final SecureStore store;
  final bool protected;
  final VoidCallback? onUnauthorized;
  final Duration timeout;
  Future<dynamic> send(
    String method,
    String path, {
    Map<String, String>? query,
    Object? body,
  }) async {
    if (host.isEmpty || host.contains('://') || host.contains('/')) {
      throw const ConfigurationException(
        'Configure a valid HTTPS API host in env/prod.json.',
      );
    }
    final timer = Stopwatch()..start();
    int? status;
    try {
      final request = http.Request(method, Uri.https(host, path, query));
      request.headers['Accept'] = 'application/json';
      if (protected) {
        final token = await store.read();
        if (token == null) throw const UnauthorizedException();
        request.headers['Authorization'] = 'Bearer $token';
      }
      if (body != null) {
        request.headers['Content-Type'] = 'application/json';
        request.body = jsonEncode(body);
      }
      final response = await (() async =>
              http.Response.fromStream(await client.send(request)))()
          .timeout(timeout);
      status = response.statusCode;
      if (status == 401) {
        onUnauthorized?.call();
        throw const UnauthorizedException();
      }
      if (status == 404) throw const NotFoundException();
      if (status == 429) {
        final retryAfter = int.tryParse(response.headers['retry-after'] ?? '');
        final detail = _errorDetail(response.body);
        throw RateLimitException(
          detail ??
              (retryAfter != null
                  ? 'Too many requests. Retry in ${retryAfter}s.'
                  : 'Too many requests. Please wait and retry.'),
          retryAfterSeconds: retryAfter,
        );
      }
      if (status >= 500) {
        throw ServerException(status, _errorDetail(response.body));
      }
      if (status >= 400) {
        throw ClientException(
          _errorDetail(response.body) ??
              'Request rejected ($status). Check your input.',
          status: status,
        );
      }
      if (method == 'POST' && status != 201 && status != 200) {
        throw const BadResponseException('POST: expected 201 or 200.');
      }
      if (method == 'DELETE' && status != 200 && status != 204) {
        throw const BadResponseException('DELETE: expected 200 or 204.');
      }
      if (response.body.isEmpty) return null;
      return jsonDecode(response.body);
    } on SocketException {
      throw const NoConnectionException();
    } on http.ClientException {
      throw const NoConnectionException();
    } on TimeoutException {
      throw const NoConnectionException();
    } on FormatException catch (error) {
      throw BadResponseException('JSON: ${error.message}');
    } finally {
      if (kDebugMode) {
        developer.log(
          '$method $path ${status ?? 'failed'} ${timer.elapsedMilliseconds}ms',
          name: 'api',
        );
      }
    }
  }

  String? _errorDetail(String rawBody) {
    if (rawBody.isEmpty) return null;
    try {
      final decoded = jsonDecode(rawBody);
      if (decoded is Map<String, dynamic> && decoded['error'] is String) {
        final message = (decoded['error'] as String).trim();
        return message.isEmpty ? null : message;
      }
    } on FormatException {
      return null;
    }
    return null;
  }
}
