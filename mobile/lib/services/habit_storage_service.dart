import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/habit.dart';

class HabitStorageService {
  static const String _habitsKey = 'pm_habits';
  static const String _streakKey = 'pm_streak';
  static const String _freezesKey = 'pm_streak_freezes';
  static const String _lastResetKey = 'pm_last_reset';
  static const String _historyKey = 'pm_history';

  /// Load all habits from storage or return default habits
  static Future<List<Habit>> loadHabits() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final String? habitsJson = prefs.getString(_habitsKey);
      if (habitsJson != null && habitsJson.isNotEmpty) {
        final List<dynamic> decoded = json.decode(habitsJson);
        return decoded
            .map((item) => Habit.fromMap(Map<String, dynamic>.from(item)))
            .toList();
      }
    } catch (e) {
      // In case of parsing error or platform channel failure, fall back to defaults
    }
    return Habit.defaultHabits();
  }

  /// Save the current list of habits to storage
  static Future<void> saveHabits(List<Habit> habits) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final encoded = json.encode(habits.map((h) => h.toMap()).toList());
      await prefs.setString(_habitsKey, encoded);
    } catch (_) {}
  }

  /// Load current streak count
  static Future<int> loadStreak() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getInt(_streakKey) ?? 12;
    } catch (_) {
      return 12;
    }
  }

  /// Save streak count
  static Future<void> saveStreak(int streak) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt(_streakKey, streak);
    } catch (_) {}
  }

  /// Load available streak freezes
  static Future<int> loadStreakFreezes() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getInt(_freezesKey) ?? 2;
    } catch (_) {
      return 2;
    }
  }

  /// Save streak freezes
  static Future<void> saveStreakFreezes(int count) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt(_freezesKey, count);
    } catch (_) {}
  }

  /// Check if the date has rolled over and reset daily progress if needed
  static Future<List<Habit>> checkDailyReset(List<Habit> habits) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final String today = DateTime.now().toIso8601String().substring(0, 10);
      final String? lastReset = prefs.getString(_lastResetKey);

      if (lastReset != null && lastReset != today) {
        // Record yesterday's completion in history
        final doneCount = habits.where((h) => h.done).length;
        final pct = habits.isEmpty ? 0 : ((doneCount / habits.length) * 100).round();

        // Update history
        final String? historyJson = prefs.getString(_historyKey);
        Map<String, dynamic> history = {};
        if (historyJson != null) {
          try {
            history = Map<String, dynamic>.from(json.decode(historyJson));
          } catch (_) {}
        }
        history[lastReset] = {'pct': pct, 'done': doneCount, 'total': habits.length};
        await prefs.setString(_historyKey, json.encode(history));

        // Reset habits for new day
        final resetHabits = habits.map((h) => h.copyWith(done: false, progress: 0.0)).toList();
        await saveHabits(resetHabits);
        await prefs.setString(_lastResetKey, today);
        return resetHabits;
      } else if (lastReset == null) {
        await prefs.setString(_lastResetKey, today);
      }
    } catch (_) {}
    return habits;
  }
}
