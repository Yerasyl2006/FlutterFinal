import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class SettingsNotifier extends ChangeNotifier {
  SettingsNotifier(this.prefs)
    : dark = prefs.getBool('dark') ?? false,
      category = prefs.getString('category') ?? '',
      notifications = prefs.getBool('notifications') ?? true;
  final SharedPreferences prefs;
  bool dark, notifications;
  String category;
  ThemeMode get themeMode => dark ? ThemeMode.dark : ThemeMode.light;
  Future<void> setDark(bool value) async {
    await prefs.setBool('dark', value);
    dark = value;
    notifyListeners();
  }

  Future<void> setCategory(String value) async {
    await prefs.setString('category', value);
    category = value;
    notifyListeners();
  }

  Future<void> setNotifications(bool value) async {
    await prefs.setBool('notifications', value);
    notifications = value;
    notifyListeners();
  }
}
