import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AppTheme {
  final String id;
  final String name;
  final Color bg;
  final Color cardBg;
  final Color cardHighBg;
  final Color surfaceVariant;
  final Color primary;
  final Color primaryDark;
  final Color secondary;
  final Color tertiary;
  final Color text;
  final Color textSub;
  final Color border;
  final Color navActiveBg;
  final Color navActiveBorder;
  final Color navActiveText;
  final bool isDark;

  const AppTheme({
    required this.id,
    required this.name,
    required this.bg,
    required this.cardBg,
    required this.cardHighBg,
    required this.surfaceVariant,
    required this.primary,
    required this.primaryDark,
    required this.secondary,
    required this.tertiary,
    required this.text,
    required this.textSub,
    required this.border,
    required this.navActiveBg,
    required this.navActiveBorder,
    required this.navActiveText,
    required this.isDark,
  });

  static const dark = AppTheme(
    id: 'dark',
    name: 'Dark',
    bg: Color(0xFF0e0e0e),
    cardBg: Color(0xFF1a1a1a),
    cardHighBg: Color(0xFF20201f),
    surfaceVariant: Color(0xFF262626),
    primary: Color(0xFFff906a),
    primaryDark: Color(0xFF591700),
    secondary: Color(0xFFfc7d75),
    tertiary: Color(0xFFf5b2ff),
    text: Colors.white,
    textSub: Color(0xFFadaaaa),
    border: Color(0xFF333333),
    navActiveBg: Color(0xFF2a1815),
    navActiveBorder: Color(0xFFff906a),
    navActiveText: Color(0xFFff906a),
    isDark: true,
  );

  static const light = AppTheme(
    id: 'light',
    name: 'Light',
    bg: Color(0xFFf5f4f4),
    cardBg: Color(0xFFffffff),
    cardHighBg: Color(0xFFf0eeee),
    surfaceVariant: Color(0xFFe3e0e0),
    primary: Color(0xFFc94f20),
    primaryDark: Color(0xFFfff0eb),
    secondary: Color(0xFFc94040),
    tertiary: Color(0xFF9c27b0),
    text: Color(0xFF1a1a1a),
    textSub: Color(0xFF6b6868),
    border: Color(0xFFd4d0d0),
    navActiveBg: Color(0xFFFFECE5),
    navActiveBorder: Color(0xFFc94f20),
    navActiveText: Color(0xFFc94f20),
    isDark: false,
  );

  static const midnight = AppTheme(
    id: 'midnight',
    name: 'Midnight',
    bg: Color(0xFF000000),
    cardBg: Color(0xFF0d0d0d),
    cardHighBg: Color(0xFF141414),
    surfaceVariant: Color(0xFF1c1c1c),
    primary: Color(0xFF7c6aff),
    primaryDark: Color(0xFF1a0050),
    secondary: Color(0xFFa78bfa),
    tertiary: Color(0xFFf0abfc),
    text: Colors.white,
    textSub: Color(0xFF888888),
    border: Color(0xFF2a2a2a),
    navActiveBg: Color(0xFF1a1738),
    navActiveBorder: Color(0xFF7c6aff),
    navActiveText: Color(0xFF7c6aff),
    isDark: true,
  );

  static const aura = AppTheme(
    id: 'aura',
    name: 'Aura',
    bg: Color(0xFF0f0a1e),
    cardBg: Color(0xFF1a1230),
    cardHighBg: Color(0xFF221840),
    surfaceVariant: Color(0xFF2e2050),
    primary: Color(0xFFd946ef),
    primaryDark: Color(0xFF3b0048),
    secondary: Color(0xFFa855f7),
    tertiary: Color(0xFFfb923c),
    text: Colors.white,
    textSub: Color(0xFFb09ec0),
    border: Color(0xFF3d2a60),
    navActiveBg: Color(0xFF321448),
    navActiveBorder: Color(0xFFd946ef),
    navActiveText: Color(0xFFd946ef),
    isDark: true,
  );

  static const List<AppTheme> all = [dark, light, midnight, aura];

  static AppTheme fromId(String id) {
    switch (id) {
      case 'light':
        return light;
      case 'midnight':
        return midnight;
      case 'aura':
        return aura;
      case 'dark':
      default:
        return dark;
    }
  }
}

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
