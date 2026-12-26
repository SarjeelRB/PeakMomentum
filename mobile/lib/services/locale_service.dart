import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../l10n/app_localizations.dart';

class LocaleService extends ChangeNotifier {
  LocaleService._();
  static final LocaleService instance = LocaleService._();

  static const String _prefsKey = 'pm_locale';

  Locale _locale = const Locale('en');
  Locale get locale => _locale;

  String get currentLanguageName =>
      AppLocalizations.languageNames[_locale.languageCode] ?? 'English';

  static Locale normalize(String? code) {
    switch (code) {
      case 'hi':
        return const Locale('hi');
      case 'kn':
        return const Locale('kn');
      case 'en':
      default:
        return const Locale('en');
    }
  }

  Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString(_prefsKey);
    _locale = normalize(saved);
    notifyListeners();
  }

  Future<void> setLocale(Locale next) async {
    final normalized = normalize(next.languageCode);
    if (_locale == normalized) return;
    _locale = normalized;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_prefsKey, normalized.languageCode);
  }
}
