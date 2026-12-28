import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/habit.dart';
import '../l10n/app_localizations.dart';
import '../services/app_settings_service.dart';
import '../services/auth_service.dart';
import '../services/family_service.dart';
import '../services/locale_service.dart';
import '../services/shield_service.dart';
import '../services/theme_service.dart';
import '../services/habit_storage_service.dart';
import '../services/notification_service.dart';
import '../services/rivals_service.dart';
import '../services/sync_service.dart';
import '../services/coach_service.dart';
import '../services/export_service.dart';
import '../widgets/rivals_sheets.dart';
import '../widgets/theme_sheet.dart';
import 'shield_screen.dart';
import 'family_screen.dart';
import 'landing_screen.dart';
import 'breathing_screen.dart';
import 'journal_screen.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen>
    with WidgetsBindingObserver {
  String _profileName = 'PeakMomentum User';
  bool _startSunday = false;
  bool _use24HrClock = true;
  bool _remindersEnabled = true;
  TimeOfDay _reminderTime = const TimeOfDay(
    hour: NotificationService.defaultHour,
    minute: NotificationService.defaultMinute,
  );
  bool _streakReminderEnabled = true;
  bool _hasNotificationPermission = true;
  bool _haptics = true;
  bool _animations = true;
  bool _biometricLock = false;
  String _focusGuardWindow = '5:00 PM – 8:00 PM';
  int _defaultDelaySecs = 10;
  int _defaultSessionMins = 5;

  final TextEditingController _trackingUserCtrl = TextEditingController();
  bool _addingFriend = false;
  String? _friendError;

  bool? _coachConfigured;
  bool _checkingCoach = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _profileName = AuthService.instance.displayName;
    _animations = ThemeService.instance.animationsEnabled;
    final appSettings = AppSettingsService.instance;
    _haptics = appSettings.hapticsEnabled;
    _biometricLock = appSettings.biometricLockEnabled;
    _focusGuardWindow = appSettings.focusGuardWindow;
    _defaultDelaySecs = appSettings.defaultDelaySecs;
    _defaultSessionMins = appSettings.defaultSessionMins;
    _checkCoachStatus();
    _loadReminderState();
    RivalsService.instance.refreshFriends();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _trackingUserCtrl.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _refreshNotificationPermission();
    }
  }

  Future<void> _loadReminderState() async {
    final prefs = await SharedPreferences.getInstance();
    final settings = await NotificationService.instance.loadSettings();
    final hasPerm = NotificationService.instance.isSupported
        ? await NotificationService.instance.hasNotificationPermission()
        : true;
    if (!mounted) return;
    setState(() {
      _startSunday = prefs.getBool('pm_start_sunday') ?? false;
      _use24HrClock = prefs.getBool('pm_use_24hr_clock') ?? true;
      _remindersEnabled = settings.enabled;
      _reminderTime = settings.time;
      _streakReminderEnabled = settings.streakReminderEnabled;
      _hasNotificationPermission = hasPerm;
    });
  }

  Future<void> _refreshNotificationPermission() async {
    if (!NotificationService.instance.isSupported) return;
    final hasPerm =
        await NotificationService.instance.hasNotificationPermission();
    if (!mounted) return;
    setState(() => _hasNotificationPermission = hasPerm);
  }

  Future<void> _toggleReminders(bool value) async {
    if (value &&
        NotificationService.instance.isSupported &&
        !_hasNotificationPermission) {
      final granted = await NotificationService.instance
          .requestPermissionWithRationale(context);
      if (mounted) {
        setState(() => _hasNotificationPermission = granted);
      }
    }
    if (mounted) setState(() => _remindersEnabled = value);
    await NotificationService.instance.setRemindersEnabled(value);
  }

  Future<void> _pickReminderTime() async {
    final theme = ThemeService.instance.current;
    final picked = await showTimePicker(
      context: context,
      initialTime: _reminderTime,
      builder: (ctx, child) {
        return Theme(
          data: Theme.of(ctx).copyWith(
            colorScheme: ColorScheme(
              brightness: theme.isDark ? Brightness.dark : Brightness.light,
              primary: theme.primary,
              onPrimary: theme.primaryDark,
              secondary: theme.secondary,
              onSecondary: Colors.white,
              surface: theme.cardBg,
              onSurface: theme.text,
              error: const Color(0xFFFF4D4D),
              onError: Colors.white,
            ),
          ),
          child: child!,
        );
      },
    );
    if (picked == null) return;
    if (mounted) setState(() => _reminderTime = picked);
    await NotificationService.instance.setReminderTime(picked);
  }

  Future<void> _toggleStreakReminder(bool value) async {
    if (mounted) setState(() => _streakReminderEnabled = value);
    await NotificationService.instance.setStreakReminderEnabled(value);
  }

  String _formatTime(TimeOfDay time) {
    if (_use24HrClock) {
      final h = time.hour.toString().padLeft(2, '0');
      final m = time.minute.toString().padLeft(2, '0');
      return '$h:$m';
    }
    final period = time.hour >= 12 ? 'PM' : 'AM';
    final h12 = time.hourOfPeriod == 0 ? 12 : time.hourOfPeriod;
    final m = time.minute.toString().padLeft(2, '0');
    return '$h12:$m $period';
  }

  Future<void> _checkCoachStatus() async {
    if (mounted) setState(() => _checkingCoach = true);
    final configured = await CoachService.checkStatus();
    if (!mounted) return;
    setState(() {
      _coachConfigured = configured;
      _checkingCoach = false;
    });
  }

  void _editProfileName() {
    final ctrl = TextEditingController(text: _profileName);
    final theme = ThemeService.instance.current;

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: theme.cardBg,
        title: Text('Edit Profile Name', style: GoogleFonts.epilogue(fontWeight: FontWeight.w900, color: theme.text)),
        content: TextField(
          controller: ctrl,
          style: TextStyle(color: theme.text),
          decoration: InputDecoration(
            hintText: 'Enter your name',
            hintStyle: TextStyle(color: theme.textSub.withOpacity(0.5)),
            filled: true,
            fillColor: theme.surfaceVariant,
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text('CANCEL', style: TextStyle(color: theme.textSub)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: theme.primary, foregroundColor: theme.primaryDark),
            onPressed: () {
              final newName = ctrl.text.trim();
              if (newName.isNotEmpty) {
                setState(() => _profileName = newName);
              }
              Navigator.pop(ctx);
            },
            child: const Text('SAVE', style: TextStyle(fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  void _showLanguagePicker() {
    final theme = ThemeService.instance.current;
    final l10n = AppLocalizations.of(context);
    final currentCode = LocaleService.instance.locale.languageCode;
    final languages = AppLocalizations.supportedLocales
        .map((loc) => (
              code: loc.languageCode,
              label: AppLocalizations.languageNames[loc.languageCode] ?? loc.languageCode,
            ))
        .toList();

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        decoration: BoxDecoration(
          color: theme.cardBg,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
          border: Border(top: BorderSide(color: theme.border, width: 1)),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        child: SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: theme.textSub.withOpacity(0.3),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                l10n.selectLanguage,
                style: GoogleFonts.epilogue(fontSize: 20, fontWeight: FontWeight.w900, color: theme.text),
              ),
              const SizedBox(height: 16),
              ...languages.map((lang) {
                final isSelected = lang.code == currentCode;
                return ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(
                    lang.label,
                    style: GoogleFonts.manrope(
                      fontWeight: isSelected ? FontWeight.w900 : FontWeight.bold,
                      color: isSelected ? theme.primary : theme.text,
                    ),
                  ),
                  trailing: isSelected ? Icon(Icons.check, color: theme.primary) : null,
                  onTap: () async {
                    await LocaleService.instance.setLocale(Locale(lang.code));
                    if (!mounted) return;
                    if (ctx.mounted) Navigator.pop(ctx);
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          AppLocalizations(Locale(lang.code)).languageUpdated(lang.label),
                        ),
                        backgroundColor: theme.primary,
                      ),
                    );
                  },
                );
              }),
            ],
          ),
        ),
      ),
    );
  }

  void _syncWithServer() async {
    final theme = ThemeService.instance.current;

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Syncing with Cloud Firestore...'), duration: Duration(seconds: 1)),
    );

    final isOnline = await SyncService.isServerOnline();
    if (!isOnline) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('⚠️ Please sign in to sync your habits with Cloud Firestore.'),
            backgroundColor: theme.secondary,
          ),
        );
      }
      return;
    }

    final habits = await HabitStorageService.loadHabits();
    final pushed = await SyncService.pushHabits(habits);

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(pushed ? '☁️ Synced ${habits.length} habits to Cloud Firestore!' : 'Failed to push habits.'),
          backgroundColor: pushed ? theme.primary : theme.secondary,
        ),
      );
    }
  }

  Future<void> _signOut() async {
    final theme = ThemeService.instance.current;
    try {
      await AuthService.instance.signOut();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: const Text('Signed out.'), backgroundColor: theme.primary),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: const Text('Failed to sign out.'), backgroundColor: theme.secondary),
        );
      }
    }
  }

  void _confirmDeleteAccount() {
    final theme = ThemeService.instance.current;

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: theme.cardBg,
        title: Text(
          'Delete Account?',
          style: GoogleFonts.epilogue(color: theme.text, fontWeight: FontWeight.w900),
        ),
        content: Text(
          'This will permanently delete your PeakMomentum account and all synced cloud data. This action cannot be undone.',
          style: TextStyle(color: theme.textSub),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text('CANCEL', style: TextStyle(color: theme.textSub)),
          ),
          TextButton(
            onPressed: () async {
              Navigator.pop(ctx);
              try {
                await AuthService.instance.deleteAccount();
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Account deleted.')),
                  );
                }
              } on AuthException catch (e) {
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text(e.message), backgroundColor: const Color(0xFFFF4D4D)),
                  );
                }
              } catch (_) {
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Could not delete account. Please try again.'),
                      backgroundColor: Color(0xFFFF4D4D),
                    ),
                  );
                }
              }
            },
            child: const Text(
              'DELETE',
              style: TextStyle(color: Color(0xFFFF4D4D), fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );
  }

  void _exportData() async {
    final theme = ThemeService.instance.current;
    try {
      final result = await ExportService.exportHabitsAndHistory();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Exported ${result.fileName} (${result.habitsCount} habits, ${result.historyDays} history days)',
          ),
          backgroundColor: theme.accent,
        ),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Could not export JSON backup.'),
          backgroundColor: theme.danger,
        ),
      );
    }
  }

  void _confirmReset() {
    final theme = ThemeService.instance.current;

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: theme.cardBg,
        title: Text('Reset ALL Data?', style: GoogleFonts.epilogue(color: theme.text, fontWeight: FontWeight.w900)),
        content: Text(
          'This will clear all custom habits and reset back to original default habits.',
          style: TextStyle(color: theme.textSub),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text('CANCEL', style: TextStyle(color: theme.textSub)),
          ),
          TextButton(
            onPressed: () async {
              Navigator.pop(ctx);
              await HabitStorageService.saveHabits(Habit.defaultHabits());
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: const Text('Reset to default habits.'), backgroundColor: theme.secondary),
                );
              }
            },
            child: Text('RESET', style: TextStyle(color: theme.secondary, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: ThemeService.instance,
      builder: (context, _) {
        final theme = ThemeService.instance.current;

        return Scaffold(
          backgroundColor: theme.bg,
          body: SafeArea(
            child: ListView(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              children: [
                // Top Bar with Back Button
                Row(
                  children: [
                    IconButton(
                      onPressed: () => Navigator.of(context).pop(),
                      icon: Icon(Icons.arrow_back_outlined,
                          color: theme.textSecondary),
                      style: IconButton.styleFrom(
                        backgroundColor: theme.surface,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Text('Profile & settings', style: theme.overline),
                  ],
                ),
                const SizedBox(height: 12),
                GradientHeading(
                  prefix: 'My ',
                  highlighted: 'Profile',
                  style: theme.display,
                  baseColor: theme.text,
                ),
                const SizedBox(height: 16),

                // Profile Hero Card (Avatar + Name)
                Container(
                  padding: const EdgeInsets.all(AppSpacing.cardPadding),
                  decoration: theme.cardDecoration,
                  child: Row(
                    children: [
                      Stack(
                        children: [
                          Container(
                            width: 56,
                            height: 56,
                            decoration: BoxDecoration(
                              color: theme.surfaceHigh,
                              borderRadius: BorderRadius.circular(16),
                            ),
                            alignment: Alignment.center,
                            child: Text(
                              'PM',
                              style: theme.title.copyWith(color: theme.accent),
                            ),
                          ),
                          Positioned(
                            bottom: -2,
                            right: -2,
                            child: GestureDetector(
                              onTap: _editProfileName,
                              child: Container(
                                width: 22,
                                height: 22,
                                decoration: BoxDecoration(
                                  color: theme.accent,
                                  shape: BoxShape.circle,
                                ),
                                child: Icon(Icons.edit_outlined,
                                    size: 13, color: theme.onAccent),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _profileName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.title,
                            ),
                            const SizedBox(height: 2),
                            Text(
                              AuthService.instance.userEmail ?? 'Not signed in',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.caption,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: AppSpacing.cardGap),

                // ── GENERAL SETTINGS ──
                _buildSectionCard(
                  title: AppLocalizations.of(context).general,
                  theme: theme,
                  children: [
                    _buildToggleRow('Start week from Sunday', _startSunday, (v) async {
                      setState(() => _startSunday = v);
                      final prefs = await SharedPreferences.getInstance();
                      await prefs.setBool('pm_start_sunday', v);
                    }, theme),
                    Divider(color: theme.border.withOpacity(0.3), height: 1),
                    _buildToggleRow('Use 24hr clock', _use24HrClock, (v) async {
                      setState(() => _use24HrClock = v);
                      final prefs = await SharedPreferences.getInstance();
                      await prefs.setBool('pm_use_24hr_clock', v);
                    }, theme),
                    Divider(color: theme.border.withOpacity(0.3), height: 1),
                    _buildNavigationRow(
                      AppLocalizations.of(context).language,
                      LocaleService.instance.currentLanguageName,
                      _showLanguagePicker,
                      theme,
                    ),
                  ],
                ),

                const SizedBox(height: 16),

                // ── REMINDERS ──
                _buildSectionCard(
                  title: 'REMINDERS',
                  theme: theme,
                  children: [
                    _buildToggleRow(
                      'Daily Habit Reminder',
                      _remindersEnabled,
                      _toggleReminders,
                      theme,
                    ),
                    Divider(color: theme.border.withOpacity(0.3), height: 1),
                    Opacity(
                      opacity: _remindersEnabled ? 1.0 : 0.45,
                      child: IgnorePointer(
                        ignoring: !_remindersEnabled,
                        child: _buildNavigationRow(
                          'Reminder Time',
                          _formatTime(_reminderTime),
                          _pickReminderTime,
                          theme,
                        ),
                      ),
                    ),
                    Divider(color: theme.border.withOpacity(0.3), height: 1),
                    Opacity(
                      opacity: _remindersEnabled ? 1.0 : 0.45,
                      child: IgnorePointer(
                        ignoring: !_remindersEnabled,
                        child: _buildToggleRow(
                          'Streak-at-Risk Alert (9:00 PM)',
                          _streakReminderEnabled,
                          _toggleStreakReminder,
                          theme,
                        ),
                      ),
                    ),
                    if (!_hasNotificationPermission &&
                        NotificationService.instance.isSupported) ...[
                      const SizedBox(height: 10),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: theme.surfaceVariant,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: theme.border.withOpacity(0.4),
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Icon(
                                  Icons.notifications_off_outlined,
                                  size: 16,
                                  color: theme.primary,
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    'Notifications are disabled',
                                    style: GoogleFonts.manrope(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w800,
                                      color: theme.text,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            Text(
                              'To receive habit reminders, open your device Settings > Apps > PeakMomentum > Notifications and allow notifications.',
                              style: GoogleFonts.manrope(
                                fontSize: 11.5,
                                color: theme.textSub,
                                height: 1.4,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Align(
                              alignment: Alignment.centerRight,
                              child: TextButton.icon(
                                onPressed: () => NotificationService.instance
                                    .openNotificationSettings(),
                                icon: Icon(
                                  Icons.settings_outlined,
                                  size: 15,
                                  color: theme.primary,
                                ),
                                label: Text(
                                  'Open Settings',
                                  style: GoogleFonts.manrope(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w800,
                                    color: theme.primary,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),

                const SizedBox(height: 16),

                // ── APPEARANCE ──
                _buildSectionCard(
                  title: 'APPEARANCE',
                  theme: theme,
                  children: [
                    _buildNavigationRow(
                      'Theme',
                      theme.name,
                      () => ThemeSheet.show(context),
                      theme,
                    ),
                    Divider(color: theme.border.withOpacity(0.3), height: 1),
                    _buildToggleRow('Haptic Feedback', _haptics, (v) async {
                      setState(() => _haptics = v);
                      await AppSettingsService.instance.setHapticsEnabled(v);
                    }, theme),
                    Divider(color: theme.border.withOpacity(0.3), height: 1),
                    _buildToggleRow('Animations', _animations, (v) {
                      setState(() => _animations = v);
                      ThemeService.instance.setAnimationsEnabled(v);
                    }, theme),
                    Divider(color: theme.border.withOpacity(0.3), height: 1),
                    _buildNavigationRow(
                      'Landing Page',
                      'Preview',
                      () => Navigator.of(context).push(
                        MaterialPageRoute(builder: (_) => const LandingScreen()),
                      ),
                      theme,
                    ),
                  ],
                ),

                const SizedBox(height: 16),

                // ── WELLNESS & REFLECTION ──
                _buildSectionCard(
                  title: 'WELLNESS & REFLECTION',
                  theme: theme,
                  children: [
                    InkWell(
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(builder: (_) => const BreathingScreen()),
                        );
                      },
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Row(
                                children: [
                                  const Text('🌬️', style: TextStyle(fontSize: 18)),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text('Breathwork Exercise', style: GoogleFonts.manrope(fontWeight: FontWeight.bold, fontSize: 13, color: theme.text)),
                                        Text('4-4-4 guided breathing for focus', style: GoogleFonts.manrope(fontSize: 11, color: theme.textSub)),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Icon(Icons.chevron_right, size: 20, color: theme.textSub),
                          ],
                        ),
                      ),
                    ),
                    Divider(color: theme.border.withOpacity(0.3), height: 1),
                    InkWell(
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(builder: (_) => const JournalScreen()),
                        );
                      },
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Row(
                                children: [
                                  const Text('📓', style: TextStyle(fontSize: 18)),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text('Habit Journal', style: GoogleFonts.manrope(fontWeight: FontWeight.bold, fontSize: 13, color: theme.text)),
                                        Text('Daily reflections & mood tracking', style: GoogleFonts.manrope(fontSize: 11, color: theme.textSub)),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Icon(Icons.chevron_right, size: 20, color: theme.textSub),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 16),

                // ── SHIELD SETTINGS ──
                _buildSectionCard(
                  title: 'SHIELD SETTINGS',
                  theme: theme,
                  children: [
                    InkWell(
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(builder: (_) => const ShieldScreen()),
                        );
                      },
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Row(
                                children: [
                                  const Text('🛡️', style: TextStyle(fontSize: 18)),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text('App Limits & Breathing Shield', style: GoogleFonts.manrope(fontWeight: FontWeight.bold, fontSize: 13, color: theme.text)),
                                        Text('One Sec pause, quotas & locks', style: GoogleFonts.manrope(fontSize: 11, color: theme.textSub)),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Icon(Icons.chevron_right, size: 20, color: theme.textSub),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Divider(color: theme.border.withOpacity(0.3), height: 1),
                    const SizedBox(height: 12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            'Default open delay',
                            style: GoogleFonts.manrope(
                                fontWeight: FontWeight.bold,
                                fontSize: 13,
                                color: theme.text),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Row(
                          children: [
                            IconButton(
                              onPressed: () async {
                                if (_defaultDelaySecs > 5) {
                                  final next = _defaultDelaySecs - 5;
                                  setState(() => _defaultDelaySecs = next);
                                  await AppSettingsService.instance.setDefaultDelaySecs(next);
                                  await ShieldService.instance.setShieldDefaults(
                                    delaySeconds: next,
                                    sessionMinutes: _defaultSessionMins,
                                  );
                                }
                              },
                              icon: Icon(Icons.remove, size: 16, color: theme.text),
                              style: IconButton.styleFrom(backgroundColor: theme.surfaceVariant, padding: EdgeInsets.zero, minimumSize: const Size(28, 28)),
                            ),
                            Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 10),
                              child: Text('$_defaultDelaySecs s', style: GoogleFonts.manrope(fontWeight: FontWeight.w900, fontSize: 13, color: theme.text)),
                            ),
                            IconButton(
                              onPressed: () async {
                                if (_defaultDelaySecs < 120) {
                                  final next = _defaultDelaySecs + 5;
                                  setState(() => _defaultDelaySecs = next);
                                  await AppSettingsService.instance.setDefaultDelaySecs(next);
                                  await ShieldService.instance.setShieldDefaults(
                                    delaySeconds: next,
                                    sessionMinutes: _defaultSessionMins,
                                  );
                                }
                              },
                              icon: Icon(Icons.add, size: 16, color: theme.primaryDark),
                              style: IconButton.styleFrom(backgroundColor: theme.primary, padding: EdgeInsets.zero, minimumSize: const Size(28, 28)),
                            ),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Divider(color: theme.border.withOpacity(0.3), height: 1),
                    const SizedBox(height: 12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            'Default session limit',
                            style: GoogleFonts.manrope(
                                fontWeight: FontWeight.bold,
                                fontSize: 13,
                                color: theme.text),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Row(
                          children: [
                            IconButton(
                              onPressed: () async {
                                if (_defaultSessionMins > 1) {
                                  final next = _defaultSessionMins - 1;
                                  setState(() => _defaultSessionMins = next);
                                  await AppSettingsService.instance.setDefaultSessionMins(next);
                                  await ShieldService.instance.setShieldDefaults(
                                    delaySeconds: _defaultDelaySecs,
                                    sessionMinutes: next,
                                  );
                                }
                              },
                              icon: Icon(Icons.remove, size: 16, color: theme.text),
                              style: IconButton.styleFrom(backgroundColor: theme.surfaceVariant, padding: EdgeInsets.zero, minimumSize: const Size(28, 28)),
                            ),
                            Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 10),
                              child: Text('$_defaultSessionMins m', style: GoogleFonts.manrope(fontWeight: FontWeight.w900, fontSize: 13, color: theme.text)),
                            ),
                            IconButton(
                              onPressed: () async {
                                if (_defaultSessionMins < 60) {
                                  final next = _defaultSessionMins + 1;
                                  setState(() => _defaultSessionMins = next);
                                  await AppSettingsService.instance.setDefaultSessionMins(next);
                                  await ShieldService.instance.setShieldDefaults(
                                    delaySeconds: _defaultDelaySecs,
                                    sessionMinutes: next,
                                  );
                                }
                              },
                              icon: Icon(Icons.add, size: 16, color: theme.primaryDark),
                              style: IconButton.styleFrom(backgroundColor: theme.primary, padding: EdgeInsets.zero, minimumSize: const Size(28, 28)),
                            ),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Divider(color: theme.border.withOpacity(0.3), height: 1),
                    _buildToggleRow('Biometric Lock', _biometricLock, (v) async {
                      final messenger = ScaffoldMessenger.of(context);
                      final appSettings = AppSettingsService.instance;
                      if (v) {
                        final available = await appSettings.canAuthenticate();
                        if (!available) {
                          if (!mounted) return;
                          messenger.showSnackBar(
                            const SnackBar(
                              content: Text('Set up fingerprint, face, or screen lock on your device first.'),
                            ),
                          );
                          return;
                        }
                        final ok = await appSettings.authenticate(
                          reason: 'Confirm to enable Biometric Lock',
                        );
                        if (!ok) {
                          if (!mounted) return;
                          messenger.showSnackBar(
                            const SnackBar(
                              content: Text('Authentication cancelled. Biometric Lock stays off.'),
                            ),
                          );
                          return;
                        }
                      }
                      await appSettings.setBiometricLockEnabled(v);
                      if (!mounted) return;
                      setState(() => _biometricLock = v);
                    }, theme),
                    Divider(color: theme.border.withOpacity(0.3), height: 1),
                    _buildNavigationRow(
                      'Focus Guard Schedule',
                      _focusGuardWindow,
                      () async {
                        final messenger = ScaffoldMessenger.of(context);
                        const windows = AppSettingsService.focusGuardWindows;
                        final idx = windows.indexOf(_focusGuardWindow);
                        final next = windows[(idx < 0 ? 0 : idx + 1) % windows.length];
                        setState(() => _focusGuardWindow = next);
                        await AppSettingsService.instance.setFocusGuardWindow(next);
                        await ShieldService.instance.setFocusGuardWindow(
                          AppSettingsService.instance.focusGuardConfig,
                        );
                        if (!mounted) return;
                        messenger.showSnackBar(
                          SnackBar(
                            content: Text(
                              next == 'Off'
                                  ? 'Focus Guard schedule turned off.'
                                  : 'Focus Guard set to $next for controlled apps.',
                            ),
                            duration: const Duration(seconds: 2),
                          ),
                        );
                      },
                      theme,
                    ),
                  ],
                ),

                const SizedBox(height: 16),

                // ── DATA & ARCHIVE ──
                _buildSectionCard(
                  title: AppLocalizations.of(context).dataArchive,
                  theme: theme,
                  children: [
                    _buildNavigationRow(
                      AppLocalizations.of(context).exportArchive,
                      'JSON',
                      _exportData,
                      theme,
                    ),
                  ],
                ),

                const SizedBox(height: 16),

                // ── FAMILY LINK & PARENT OVERSIGHT ──
                AnimatedBuilder(
                  animation: FamilyService.instance,
                  builder: (context, _) {
                    final pendingCount =
                        FamilyService.instance.incomingInvites.length;
                    return _buildSectionCard(
                      title: 'FAMILY LINK & PARENT OVERSIGHT',
                      theme: theme,
                      children: [
                        InkWell(
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                  builder: (_) => const FamilyScreen()),
                            );
                          },
                          borderRadius: BorderRadius.circular(12),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                vertical: 8, horizontal: 4),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Expanded(
                                  child: Row(
                                    children: [
                                      const Text('👨‍👩‍👧',
                                          style: TextStyle(fontSize: 20)),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                                'Parent Dashboard & Child Pairing',
                                                style: GoogleFonts.manrope(
                                                    fontWeight: FontWeight.bold,
                                                    fontSize: 13,
                                                    color: theme.text)),
                                            Text(
                                                pendingCount > 0
                                                    ? '$pendingCount new request${pendingCount == 1 ? '' : 's'} waiting'
                                                    : 'Track focus hours, habits & send high-fives',
                                                style: GoogleFonts.manrope(
                                                    fontSize: 11,
                                                    color: pendingCount > 0
                                                        ? theme.accent
                                                        : theme.textSub,
                                                    fontWeight: pendingCount > 0
                                                        ? FontWeight.w700
                                                        : FontWeight.normal)),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                if (pendingCount > 0) ...[
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 8, vertical: 2),
                                    margin: const EdgeInsets.only(right: 6),
                                    decoration: BoxDecoration(
                                      color: theme.accent,
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: Text(
                                      '$pendingCount',
                                      style: GoogleFonts.manrope(
                                        color: theme.onAccent,
                                        fontSize: 11,
                                        fontWeight: FontWeight.w900,
                                      ),
                                    ),
                                  ),
                                ],
                                Icon(Icons.chevron_right,
                                    size: 20, color: theme.textSub),
                              ],
                            ),
                          ),
                        ),
                      ],
                    );
                  },
                ),

                const SizedBox(height: 16),

                // ── TRACKING ──
                AnimatedBuilder(
                  animation: RivalsService.instance,
                  builder: (context, _) {
                    final rivals = RivalsService.instance;
                    final friends = rivals.friends;
                    return _buildSectionCard(
                      title: 'PEER TRACKING',
                      theme: theme,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: theme.surfaceVariant,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Icon(Icons.alternate_email_rounded,
                                      size: 16, color: theme.primary),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      rivals.username != null &&
                                              rivals.username!.isNotEmpty
                                          ? '@${rivals.username}'
                                          : 'Rivals profile not set',
                                      style: GoogleFonts.manrope(
                                        fontSize: 13,
                                        fontWeight: FontWeight.bold,
                                        color: theme.text,
                                      ),
                                    ),
                                  ),
                                  TextButton(
                                    onPressed: () =>
                                        showRivalsOptInScreen(context),
                                    child: Text(
                                      rivals.username != null ? 'Edit' : 'Set up',
                                      style: GoogleFonts.manrope(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w800,
                                        color: theme.primary,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              if (rivals.username != null &&
                                  rivals.username!.isNotEmpty) ...[
                                SwitchListTile.adaptive(
                                  contentPadding: EdgeInsets.zero,
                                  dense: true,
                                  activeColor: theme.primary,
                                  title: Text(
                                    'Show me on leaderboards',
                                    style: GoogleFonts.manrope(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w600,
                                      color: theme.text,
                                    ),
                                  ),
                                  value: rivals.showOnLeaderboards,
                                  onChanged: (val) async {
                                    try {
                                      await rivals.setShowOnLeaderboards(val);
                                    } on RivalsException catch (e) {
                                      if (context.mounted) {
                                        ScaffoldMessenger.of(context)
                                            .showSnackBar(
                                          SnackBar(content: Text(e.message)),
                                        );
                                      }
                                    }
                                  },
                                ),
                                Align(
                                  alignment: Alignment.centerRight,
                                  child: TextButton(
                                    onPressed: () async {
                                      await rivals.deletePublicProfile();
                                      if (context.mounted) {
                                        ScaffoldMessenger.of(context)
                                            .showSnackBar(
                                          const SnackBar(
                                            content: Text(
                                                'Rivals public profile deleted.'),
                                          ),
                                        );
                                      }
                                    },
                                    child: Text(
                                      'Delete public profile',
                                      style: GoogleFonts.manrope(
                                        fontSize: 11.5,
                                        color: theme.danger,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: TextField(
                                controller: _trackingUserCtrl,
                                autocorrect: false,
                                enableSuggestions: false,
                                style:
                                    TextStyle(color: theme.text, fontSize: 13),
                                onChanged: (_) {
                                  if (_friendError != null) {
                                    setState(() => _friendError = null);
                                  }
                                },
                                decoration: InputDecoration(
                                  hintText: 'Add friend by username',
                                  hintStyle: TextStyle(
                                      color: theme.textSub.withOpacity(0.5),
                                      fontSize: 13),
                                  prefixText: '@',
                                  filled: true,
                                  fillColor: theme.surfaceVariant,
                                  isDense: true,
                                  contentPadding: const EdgeInsets.symmetric(
                                      horizontal: 12, vertical: 10),
                                  border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(10),
                                      borderSide: BorderSide.none),
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            ElevatedButton(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: theme.primary,
                                foregroundColor: theme.primaryDark,
                                shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(10)),
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 16, vertical: 10),
                              ),
                              onPressed: _addingFriend
                                  ? null
                                  : () async {
                                      setState(() {
                                        _addingFriend = true;
                                        _friendError = null;
                                      });
                                      try {
                                        await rivals.addFriendByUsername(
                                            _trackingUserCtrl.text);
                                        _trackingUserCtrl.clear();
                                        if (mounted) {
                                          setState(
                                              () => _addingFriend = false);
                                        }
                                      } on RivalsException catch (e) {
                                        if (mounted) {
                                          setState(() {
                                            _addingFriend = false;
                                            _friendError = e.message;
                                          });
                                        }
                                      } catch (_) {
                                        if (mounted) {
                                          setState(() {
                                            _addingFriend = false;
                                            _friendError =
                                                'Could not add friend.';
                                          });
                                        }
                                      }
                                    },
                              child: Text(
                                _addingFriend ? '...' : 'ADD',
                                style: GoogleFonts.manrope(
                                    fontWeight: FontWeight.w900, fontSize: 12),
                              ),
                            ),
                          ],
                        ),
                        if (_friendError != null) ...[
                          const SizedBox(height: 6),
                          Text(
                            _friendError!,
                            style: TextStyle(color: theme.danger, fontSize: 12),
                          ),
                        ],
                        const SizedBox(height: 12),
                        if (friends.isEmpty)
                          Text(
                            'No friends added yet.',
                            style: TextStyle(color: theme.textSub, fontSize: 12),
                          )
                        else
                          Column(
                            children: friends.map((f) {
                              final pts = f.profile?.weeklyPoints;
                              return Container(
                                margin: const EdgeInsets.only(bottom: 6),
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 12, vertical: 8),
                                decoration: BoxDecoration(
                                  color: theme.surfaceVariant,
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Row(
                                  children: [
                                    Icon(Icons.person_outline,
                                        size: 16, color: theme.primary),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        '@${f.username}',
                                        style: GoogleFonts.manrope(
                                          fontSize: 13,
                                          fontWeight: FontWeight.bold,
                                          color: theme.text,
                                        ),
                                      ),
                                    ),
                                    Text(
                                      pts != null ? '$pts pts' : 'Private',
                                      style: TextStyle(
                                        color: pts != null
                                            ? AppStatsColors.yellow
                                            : theme.textSub,
                                        fontSize: 11,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    GestureDetector(
                                      onTap: () => rivals.removeFriend(f.uid),
                                      child: Icon(Icons.close,
                                          size: 16, color: theme.textSub),
                                    ),
                                  ],
                                ),
                              );
                            }).toList(),
                          ),
                      ],
                    );
                  },
                ),

                const SizedBox(height: 16),

                // ── AI SETTINGS ──
                _buildSectionCard(
                  title: 'AI SETTINGS',
                  theme: theme,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            Icon(
                              Icons.psychology,
                              color: _coachConfigured == true ? const Color(0xFF22C55E) : theme.textSub,
                              size: 20,
                            ),
                            const SizedBox(width: 10),
                            Text(
                              _checkingCoach
                                  ? 'AI Coach: Checking...'
                                  : (_coachConfigured == true
                                      ? 'AI Coach: Connected'
                                      : 'AI Coach: Not configured'),
                              style: GoogleFonts.manrope(
                                color: theme.text,
                                fontSize: 13.5,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                        IconButton(
                          icon: Icon(Icons.refresh, size: 18, color: theme.textSub),
                          onPressed: _checkingCoach ? null : _checkCoachStatus,
                        ),
                      ],
                    ),
                  ],
                ),

                const SizedBox(height: 16),

                // ── DATA & BACKUP ──
                _buildSectionCard(
                  title: 'DATA MANAGEMENT',
                  theme: theme,
                  children: [
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: Icon(Icons.dns_outlined, color: theme.text),
                      title: Text('Sync Server URL', style: GoogleFonts.manrope(fontWeight: FontWeight.bold, fontSize: 14, color: theme.text)),
                      subtitle: Text(SyncService.baseUrl, style: GoogleFonts.manrope(fontSize: 11, color: theme.textSub)),
                      trailing: Icon(Icons.edit, color: theme.textSub, size: 16),
                      onTap: () {
                        final ctrl = TextEditingController(text: SyncService.baseUrl);
                        showDialog(
                          context: context,
                          builder: (ctx) => AlertDialog(
                            backgroundColor: theme.cardBg,
                            title: Text('Sync Server URL', style: GoogleFonts.epilogue(fontWeight: FontWeight.w900, color: theme.text)),
                            content: TextField(
                              controller: ctrl,
                              style: TextStyle(color: theme.text, fontSize: 13),
                              decoration: InputDecoration(
                                hintText: 'http://192.168.1.10:8080',
                                hintStyle: TextStyle(color: theme.textSub),
                                filled: true,
                                fillColor: theme.surfaceVariant,
                                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                              ),
                            ),
                            actions: [
                              TextButton(onPressed: () => Navigator.pop(ctx), child: Text('Cancel', style: TextStyle(color: theme.textSub))),
                              ElevatedButton(
                                style: ElevatedButton.styleFrom(backgroundColor: theme.primary, foregroundColor: theme.primaryDark),
                                onPressed: () async {
                                  await SyncService.setBaseUrl(ctrl.text);
                                  if (ctx.mounted) Navigator.pop(ctx);
                                  if (mounted) setState(() {});
                                },
                                child: const Text('Save'),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                    Divider(color: theme.border.withOpacity(0.3), height: 1),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: Icon(Icons.cloud_sync, color: theme.primary),
                      title: Text('☁️ Sync with Web App', style: GoogleFonts.manrope(fontWeight: FontWeight.bold, fontSize: 14, color: theme.primary)),
                      trailing: Icon(Icons.chevron_right, color: theme.textSub, size: 18),
                      onTap: _syncWithServer,
                    ),
                    Divider(color: theme.border.withOpacity(0.3), height: 1),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: Icon(Icons.download, color: theme.text),
                      title: Text('Export my data', style: GoogleFonts.manrope(fontWeight: FontWeight.bold, fontSize: 14, color: theme.text)),
                      trailing: Icon(Icons.chevron_right, color: theme.textSub, size: 18),
                      onTap: _exportData,
                    ),
                    Divider(color: theme.border.withOpacity(0.3), height: 1),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: Icon(Icons.alternate_email, color: theme.textSub),
                      title: Text('Account', style: GoogleFonts.manrope(fontWeight: FontWeight.bold, fontSize: 14, color: theme.text)),
                      subtitle: Text(
                        AuthService.instance.userEmail ?? 'Not signed in',
                        style: GoogleFonts.manrope(fontSize: 12, color: theme.textSub),
                      ),
                    ),
                    Divider(color: theme.border.withOpacity(0.3), height: 1),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.logout, color: Color(0xFFF59E0B)),
                      title: Text('Sign out', style: GoogleFonts.manrope(fontWeight: FontWeight.bold, fontSize: 14, color: const Color(0xFFF59E0B))),
                      trailing: Icon(Icons.chevron_right, color: theme.textSub, size: 18),
                      onTap: _signOut,
                    ),
                    Divider(color: theme.border.withOpacity(0.3), height: 1),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.person_remove_outlined, color: Color(0xFFFF4D4D)),
                      title: Text('Delete account', style: GoogleFonts.manrope(fontWeight: FontWeight.bold, fontSize: 14, color: const Color(0xFFFF4D4D))),
                      trailing: Icon(Icons.chevron_right, color: theme.textSub, size: 18),
                      onTap: _confirmDeleteAccount,
                    ),
                    Divider(color: theme.border.withOpacity(0.3), height: 1),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: Icon(Icons.delete_forever, color: theme.secondary),
                      title: Text('Reset all data', style: GoogleFonts.manrope(fontWeight: FontWeight.bold, fontSize: 14, color: theme.secondary)),
                      trailing: Icon(Icons.chevron_right, color: theme.textSub, size: 18),
                      onTap: _confirmReset,
                    ),
                  ],
                ),

                const SizedBox(height: 30),

                // Footer
                Center(
                  child: Text(
                    'PeakMomentum · v2.5 · Built by Sameer\nObsidian OS Edition',
                    textAlign: TextAlign.center,
                    style: GoogleFonts.manrope(color: theme.textSub, fontSize: 11, fontWeight: FontWeight.bold, height: 1.5),
                  ),
                ),
                const SizedBox(height: 30),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildSectionCard(
      {required String title,
      required List<Widget> children,
      required AppTheme theme}) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.cardPadding),
      decoration: theme.cardDecoration,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: theme.caption.copyWith(color: theme.textSecondary)),
          const SizedBox(height: 10),
          ...children,
        ],
      ),
    );
  }

  Widget _buildToggleRow(
      String label, bool value, ValueChanged<bool> onChanged, AppTheme theme) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: theme.bodyStrong.copyWith(fontSize: 14),
            ),
          ),
          const SizedBox(width: 8),
          Switch(
            value: value,
            onChanged: onChanged,
            activeColor: theme.accent,
            activeTrackColor: theme.accent.withOpacity(0.3),
            inactiveThumbColor: theme.textSecondary,
            inactiveTrackColor: theme.surfaceHigh,
          ),
        ],
      ),
    );
  }

  Widget _buildNavigationRow(
      String label, String value, VoidCallback onTap, AppTheme theme) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
        child: Row(
          children: [
            Expanded(
              child: Text(
                label,
                style: theme.bodyStrong.copyWith(fontSize: 14),
              ),
            ),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                value,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.caption.copyWith(
                  fontSize: 13,
                  color: theme.accent,
                ),
              ),
            ),
            const SizedBox(width: 4),
            Icon(Icons.chevron_right_outlined,
                size: 18, color: theme.textSecondary),
          ],
        ),
      ),
    );
  }
}
