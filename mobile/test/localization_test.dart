import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:peakmomentum/l10n/app_localizations.dart';
import 'package:peakmomentum/services/locale_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('AppLocalizations supports English, Hindi, and Kannada', () {
    expect(
      AppLocalizations.supportedLocales.map((l) => l.languageCode).toList(),
      ['en', 'hi', 'kn'],
    );
    expect(const AppLocalizations(Locale('en')).navHabits, 'Habits');
    expect(const AppLocalizations(Locale('hi')).navHabits, 'आदतें');
    expect(const AppLocalizations(Locale('kn')).navHabits, 'ಅಭ್ಯಾಸಗಳು');
    expect(const AppLocalizations(Locale('en')).language, 'Language');
    expect(const AppLocalizations(Locale('hi')).language, 'भाषा');
    expect(const AppLocalizations(Locale('kn')).language, 'ಭಾಷೆ');
  });

  test('LocaleService persists selected locale and falls back to en', () async {
    expect(LocaleService.normalize('unknown'), const Locale('en'));
    await LocaleService.instance.setLocale(const Locale('hi'));
    expect(LocaleService.instance.locale, const Locale('hi'));
    expect(LocaleService.instance.currentLanguageName, 'हिन्दी (Hindi)');

    await LocaleService.instance.setLocale(const Locale('kn'));
    expect(LocaleService.instance.locale, const Locale('kn'));
    expect(LocaleService.instance.currentLanguageName, 'ಕನ್ನಡ (Kannada)');

    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('pm_locale'), 'kn');

    // Reset back to English
    await LocaleService.instance.setLocale(const Locale('en'));
    expect(LocaleService.instance.locale, const Locale('en'));
  });

  testWidgets('MaterialApp resolves AppLocalizations for Kannada locale', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('kn'),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        home: Builder(
          builder: (context) => Scaffold(
            body: Text(AppLocalizations.of(context).navAchievements),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('ಸಾಧನೆಗಳು'), findsOneWidget);
  });

  test('AppLocalizations has complete key parity across en, hi, and kn', () {
    final keys = AppLocalizations.allKeys;
    expect(keys.length, greaterThanOrEqualTo(35));
    for (final key in keys) {
      expect(
        AppLocalizations.hasKeyForLocale('hi', key),
        isTrue,
        reason: 'Missing Hindi key: $key',
      );
      expect(
        AppLocalizations.hasKeyForLocale('kn', key),
        isTrue,
        reason: 'Missing Kannada key: $key',
      );
    }
  });
}
