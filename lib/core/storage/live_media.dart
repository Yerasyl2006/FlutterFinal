import 'dart:convert';
import 'package:image_picker/image_picker.dart';
import '../api/api_client.dart';
import '../api/api_exception.dart';
import '../env.dart';

abstract final class LiveMedia {
  static Future<String?> upload(ApiClient api, String? path) async {
    if (path == null || path.isEmpty) return path;
    if (Uri.tryParse(path)?.scheme == 'https') return path;
    final file = XFile(path);
    if (await file.length() > 5000000) {
      throw const ClientException('Choose an image smaller than 5 MB.');
    }
    final response = await api.send(
      'POST',
      '${Env.backendPath}/media',
      body: {'base64': base64Encode(await file.readAsBytes())},
    );
    if (response is! Map<String, dynamic> ||
        response['url'] is! String ||
        Uri.tryParse(response['url'] as String)?.scheme != 'https') {
      throw const BadResponseException('Media response: missing HTTPS url.');
    }
    return response['url'] as String;
  }
}
