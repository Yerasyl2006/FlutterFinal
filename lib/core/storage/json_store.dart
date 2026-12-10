import 'dart:convert';
import 'dart:io';
import 'dart:developer' as developer;
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

class JsonStore {
  JsonStore(this.prefs, {Future<Directory> Function()? directory})
    : _directory = directory ?? getApplicationDocumentsDirectory;
  final Future<Directory> Function() _directory;
  final SharedPreferences prefs;
  dynamic read(String key) {
    final value = prefs.getString(key);
    if (value == null) return null;
    try {
      return jsonDecode(value);
    } on FormatException catch (error) {
      developer.log(
        'Invalid stored JSON',
        error: error.message,
        name: 'storage',
      );
      return null;
    }
  }

  Future<void> write(String key, Object value) async {
    await prefs.setString(key, jsonEncode(value));
  }

  Future<void> cache(String key, Object value) async {
    final dir = await _directory();
    final file = File('${dir.path}/qadam_$key.json');
    final temp = File('${file.path}.pending');
    await temp.writeAsString(jsonEncode(value), flush: true);
    await temp.rename(file.path);
  }

  Future<dynamic> cached(String key) async {
    final dir = await _directory();
    final file = File('${dir.path}/qadam_$key.json');
    if (!await file.exists()) return null;
    try {
      return jsonDecode(await file.readAsString());
    } on FormatException catch (error) {
      developer.log(
        'Invalid catalogue cache',
        error: error.message,
        name: 'storage',
      );
      return null;
    }
  }
}
