import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

import '../models/habit.dart';
import 'habit_storage_service.dart';
import 'theme_service.dart';

class ReminderSettings {
  final bool enabled;
  final TimeOfDay time;
  final bool streakReminderEnabled;

  const ReminderSettings({
    required this.enabled,
    required this.time,
    required this.streakReminderEnabled,
  });
}

class NotificationService {
  NotificationService._();
  static final NotificationService instance = NotificationService._();

  static const int dailyReminderId = 1001;
  static const int streakReminderId = 1002;
  static const int familySharingNotificationId = 1003;

  static const String _familyChannelId = 'pm_family_sharing';
  static const String _familyChannelName = 'Family Link Sharing';
  static const String _familyChannelDesc =
      'Persistent indicator while Family Link is actively sharing with a parent.';

  static const String _familyInviteChannelId = 'pm_family_invites';
  static const String _familyInviteChannelName = 'Family Link Requests';
  static const String _familyInviteChannelDesc =
      'Alerts when someone sends you an in-app Family Link request.';

  static const String _dailyChannelId = 'pm_daily_reminders';
  static const String _dailyChannelName = 'Daily Habit Reminders';
  static const String _dailyChannelDesc =
      'Daily reminders to check in and complete your habits.';

  static const String _streakChannelId = 'pm_streak_alerts';
  static const String _streakChannelName = 'Streak Alerts';
  static const String _streakChannelDesc =
      'Evening alerts when your daily streak is at risk.';

  static const String _prefEnabled = 'pm_reminders_enabled';
  static const String _prefHour = 'pm_reminder_hour';
  static const String _prefMinute = 'pm_reminder_minute';
  static const String _prefStreakEnabled = 'pm_streak_reminder_enabled';
  static const String _prefRationaleShown = 'pm_notif_rationale_shown';
  static const String _prefFcmToken = 'pm_fcm_token';

  static const int defaultHour = 20; // 8:00 PM
  static const int defaultMinute = 0;
  static const int streakHour = 21; // 9:00 PM
  static const int streakMinute = 0;

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  final FirebaseMessaging _messaging = FirebaseMessaging.instance;
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  bool _initialized = false;
  bool _tzInitialized = false;
  StreamSubscription<String>? _tokenRefreshSub;
  String? _currentFcmToken;

  bool get isSupported =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  /// Initialize local notifications, timezone database, FCM token listener,
  /// and reschedule active reminders on app start.
  Future<void> init() async {
    if (!isSupported || _initialized) return;

    await _initTimezone();

    const androidInit = AndroidInitializationSettings('@drawable/ic_stat_peakmomentum');
    const darwinInit = DarwinInitializationSettings(
      requestAlertPermission: false,
      requestBadgePermission: false,
      requestSoundPermission: false,
    );
    const initSettings = InitializationSettings(
      android: androidInit,
      iOS: darwinInit,
    );

    await _plugin.initialize(settings: initSettings);
    _initialized = true;

    final prefs = await SharedPreferences.getInstance();
    _currentFcmToken = prefs.getString(_prefFcmToken);

    _tokenRefreshSub ??= _messaging.onTokenRefresh.listen((newToken) async {
      await _saveFcmToken(newToken);
    });

    await rescheduleAll();

    if (_auth.currentUser != null) {
      await syncFcmToken();
    }
  }

  Future<void> _initTimezone() async {
    if (_tzInitialized) return;
    tz.initializeTimeZones();
    try {
      final tzInfo = await FlutterTimezone.getLocalTimezone();
      tz.setLocalLocation(tz.getLocation(tzInfo.identifier));
    } catch (_) {
      tz.setLocalLocation(tz.UTC);
    }
    _tzInitialized = true;
  }

  Future<ReminderSettings> loadSettings() async {
    final prefs = await SharedPreferences.getInstance();
    final enabled = prefs.getBool(_prefEnabled) ?? true;
    final hour = prefs.getInt(_prefHour) ?? defaultHour;
    final minute = prefs.getInt(_prefMinute) ?? defaultMinute;
    final streakEnabled = prefs.getBool(_prefStreakEnabled) ?? true;
    return ReminderSettings(
      enabled: enabled,
      time: TimeOfDay(hour: hour.clamp(0, 23), minute: minute.clamp(0, 59)),
      streakReminderEnabled: streakEnabled,
    );
  }

  Future<void> setRemindersEnabled(bool enabled) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_prefEnabled, enabled);
    await rescheduleAll();
  }

  Future<void> setReminderTime(TimeOfDay time) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_prefHour, time.hour);
    await prefs.setInt(_prefMinute, time.minute);
    await rescheduleAll();
  }

  Future<void> setStreakReminderEnabled(bool enabled) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_prefStreakEnabled, enabled);
    await refreshStreakReminder();
  }

  Future<bool> hasNotificationPermission() async {
    if (!isSupported) return false;

    if (defaultTargetPlatform == TargetPlatform.android) {
      final android = _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
      return (await android?.areNotificationsEnabled()) ?? false;
    }

    if (defaultTargetPlatform == TargetPlatform.iOS) {
      final settings = await _messaging.getNotificationSettings();
      return settings.authorizationStatus == AuthorizationStatus.authorized ||
          settings.authorizationStatus == AuthorizationStatus.provisional;
    }

    return false;
  }

  Future<bool> hasShownRationale() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_prefRationaleShown) ?? false;
  }

  /// Explain why notifications are helpful first, then request the OS runtime
  /// permission (Android 13+ POST_NOTIFICATIONS / iOS notification permission).
  Future<bool> requestPermissionWithRationale(
    BuildContext context, {
    bool forceRationale = true,
  }) async {
    if (!isSupported) return false;

    if (await hasNotificationPermission()) {
      return true;
    }

    final prefs = await SharedPreferences.getInstance();
    final alreadyShown = prefs.getBool(_prefRationaleShown) ?? false;

    if (forceRationale || !alreadyShown) {
      if (!context.mounted) return false;
      final theme = ThemeService.instance.current;
      final proceed = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          backgroundColor: theme.cardBg,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
            side: BorderSide(color: theme.border.withOpacity(0.4)),
          ),
          title: Row(
            children: [
              Icon(Icons.notifications_active_rounded, color: theme.primary),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Stay on Track',
                  style: GoogleFonts.epilogue(
                    fontWeight: FontWeight.w900,
                    color: theme.text,
                    fontSize: 18,
                  ),
                ),
              ),
            ],
          ),
          content: Text(
            'PeakMomentum uses notifications to send your daily habit check-in reminder and a 9:00 PM streak-at-risk alert when habits are still unfinished.',
            style: GoogleFonts.manrope(
              color: theme.textSub,
              fontSize: 13.5,
              height: 1.45,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(
                'Not Now',
                style: GoogleFonts.manrope(
                  color: theme.textSub,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: theme.primary,
                foregroundColor: theme.primaryDark,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(
                'Allow',
                style: GoogleFonts.manrope(fontWeight: FontWeight.w800),
              ),
            ),
          ],
        ),
      );

      await prefs.setBool(_prefRationaleShown, true);
      if (proceed != true) {
        return false;
      }
    }

    return requestRuntimePermission();
  }

  /// Trigger the OS runtime notification permission prompt directly.
  Future<bool> requestRuntimePermission() async {
    if (!isSupported) return false;

    if (defaultTargetPlatform == TargetPlatform.android) {
      final android = _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
      final granted = await android?.requestNotificationsPermission();
      return granted ?? await hasNotificationPermission();
    }

    if (defaultTargetPlatform == TargetPlatform.iOS) {
      final settings = await _messaging.requestPermission(
        alert: true,
        badge: true,
        sound: true,
      );
      return settings.authorizationStatus == AuthorizationStatus.authorized ||
          settings.authorizationStatus == AuthorizationStatus.provisional;
    }

    return false;
  }

  Future<void> openNotificationSettings() async {
    if (!isSupported) return;
    if (defaultTargetPlatform == TargetPlatform.android) {
      final android = _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
      await android?.openAppNotificationSettings();
    }
  }

  /// Called when the main authenticated shell mounts so Android 13+ users see
  /// a rationale before the OS prompt, and FCM token is saved after sign-in.
  Future<void> onAuthenticatedShellReady(BuildContext context) async {
    if (!isSupported) return;
    final hasPerm = await hasNotificationPermission();
    if (!hasPerm && !(await hasShownRationale())) {
      if (!context.mounted) return;
      await requestPermissionWithRationale(context, forceRationale: true);
    }
    await syncFcmToken();
    await rescheduleAll();
  }

  /// Schedule the daily habit reminder at [time] using inexact alarms only.
  Future<void> scheduleDailyReminder(TimeOfDay time) async {
    if (!isSupported) return;
    if (!_initialized) await init();

    final scheduledDate = _nextInstanceOfTime(time.hour, time.minute);
    const details = NotificationDetails(
      android: AndroidNotificationDetails(
        _dailyChannelId,
        _dailyChannelName,
        channelDescription: _dailyChannelDesc,
        importance: Importance.defaultImportance,
        priority: Priority.defaultPriority,
      ),
      iOS: DarwinNotificationDetails(),
    );

    await _plugin.zonedSchedule(
      id: dailyReminderId,
      title: 'Time for your daily habits',
      body: 'Check in on PeakMomentum to keep your momentum going.',
      scheduledDate: scheduledDate,
      notificationDetails: details,
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      matchDateTimeComponents: DateTimeComponents.time,
    );
  }

  /// Schedule or cancel the 9:00 PM "Streak at risk" reminder based on
  /// whether today's habits are all done.
  Future<void> refreshStreakReminder({List<Habit>? habitsOverride}) async {
    if (!isSupported) return;
    if (!_initialized) await init();

    final settings = await loadSettings();
    if (!settings.enabled || !settings.streakReminderEnabled) {
      await cancel(streakReminderId);
      return;
    }

    final habits = habitsOverride ?? await HabitStorageService.loadHabits();
    final allDone = habits.isEmpty || habits.every((h) => h.done);
    if (allDone) {
      await cancel(streakReminderId);
      return;
    }

    final scheduledDate = _nextInstanceOfTime(streakHour, streakMinute);
    const details = NotificationDetails(
      android: AndroidNotificationDetails(
        _streakChannelId,
        _streakChannelName,
        channelDescription: _streakChannelDesc,
        importance: Importance.high,
        priority: Priority.high,
      ),
      iOS: DarwinNotificationDetails(),
    );

    await _plugin.zonedSchedule(
      id: streakReminderId,
      title: 'Streak at risk!',
      body: 'You still have unfinished habits today. Complete them before midnight!',
      scheduledDate: scheduledDate,
      notificationDetails: details,
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      matchDateTimeComponents: DateTimeComponents.time,
    );
  }

  Future<void> cancel(int id) async {
    if (!isSupported) return;
    await _plugin.cancel(id: id);
  }

  Future<void> cancelAll() async {
    if (!isSupported) return;
    await _plugin.cancelAll();
  }

  Future<void> rescheduleAll() async {
    if (!isSupported) return;
    if (!_initialized) await init();

    final settings = await loadSettings();
    if (!settings.enabled) {
      await cancelAll();
      return;
    }

    await scheduleDailyReminder(settings.time);
    await refreshStreakReminder();
  }

  tz.TZDateTime _nextInstanceOfTime(int hour, int minute) {
    final now = tz.TZDateTime.now(tz.local);
    var scheduled = tz.TZDateTime(
      tz.local,
      now.year,
      now.month,
      now.day,
      hour,
      minute,
    );
    if (!scheduled.isAfter(now)) {
      scheduled = scheduled.add(const Duration(days: 1));
    }
    return scheduled;
  }

  Future<void> showFamilySharingNotification(List<String> parentNames) async {
    if (!isSupported) return;
    if (!_initialized) await init();
    if (parentNames.isEmpty) {
      await cancelFamilySharingNotification();
      return;
    }
    final label = parentNames.length == 1
        ? parentNames.first
        : parentNames.join(', ');
    const androidDetails = AndroidNotificationDetails(
      _familyChannelId,
      _familyChannelName,
      channelDescription: _familyChannelDesc,
      importance: Importance.low,
      priority: Priority.low,
      ongoing: true,
      autoCancel: false,
      showWhen: false,
    );
    const darwinDetails = DarwinNotificationDetails();
    const details = NotificationDetails(
      android: androidDetails,
      iOS: darwinDetails,
    );
    try {
      await _plugin.show(
        id: familySharingNotificationId,
        title: 'Family Link',
        body: 'Family Link is sharing with $label',
        notificationDetails: details,
      );
    } catch (_) {}
  }

  Future<void> cancelFamilySharingNotification() async {
    if (!isSupported) return;
    try {
      await _plugin.cancel(id: familySharingNotificationId);
    } catch (_) {}
  }

  int _familyInviteNotifId(String linkId) {
    // Deterministic positive ID range separate from static IDs (1001..1003)
    final hash = linkId.codeUnits.fold<int>(0, (acc, c) => (acc * 31 + c) & 0x7FFFFFFF);
    return 2000 + (hash % 50000);
  }

  Future<void> _ensurePluginInitializedForBackground() async {
    if (!isSupported || _initialized) return;
    const androidInit =
        AndroidInitializationSettings('@drawable/ic_stat_peakmomentum');
    const darwinDetails = DarwinInitializationSettings(
      requestAlertPermission: false,
      requestBadgePermission: false,
      requestSoundPermission: false,
    );
    const initSettings = InitializationSettings(
      android: androidInit,
      iOS: darwinDetails,
    );
    await _plugin.initialize(settings: initSettings);
    _initialized = true;
  }

  Future<void> showFamilyInviteNotification({
    required String linkId,
    required String parentName,
    String? parentUsername,
    bool backgroundSafe = false,
  }) async {
    if (!isSupported) return;
    if (!_initialized) {
      if (backgroundSafe) {
        await _ensurePluginInitializedForBackground();
      } else {
        await init();
      }
    }

    final sender = (parentUsername != null && parentUsername.isNotEmpty)
        ? '$parentName (@$parentUsername)'
        : parentName;
    const androidDetails = AndroidNotificationDetails(
      _familyInviteChannelId,
      _familyInviteChannelName,
      channelDescription: _familyInviteChannelDesc,
      importance: Importance.high,
      priority: Priority.high,
      icon: '@drawable/ic_stat_peakmomentum',
    );
    const darwinDetails = DarwinNotificationDetails();
    const details = NotificationDetails(
      android: androidDetails,
      iOS: darwinDetails,
    );
    try {
      await _plugin.show(
        id: _familyInviteNotifId(linkId),
        title: 'Family Link Request',
        body: '$sender wants to see your screen time and progress. Open PeakMomentum to Allow or Decline.',
        notificationDetails: details,
      );
    } catch (_) {}
  }

  Future<void> cancelFamilyInviteNotification(String linkId) async {
    if (!isSupported) return;
    try {
      await _plugin.cancel(id: _familyInviteNotifId(linkId));
    } catch (_) {}
  }

  /// Fetch the current FCM token and save it to `users/{uid}/devices/{token}`.
  Future<void> syncFcmToken() async {
    if (!isSupported) return;
    final uid = _auth.currentUser?.uid;
    if (uid == null) return;

    try {
      final token = await _messaging.getToken();
      if (token != null && token.isNotEmpty) {
        await _saveFcmToken(token);
      }
    } catch (_) {
      // Non-fatal if FCM is unavailable (e.g. emulator without Play Services).
    }
  }

  Future<void> _saveFcmToken(String token) async {
    final uid = _auth.currentUser?.uid;
    if (uid == null || token.isEmpty) return;

    try {
      final oldToken = _currentFcmToken;
      if (oldToken != null && oldToken.isNotEmpty && oldToken != token) {
        await _db
            .collection('users')
            .doc(uid)
            .collection('devices')
            .doc(oldToken)
            .delete();
      }

      await _db
          .collection('users')
          .doc(uid)
          .collection('devices')
          .doc(token)
          .set({
        'platform':
            defaultTargetPlatform == TargetPlatform.iOS ? 'ios' : 'android',
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      _currentFcmToken = token;
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_prefFcmToken, token);
    } catch (_) {
      // Ignore transient Firestore errors; will retry on next app open or refresh.
    }
  }

  /// Delete the current device's FCM token doc before signing out.
  Future<void> deleteFcmTokenForSignOut() async {
    if (!isSupported) return;
    final uid = _auth.currentUser?.uid;
    if (uid == null) return;

    try {
      final prefs = await SharedPreferences.getInstance();
      final token = _currentFcmToken ??
          prefs.getString(_prefFcmToken) ??
          await _messaging.getToken();

      if (token != null && token.isNotEmpty) {
        await _db
            .collection('users')
            .doc(uid)
            .collection('devices')
            .doc(token)
            .delete();
      }

      _currentFcmToken = null;
      await prefs.remove(_prefFcmToken);
    } catch (_) {
      // Sign-out should still proceed if offline.
    }
  }
}
