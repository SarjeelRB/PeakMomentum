import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/habit.dart';
import 'habit_detector.dart';
import 'notification_service.dart';
import 'rivals_service.dart';

class HabitStorageService {
  static const String _habitsKey = 'pm_habits';
  static const String _streakKey = 'pm_streak';
  static const String _freezesKey = 'pm_streak_freezes';
  static const String _lastResetKey = 'pm_last_reset';
  static const String _historyKey = 'pm_history';
  static const String _unitMigrationKey = 'pm_habit_unit_migrated_v1';

  /// Incremented whenever habits are saved so live tabs like ProgressScreen
  /// recalculate streak ("Days active") immediately inside IndexedStack.
  static final ValueNotifier<int> habitsDataVersion = ValueNotifier<int>(0);

  /// One-time migration: if unit == 'STEP' and goal contains a recognised
  /// number + unit, update unit & target from it.
  static Future<({List<Habit> habits, bool changed})> migrateUnitsIfNeeded(
      List<Habit> habits) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (prefs.getBool(_unitMigrationKey) == true) {
        return (habits: habits, changed: false);
      }

      bool changed = false;
      final migrated = habits.map((h) {
        if (h.unit.trim().toUpperCase() == 'STEP' || h.unit.trim().isEmpty) {
          final parsed = HabitDetector.parseNumberAndUnit(h.goal);
          if (parsed != null) {
            changed = true;
            return h.copyWith(unit: parsed.unit, target: parsed.target);
          }
        }
        return h;
      }).toList();

      await prefs.setBool(_unitMigrationKey, true);
      if (changed) {
        await saveHabits(migrated);
      }
      return (habits: migrated, changed: changed);
    } catch (_) {
      return (habits: habits, changed: false);
    }
  }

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
    return List<Habit>.from(Habit.defaultHabits());
  }

  /// Save the current list of habits to storage
  static Future<void> saveHabits(List<Habit> habits) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final encoded = json.encode(habits.map((h) => h.toMap()).toList());
      await prefs.setString(_habitsKey, encoded);
      habitsDataVersion.value++;
      await NotificationService.instance.refreshStreakReminder(
        habitsOverride: habits,
      );
      RivalsService.instance.scheduleProfileSync();
    } catch (_) {}
  }

  /// Load current streak count
  static Future<int> loadStreak() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getInt(_streakKey) ?? 0;
    } catch (_) {
      return 0;
    }
  }

  /// Save streak count
  static Future<void> saveStreak(int streak) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt(_streakKey, streak);
      RivalsService.instance.scheduleProfileSync();
    } catch (_) {}
  }

  static const String _frozenDatesKey = 'pm_frozen_dates';

  /// Load dates (yyyy-MM-dd) already protected by a streak freeze.
  static Future<Set<String>> loadFrozenDates() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getStringList(_frozenDatesKey);
      return raw == null ? <String>{} : raw.toSet();
    } catch (_) {
      return <String>{};
    }
  }

  /// Save dates (yyyy-MM-dd) already protected by a streak freeze.
  static Future<void> saveFrozenDates(Set<String> dates) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList(_frozenDatesKey, dates.toList()..sort());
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

  /// Pure helper computing the regular streak (`>= 1` habit/day) with
  /// idempotent streak freeze consumption.
  ///
  /// - Today is never frozen (the day is still in progress).
  /// - Each missed past day bridged to an earlier active day consumes 1 freeze
  ///   and is recorded in `frozenDates` so future recalculations never charge
  ///   twice for the same date.
  /// - Frozen days bridge the gap without adding +1 to the streak count and
  ///   never count toward `calculatePerfectStreak` (Levels 7-10 / Flawless Year).
  /// - Freezes are never wasted on gaps with no earlier active day within reach.
  static ({int streak, int freezesLeft, Set<String> frozenDates})
      calculateRegularStreakWithFreezes({
    required bool todayDone,
    required Map<String, Map<String, dynamic>> history,
    required int availableFreezes,
    required Set<String> alreadyFrozenDates,
    DateTime? now,
  }) {
    final ref = now ?? DateTime.now();
    var cursor = DateTime(ref.year, ref.month, ref.day);
    int streak = 0;
    int freezesLeft = availableFreezes < 0 ? 0 : availableFreezes;
    final frozenDates = Set<String>.from(alreadyFrozenDates);
    final pendingMissed = <String>[];

    if (todayDone) {
      streak = 1;
    }
    cursor = cursor.subtract(const Duration(days: 1));

    for (int i = 0; i < 3650; i++) {
      final key = cursor.toIso8601String().substring(0, 10);
      final entry = history[key];
      final done = (entry?['done'] as num?)?.toInt() ?? 0;
      final pct = (entry?['pct'] as num?)?.toInt() ?? 0;
      final isActive = done > 0 || pct > 0;
      final isAlreadyFrozen =
          frozenDates.contains(key) || entry?['frozen'] == true;

      if (isActive) {
        if (pendingMissed.isNotEmpty) {
          frozenDates.addAll(pendingMissed);
          freezesLeft -= pendingMissed.length;
          pendingMissed.clear();
        }
        streak++;
      } else if (isAlreadyFrozen) {
        frozenDates.add(key);
      } else {
        if (pendingMissed.length < freezesLeft) {
          pendingMissed.add(key);
        } else {
          break;
        }
      }
      cursor = cursor.subtract(const Duration(days: 1));
    }

    return (
      streak: streak,
      freezesLeft: freezesLeft < 0 ? 0 : freezesLeft,
      frozenDates: frozenDates,
    );
  }

  /// Recalculate current streak from completion history, today's habits,
  /// and available streak freezes. Persists updated streak, remaining freezes,
  /// frozen dates, and best streak.
  static Future<int> recalculateStreak() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final habits = await loadHabits();
      final history = await loadHistory();
      final storedStreak = prefs.getInt(_streakKey) ?? 0;
      final lastReset = prefs.getString(_lastResetKey);
      final today = DateTime.now().toIso8601String().substring(0, 10);
      if (lastReset != null && lastReset != today) {
        return storedStreak; // wait for the daily reset
      }
      final availableFreezes = await loadStreakFreezes();
      final alreadyFrozen = await loadFrozenDates();

      final todayDone = habits.any((h) => h.done);
      int streak;

      if (history.isNotEmpty) {
        final result = calculateRegularStreakWithFreezes(
          todayDone: todayDone,
          history: history,
          availableFreezes: availableFreezes,
          alreadyFrozenDates: alreadyFrozen,
        );
        streak = result.streak;
        if (result.freezesLeft != availableFreezes) {
          await prefs.setInt(_freezesKey, result.freezesLeft);
        }
        if (result.frozenDates.length != alreadyFrozen.length) {
          await prefs.setStringList(
            _frozenDatesKey,
            result.frozenDates.toList()..sort(),
          );
          var historyChanged = false;
          for (final dateKey in result.frozenDates) {
            if (!alreadyFrozen.contains(dateKey)) {
              final existing = Map<String, dynamic>.from(
                history[dateKey] ?? {'done': 0, 'total': habits.length, 'pct': 0},
              );
              existing['frozen'] = true;
              history[dateKey] = existing;
              historyChanged = true;
            }
          }
          if (historyChanged) {
            await prefs.setString(_historyKey, json.encode(history));
          }
        }
        if (streak == 0 && storedStreak > 0 && todayDone) {
          streak = storedStreak;
        }
      } else {
        streak = storedStreak > 0 ? storedStreak : (todayDone ? 1 : 0);
      }

      await prefs.setInt(_streakKey, streak);
      final savedBest = prefs.getInt('pm_best_streak') ?? 0;
      if (streak > savedBest) {
        await prefs.setInt('pm_best_streak', streak);
      }
      return streak;
    } catch (_) {
      return await loadStreak();
    }
  }

  /// Pure helper computing consecutive ZERO-MISS (100% perfect) days backwards
  /// from [today]: every single habit added on that day must be completed
  /// (`total > 0 && done >= total`). Missing even 1 habit or 1 day breaks the chain.
  static int calculatePerfectStreak({
    required bool todayHasHabits,
    required bool todayAllDone,
    required Map<String, Map<String, dynamic>> history,
    DateTime? now,
  }) {
    final ref = now ?? DateTime.now();
    var cursor = DateTime(ref.year, ref.month, ref.day);
    int perfectStreak = 0;

    if (todayHasHabits && todayAllDone) {
      perfectStreak = 1;
    }
    cursor = cursor.subtract(const Duration(days: 1));

    for (int i = 0; i < 3650; i++) {
      final key = cursor.toIso8601String().substring(0, 10);
      final entry = history[key];
      if (entry == null) break;
      final done = (entry['done'] as num?)?.toInt() ?? 0;
      final total = (entry['total'] as num?)?.toInt() ?? 0;
      if (total > 0 && done >= total) {
        perfectStreak++;
        cursor = cursor.subtract(const Duration(days: 1));
      } else {
        break;
      }
    }
    return perfectStreak;
  }

  /// Loads current consecutive ZERO-MISS (100% all-habits-done) streak days.
  static Future<int> loadPerfectStreak() async {
    try {
      final habits = await loadHabits();
      final history = await loadHistory();
      return calculatePerfectStreak(
        todayHasHabits: habits.isNotEmpty,
        todayAllDone: habits.isNotEmpty && habits.every((h) => h.done),
        history: history,
      );
    } catch (_) {
      return 0;
    }
  }

  /// Load best streak recorded on this device.
  static Future<int> loadBestStreak() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final current = prefs.getInt(_streakKey) ?? 0;
      final best = prefs.getInt('pm_best_streak') ?? current;
      return best > current ? best : current;
    } catch (_) {
      return 0;
    }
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

  /// Load daily habit completion history keyed by yyyy-MM-dd
  static Future<Map<String, Map<String, dynamic>>> loadHistory() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_historyKey);
      if (raw != null && raw.isNotEmpty) {
        final decoded = json.decode(raw) as Map<String, dynamic>;
        return decoded.map(
          (k, v) => MapEntry(k, Map<String, dynamic>.from(v as Map)),
        );
      }
    } catch (_) {}
    return {};
  }

  /// Total habits completed across all recorded history plus today.
  static Future<int> loadTotalHabitsDone() async {
    try {
      final habits = await loadHabits();
      final history = await loadHistory();
      final todayStr = DateTime.now().toIso8601String().substring(0, 10);
      int total = habits.where((h) => h.done).length;
      for (final entry in history.entries) {
        if (entry.key == todayStr) continue;
        total += (entry.value['done'] as num?)?.toInt() ?? 0;
      }
      return total;
    } catch (_) {
      return 0;
    }
  }

  /// Number of perfect days (all habits completed) across history plus today.
  static Future<int> loadPerfectDaysCount() async {
    try {
      final habits = await loadHabits();
      final history = await loadHistory();
      final todayStr = DateTime.now().toIso8601String().substring(0, 10);
      int perfect = 0;
      if (habits.isNotEmpty && habits.every((h) => h.done)) {
        perfect++;
      }
      for (final entry in history.entries) {
        if (entry.key == todayStr) continue;
        final done = (entry.value['done'] as num?)?.toInt() ?? 0;
        final total = (entry.value['total'] as num?)?.toInt() ?? 0;
        final pct = (entry.value['pct'] as num?)?.toInt() ?? 0;
        if ((total > 0 && done >= total) || pct >= 100) {
          perfect++;
        }
      }
      return perfect;
    } catch (_) {
      return 0;
    }
  }
}

class FocusStats {
  final int minutes;
  final int sessions;
  const FocusStats({required this.minutes, required this.sessions});
}

class FocusStorage {
  static const String _minsKey = 'pm_focus_mins_today';
  static const String _sessionsKey = 'pm_focus_sessions_today';
  static const String _dateKey = 'pm_focus_date';
  static const String _focusHistoryKey = 'pm_focus_history';

  /// Incremented whenever a focus session is saved so live tabs like
  /// Progress Snapshot refresh automatically inside IndexedStack.
  static final ValueNotifier<int> focusDataVersion = ValueNotifier<int>(0);

  static String _todayString() => DateTime.now().toIso8601String().substring(0, 10);

  static Future<FocusStats> loadToday() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final today = _todayString();
      if (prefs.getString(_dateKey) != today) {
        await prefs.setString(_dateKey, today);
        await prefs.setInt(_minsKey, 0);
        await prefs.setInt(_sessionsKey, 0);
        return const FocusStats(minutes: 0, sessions: 0);
      }
      return FocusStats(
        minutes: prefs.getInt(_minsKey) ?? 0,
        sessions: prefs.getInt(_sessionsKey) ?? 0,
      );
    } catch (_) {
      return const FocusStats(minutes: 0, sessions: 0);
    }
  }

  static Future<FocusStats> addSession(int minutes) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final today = _todayString();
      int curMins = prefs.getInt(_minsKey) ?? 0;
      int curSessions = prefs.getInt(_sessionsKey) ?? 0;
      if (prefs.getString(_dateKey) != today) {
        curMins = 0;
        curSessions = 0;
      }
      final nextMins = curMins + minutes;
      final nextSessions = curSessions + 1;

      await prefs.setString(_dateKey, today);
      await prefs.setInt(_minsKey, nextMins);
      await prefs.setInt(_sessionsKey, nextSessions);

      final rawHist = prefs.getString(_focusHistoryKey);
      final Map<String, dynamic> hist =
          rawHist != null && rawHist.isNotEmpty ? Map<String, dynamic>.from(json.decode(rawHist)) : {};
      hist[today] = nextMins;
      await prefs.setString(_focusHistoryKey, json.encode(hist));
      focusDataVersion.value++;
      RivalsService.instance.scheduleProfileSync();

      return FocusStats(minutes: nextMins, sessions: nextSessions);
    } catch (_) {
      return FocusStats(minutes: minutes, sessions: 1);
    }
  }

  static Future<int> loadWeekMinutes() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final todayStats = await loadToday();
      final rawHist = prefs.getString(_focusHistoryKey);
      final Map<String, dynamic> hist =
          rawHist != null && rawHist.isNotEmpty ? Map<String, dynamic>.from(json.decode(rawHist)) : {};

      final now = DateTime.now();
      final todayStr = _todayString();
      int total = 0;
      for (int i = 0; i < 7; i++) {
        final d = now.subtract(Duration(days: i)).toIso8601String().substring(0, 10);
        if (d == todayStr) {
          total += todayStats.minutes;
        } else {
          total += (hist[d] as num?)?.toInt() ?? 0;
        }
      }
      return total;
    } catch (_) {
      return 0;
    }
  }

  static Future<int> loadTotalMinutes() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final todayStats = await loadToday();
      final rawHist = prefs.getString(_focusHistoryKey);
      final Map<String, dynamic> hist = rawHist != null && rawHist.isNotEmpty
          ? Map<String, dynamic>.from(json.decode(rawHist))
          : {};
      final todayStr = _todayString();
      int total = todayStats.minutes;
      for (final entry in hist.entries) {
        if (entry.key == todayStr) continue;
        total += (entry.value as num?)?.toInt() ?? 0;
      }
      return total;
    } catch (_) {
      return 0;
    }
  }

  static Future<int> loadMinutesSinceMonday() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final todayStats = await loadToday();
      final rawHist = prefs.getString(_focusHistoryKey);
      final Map<String, dynamic> hist = rawHist != null && rawHist.isNotEmpty
          ? Map<String, dynamic>.from(json.decode(rawHist))
          : {};

      final now = DateTime.now();
      final monday = DateTime(now.year, now.month, now.day)
          .subtract(Duration(days: now.weekday - 1));
      final todayStr = _todayString();
      int total = 0;
      for (int i = 0; i < now.weekday; i++) {
        final d = monday.add(Duration(days: i)).toIso8601String().substring(0, 10);
        if (d == todayStr) {
          total += todayStats.minutes;
        } else {
          total += (hist[d] as num?)?.toInt() ?? 0;
        }
      }
      return total;
    } catch (_) {
      return 0;
    }
  }

  /// Returns the last 7 days of focus minutes chronologically (oldest first).
  static Future<List<({DateTime date, String singleLabel, int minutes})>>
      loadLast7DaysMinutes() async {
    const daySingle = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
    final now = DateTime.now();
    try {
      final prefs = await SharedPreferences.getInstance();
      final todayStats = await loadToday();
      final rawHist = prefs.getString(_focusHistoryKey);
      final Map<String, dynamic> hist = rawHist != null && rawHist.isNotEmpty
          ? Map<String, dynamic>.from(json.decode(rawHist))
          : {};
      final todayStr = _todayString();

      return List.generate(7, (idx) {
        final d = now.subtract(Duration(days: 6 - idx));
        final key = d.toIso8601String().substring(0, 10);
        final mins = key == todayStr
            ? todayStats.minutes
            : (hist[key] as num?)?.toInt() ?? 0;
        return (
          date: DateTime(d.year, d.month, d.day),
          singleLabel: daySingle[d.weekday - 1],
          minutes: mins < 0 ? 0 : mins,
        );
      });
    } catch (_) {
      return List.generate(7, (idx) {
        final d = now.subtract(Duration(days: 6 - idx));
        return (
          date: DateTime(d.year, d.month, d.day),
          singleLabel: daySingle[d.weekday - 1],
          minutes: 0,
        );
      });
    }
  }
}

class WeeklyDayStat {
  final String shortLabel;
  final String singleLabel;
  final double completion; // 0.0..1.0
  const WeeklyDayStat({
    required this.shortLabel,
    required this.singleLabel,
    required this.completion,
  });
}

class WeeklyStats {
  final String dateRangeLabel;
  final String weekCacheKey;
  final int streak;
  final int avgCompletionPct;
  final int completedTargets;
  final int totalTargets;
  final int focusMinutes;
  final int blockedAttempts;
  final int minutesSaved;
  final List<WeeklyDayStat> days;
  final List<Habit> topHabits;
  final bool hasData;

  const WeeklyStats({
    required this.dateRangeLabel,
    required this.weekCacheKey,
    required this.streak,
    required this.avgCompletionPct,
    required this.completedTargets,
    required this.totalTargets,
    required this.focusMinutes,
    required this.blockedAttempts,
    required this.minutesSaved,
    required this.days,
    required this.topHabits,
    required this.hasData,
  });

  static const _months = [
    'JAN', 'FEB', 'MAR', 'APR', 'MAY', 'JUN',
    'JUL', 'AUG', 'SEP', 'OCT', 'NOV', 'DEC',
  ];
  static const _dayShort = ['MON', 'TUE', 'WED', 'THU', 'FRI', 'SAT', 'SUN'];
  static const _daySingle = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];

  static Future<WeeklyStats> load({
    required int blockedAttempts,
    required int minutesSaved,
  }) async {
    final now = DateTime.now();
    final start = now.subtract(const Duration(days: 6));
    final dateRangeLabel =
        '${_months[start.month - 1]} ${start.day} — ${_months[now.month - 1]} ${now.day}, ${now.year}';
    final weekCacheKey =
        '${start.toIso8601String().substring(0, 10)}_${now.toIso8601String().substring(0, 10)}';

    final habits = await HabitStorageService.loadHabits();
    final streak = await HabitStorageService.loadStreak();
    final history = await HabitStorageService.loadHistory();
    final focusMins = await FocusStorage.loadWeekMinutes();

    final todayStr = now.toIso8601String().substring(0, 10);
    final todayDone = habits.where((h) => h.done).length;
    final todayTotal = habits.length;

    final List<WeeklyDayStat> days = [];
    int sumPct = 0;
    int countedDays = 0;
    int completedTargets = 0;
    int totalTargets = 0;

    for (int i = 6; i >= 0; i--) {
      final d = now.subtract(Duration(days: i));
      final key = d.toIso8601String().substring(0, 10);
      double frac = 0.0;
      if (key == todayStr) {
        if (todayTotal > 0) {
          frac = todayDone / todayTotal;
          completedTargets += todayDone;
          totalTargets += todayTotal;
          sumPct += (frac * 100).round();
          countedDays++;
        }
      } else if (history.containsKey(key)) {
        final h = history[key]!;
        final done = (h['done'] as num?)?.toInt() ?? 0;
        final total = (h['total'] as num?)?.toInt() ?? 0;
        final pct = (h['pct'] as num?)?.toInt() ?? 0;
        frac = (pct / 100.0).clamp(0.0, 1.0);
        completedTargets += done;
        totalTargets += total;
        sumPct += pct;
        countedDays++;
      }

      days.add(WeeklyDayStat(
        shortLabel: _dayShort[d.weekday - 1],
        singleLabel: _daySingle[d.weekday - 1],
        completion: frac,
      ));
    }

    final avgPct = countedDays > 0 ? (sumPct / countedDays).round() : 0;
    final hasAnyHistory = history.isNotEmpty || todayDone > 0 || focusMins > 0 || blockedAttempts > 0;

    final sortedHabits = List<Habit>.from(habits)
      ..sort((a, b) => b.completionPercentage.compareTo(a.completionPercentage));

    return WeeklyStats(
      dateRangeLabel: dateRangeLabel,
      weekCacheKey: weekCacheKey,
      streak: streak,
      avgCompletionPct: avgPct,
      completedTargets: completedTargets,
      totalTargets: totalTargets,
      focusMinutes: focusMins,
      blockedAttempts: blockedAttempts,
      minutesSaved: minutesSaved,
      days: days,
      topHabits: sortedHabits.take(3).toList(),
      hasData: hasAnyHistory,
    );
  }
}
