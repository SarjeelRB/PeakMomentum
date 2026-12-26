import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../theme/app_theme.dart';

export '../theme/app_theme.dart';

class ThemeService extends ChangeNotifier {
  static final ThemeService instance = ThemeService._();
  ThemeService._();

  AppTheme _currentTheme = AppTheme.dark;
  bool _animationsEnabled = true;

  AppTheme get current => _currentTheme;
  bool get animationsEnabled => _animationsEnabled;

  Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    final savedId = prefs.getString('pm-theme') ?? 'dark';
    _currentTheme = AppTheme.fromId(savedId);
    _animationsEnabled = prefs.getBool('pm_animations') ?? true;
    notifyListeners();
  }

  Future<void> setTheme(String id) async {
    _currentTheme = AppTheme.fromId(id);
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('pm-theme', id);
  }

  Future<void> setAnimationsEnabled(bool enabled) async {
    _animationsEnabled = enabled;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('pm_animations', enabled);
  }
}
