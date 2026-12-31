import 'package:flutter/material.dart';

/// Flutter localization strings for English (en), Hindi (hi), and Kannada (kn).
class AppLocalizations {
  final Locale locale;

  const AppLocalizations(this.locale);

  static const List<Locale> supportedLocales = [
    Locale('en'),
    Locale('hi'),
    Locale('kn'),
  ];

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations) ??
        const AppLocalizations(Locale('en'));
  }

  static const Map<String, String> languageNames = {
    'en': 'English',
    'hi': 'हिन्दी (Hindi)',
    'kn': 'ಕನ್ನಡ (Kannada)',
  };

  static const Map<String, Map<String, String>> _strings = {
    'en': {
      'nav_habits': 'Habits',
      'nav_progress': 'Progress',
      'nav_focus': 'Focus',
      'nav_achievements': 'Achievements',
      'nav_achievements_short': 'Achieve',
      'nav_coach': 'Coach',
      'settings_title': 'Settings',
      'general': 'GENERAL',
      'data_archive': 'DATA & ARCHIVE',
      'language': 'Language',
      'select_language': 'Select Language',
      'language_updated': 'Language updated to {lang}',
      'export_data': 'Export my data',
      'export_archive': 'Export Momentum Archive',
      'voice_command': 'Voice command',
      'habit_journal': 'Habit Journal',
      'screen_time': 'Screen Time',
      'screen_time_control': 'Screen time control',
      'shield_protection': 'Shield Protection',
      'controlled_apps': 'Controlled apps',
      'deep_work_mode': 'Deep work mode',
      'focus_session': 'Focus Session',
      'start_session': 'Start session',
      'pause_session': 'Pause session',
      'session_length': 'Session length',
      'sessions': 'Sessions',
      'today': 'Today',
      'this_week': 'This week',
      'progress_overview': 'Progress overview',
      'heatmap': 'Heatmap',
      'stats': 'Stats',
      'weekly_review': 'Weekly review',
      'activity_density': 'Activity Density',
      'last_35_days': 'Last 35 Days',
      'current_streak': 'Current streak',
      'progress_snapshot': 'Progress Snapshot',
      'total_focus_week': 'TOTAL FOCUS TIME THIS WEEK',
      'weekly_ai_report': 'WEEKLY AI REPORT · PEAK AI',
      'momentum_identity': 'Momentum identity',
      'momentum_score': 'Momentum score',
      'streak': 'Streak',
      'badges': 'Badges',
      'level': 'Level',
      'forge_badges': 'Forge badges',
      'forged_badges': 'FORGED BADGES',
      'unforged': 'UNFORGED',
      'global_legends': 'Global Legends',
      'ask_coach_hint': 'Ask your coach anything...',
      'grant_usage_access': 'Grant Usage Access',
      'usage_access_required': 'Usage Access required',
      'show_all': 'Show all',
      'last_7_days': 'LAST 7 DAYS',
      'tap_a_day': 'Tap a day',
      'apps_by_time_used': 'APPS BY TIME USED',
      'hourly_activity': 'HOURLY ACTIVITY',
    },
    'hi': {
      'nav_habits': 'आदतें',
      'nav_progress': 'प्रगति',
      'nav_focus': 'फोकस',
      'nav_achievements': 'उपलब्धियां',
      'nav_achievements_short': 'उपलब्धि',
      'nav_coach': 'कोच',
      'settings_title': 'सेटिंग्स',
      'general': 'सामान्य',
      'data_archive': 'डेटा और आर्काइव',
      'language': 'भाषा',
      'select_language': 'भाषा चुनें',
      'language_updated': 'भाषा {lang} पर सेट की गई',
      'export_data': 'मेरा डेटा निर्यात करें',
      'export_archive': 'मोमेंटम आर्काइव निर्यात करें',
      'voice_command': 'वॉइस कमांड',
      'habit_journal': 'आदत डायरी',
      'screen_time': 'स्क्रीन टाइम',
      'screen_time_control': 'स्क्रीन टाइम नियंत्रण',
      'shield_protection': 'शील्ड सुरक्षा',
      'controlled_apps': 'नियंत्रित ऐप्स',
      'deep_work_mode': 'डीप वर्क मोड',
      'focus_session': 'फोकस सत्र',
      'start_session': 'सत्र शुरू करें',
      'pause_session': 'सत्र रोकें',
      'session_length': 'सत्र अवधि',
      'sessions': 'सत्र',
      'today': 'आज',
      'this_week': 'इस सप्ताह',
      'progress_overview': 'प्रगति सारांश',
      'heatmap': 'हीटमैप',
      'stats': 'आंकड़े',
      'weekly_review': 'साप्ताहिक समीक्षा',
      'activity_density': 'गतिविधि घनत्व',
      'last_35_days': 'पिछले 35 दिन',
      'current_streak': 'वर्तमान स्ट्रीक',
      'progress_snapshot': 'प्रगति स्नैपशॉट',
      'total_focus_week': 'इस सप्ताह कुल फोकस समय',
      'weekly_ai_report': 'साप्ताहिक AI रिपोर्ट · पीक AI',
      'momentum_identity': 'मोमेंटम पहचान',
      'momentum_score': 'मोमेंटम स्कोर',
      'streak': 'स्ट्रीक',
      'badges': 'बैज',
      'level': 'स्तर',
      'forge_badges': 'फोर्ज बैज',
      'forged_badges': 'बनाए गए बैज',
      'unforged': 'लॉक बैज',
      'global_legends': 'ग्लोबल लेजेंड्स',
      'ask_coach_hint': 'अपने कोच से कुछ भी पूछें...',
      'grant_usage_access': 'यूसेज एक्सेस दें',
      'usage_access_required': 'यूसेज एक्सेस आवश्यक है',
      'show_all': 'सभी देखें',
      'last_7_days': 'पिछले 7 दिन',
      'tap_a_day': 'दिन चुनें',
      'apps_by_time_used': 'समय के अनुसार ऐप्स',
      'hourly_activity': 'प्रति घंटा गतिविधि',
    },
    'kn': {
      'nav_habits': 'ಅಭ್ಯಾಸಗಳು',
      'nav_progress': 'ಪ್ರಗತಿ',
      'nav_focus': 'ಫೋಕಸ್',
      'nav_achievements': 'ಸಾಧನೆಗಳು',
      'nav_achievements_short': 'ಸಾಧನೆ',
      'nav_coach': 'ಕೋಚ್',
      'settings_title': 'ಸೆಟ್ಟಿಂಗ್‌ಗಳು',
      'general': 'ಸಾಮಾನ್ಯ',
      'data_archive': 'ಡೇಟಾ ಮತ್ತು ಆರ್ಕೈವ್',
      'language': 'ಭಾಷೆ',
      'select_language': 'ಭಾಷೆ ಆಯ್ಕೆಮಾಡಿ',
      'language_updated': 'ಭಾಷೆಯನ್ನು {lang} ಗೆ ಬದಲಾಯಿಸಲಾಗಿದೆ',
      'export_data': 'ನನ್ನ ಡೇಟಾ ರಫ್ತು ಮಾಡಿ',
      'export_archive': 'ಮೊಮೆಂಟಮ್ ಆರ್ಕೈವ್ ರಫ್ತು ಮಾಡಿ',
      'voice_command': 'ಧ್ವನಿ ಆಜ್ಞೆ',
      'habit_journal': 'ಅಭ್ಯಾಸ ದಿನಚರಿ',
      'screen_time': 'ಸ್ಕ್ರೀನ್ ಟೈಮ್',
      'screen_time_control': 'ಸ್ಕ್ರೀನ್ ಟೈಮ್ ನಿಯಂತ್ರಣ',
      'shield_protection': 'ಶೀಲ್ಡ್ ರಕ್ಷಣೆ',
      'controlled_apps': 'ನಿಯಂತ್ರಿತ ಆಪ್‌ಗಳು',
      'deep_work_mode': 'ಡೀಪ್ ವರ್ಕ್ ಮೋಡ್',
      'focus_session': 'ಫೋಕಸ್ ಸೆಷನ್',
      'start_session': 'ಸೆಷನ್ ಪ್ರಾರಂಭಿಸಿ',
      'pause_session': 'ಸೆಷನ್ ನಿಲ್ಲಿಸಿ',
      'session_length': 'ಸೆಷನ್ ಅವಧಿ',
      'sessions': 'ಸೆಷನ್‌ಗಳು',
      'today': 'ಇಂದು',
      'this_week': 'ಈ ವಾರ',
      'progress_overview': 'ಪ್ರಗತಿ ಅವಲೋಕನ',
      'heatmap': 'ಹೀಟ್‌ಮ್ಯಾಪ್',
      'stats': 'ಅಂಕಿಅಂಶಗಳು',
      'weekly_review': 'ವಾರದ ವಿಮರ್ಶೆ',
      'activity_density': 'ಚಟುವಟಿಕೆ ಸಾಂದ್ರತೆ',
      'last_35_days': 'ಕಳೆದ 35 ದಿನಗಳು',
      'current_streak': 'ಪ್ರಸ್ತುತ ಸ್ಟ್ರೀಕ್',
      'progress_snapshot': 'ಪ್ರಗತಿ ಸಾರಾಂಶ',
      'total_focus_week': 'ಈ ವಾರದ ಒಟ್ಟು ಫೋಕಸ್ ಸಮಯ',
      'weekly_ai_report': 'ವಾರದ AI ವರದಿ · ಪೀಕ್ AI',
      'momentum_identity': 'ಮೊಮೆಂಟಮ್ ಗುರುತು',
      'momentum_score': 'ಮೊಮೆಂಟಮ್ ಸ್ಕೋರ್',
      'streak': 'ಸ್ಟ್ರೀಕ್',
      'badges': 'ಬ್ಯಾಡ್ಜ್‌ಗಳು',
      'level': 'ಹಂತ',
      'forge_badges': 'ಫೋರ್ಜ್ ಬ್ಯಾಡ್ಜ್‌ಗಳು',
      'forged_badges': 'ಪಡೆದ ಬ್ಯಾಡ್ಜ್‌ಗಳು',
      'unforged': 'ಬಾಕಿ ಬ್ಯಾಡ್ಜ್‌ಗಳು',
      'global_legends': 'ಗ್ಲೋಬಲ್ ಲೆಜೆಂಡ್ಸ್',
      'ask_coach_hint': 'ನಿಮ್ಮ ಕೋಚ್‌ಗೆ ಏನಾದರೂ ಕೇಳಿ...',
      'grant_usage_access': 'ಬಳಕೆ ಅನುಮತಿ ನೀಡಿ',
      'usage_access_required': 'ಬಳಕೆ ಅನುಮತಿ ಅಗತ್ಯವಿದೆ',
      'show_all': 'ಎಲ್ಲಾ ತೋರಿಸಿ',
      'last_7_days': 'ಕಳೆದ 7 ದಿನಗಳು',
      'tap_a_day': 'ದಿನ ಆಯ್ಕೆಮಾಡಿ',
      'apps_by_time_used': 'ಬಳಕೆ ಸಮಯದ ಪ್ರಕಾರ ಆಪ್‌ಗಳು',
      'hourly_activity': 'ಗಂಟೆವಾರು ಚಟುವಟಿಕೆ',
    },
  };

  /// Exposed for unit tests verifying translation parity across locales.
  static List<String> get allKeys => _strings['en']!.keys.toList();

  static bool hasKeyForLocale(String languageCode, String key) =>
      _strings[languageCode]?.containsKey(key) == true;

  String tr(String key) {
    final code = locale.languageCode;
    return _strings[code]?[key] ?? _strings['en']?[key] ?? key;
  }

  String get navHabits => tr('nav_habits');
  String get navProgress => tr('nav_progress');
  String get navFocus => tr('nav_focus');
  String get navAchievements => tr('nav_achievements');
  String get navAchievementsShort => tr('nav_achievements_short');
  String get navCoach => tr('nav_coach');
  String get settingsTitle => tr('settings_title');
  String get general => tr('general');
  String get dataArchive => tr('data_archive');
  String get language => tr('language');
  String get selectLanguage => tr('select_language');
  String languageUpdated(String lang) =>
      tr('language_updated').replaceAll('{lang}', lang);
  String get exportData => tr('export_data');
  String get exportArchive => tr('export_archive');
  String get voiceCommand => tr('voice_command');
  String get habitJournal => tr('habit_journal');
  String get screenTime => tr('screen_time');
  String get screenTimeControl => tr('screen_time_control');
  String get shieldProtection => tr('shield_protection');
  String get controlledApps => tr('controlled_apps');
  String get deepWorkMode => tr('deep_work_mode');
  String get focusSession => tr('focus_session');
  String get startSession => tr('start_session');
  String get pauseSession => tr('pause_session');
  String get sessionLength => tr('session_length');
  String get sessions => tr('sessions');
  String get today => tr('today');
  String get thisWeek => tr('this_week');
  String get progressOverview => tr('progress_overview');
  String get heatmap => tr('heatmap');
  String get stats => tr('stats');
  String get weeklyReview => tr('weekly_review');
  String get activityDensity => tr('activity_density');
  String get last35Days => tr('last_35_days');
  String get currentStreak => tr('current_streak');
  String get progressSnapshot => tr('progress_snapshot');
  String get totalFocusWeek => tr('total_focus_week');
  String get weeklyAiReport => tr('weekly_ai_report');
  String get momentumIdentity => tr('momentum_identity');
  String get momentumScore => tr('momentum_score');
  String get streak => tr('streak');
  String get badges => tr('badges');
  String get level => tr('level');
  String get forgeBadges => tr('forge_badges');
  String get forgedBadges => tr('forged_badges');
  String get unforged => tr('unforged');
  String get globalLegends => tr('global_legends');
  String get askCoachHint => tr('ask_coach_hint');
  String get grantUsageAccess => tr('grant_usage_access');
  String get usageAccessRequired => tr('usage_access_required');
  String get showAll => tr('show_all');
  String get last7Days => tr('last_7_days');
  String get tapADay => tr('tap_a_day');
  String get appsByTimeUsed => tr('apps_by_time_used');
  String get hourlyActivity => tr('hourly_activity');
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  bool isSupported(Locale locale) =>
      ['en', 'hi', 'kn'].contains(locale.languageCode);

  @override
  Future<AppLocalizations> load(Locale locale) async =>
      AppLocalizations(locale);

  @override
  bool shouldReload(covariant _AppLocalizationsDelegate old) => false;
}
