import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../theme/app_theme.dart';

export '../theme/app_theme.dart';

class ThemeService extends ChangeNotifier {
  static final ThemeService instance = ThemeService._();
  ThemeService._();

  AppTheme _currentTheme = AppTheme.dark;
  AppTheme get current => _currentTheme;

  Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    final savedId = prefs.getString('pm-theme') ?? 'dark';
    _currentTheme = AppTheme.fromId(savedId);
    notifyListeners();
  }

  Future<void> setTheme(String id) async {
    _currentTheme = AppTheme.fromId(id);
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('pm-theme', id);
  }
}
