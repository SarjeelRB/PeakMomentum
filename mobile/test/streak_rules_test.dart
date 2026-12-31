import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:peakmomentum/services/habit_storage_service.dart';
import 'package:peakmomentum/services/rivals_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

String _dateKey(DateTime dt) => dt.toIso8601String().substring(0, 10);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Regular streak (>=1 habit/day)', () {
    test('counts partial days and starts from yesterday if today is incomplete',
        () async {
      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day);
      final history = {
        _dateKey(today.subtract(const Duration(days: 1))): {
          'done': 1,
          'total': 3,
          'pct': 33,
        },
        _dateKey(today.subtract(const Duration(days: 2))): {
          'done': 3,
          'total': 3,
          'pct': 100,
        },
        _dateKey(today.subtract(const Duration(days: 3))): {
          'done': 2,
          'total': 3,
          'pct': 67,
        },
        // Missed day breaks the chain before day 3.
        _dateKey(today.subtract(const Duration(days: 4))): {
          'done': 0,
          'total': 3,
          'pct': 0,
        },
        _dateKey(today.subtract(const Duration(days: 5))): {
          'done': 3,
          'total': 3,
          'pct': 100,
        },
      };

      SharedPreferences.setMockInitialValues({
        'pm_habits': jsonEncode([
          {'id': '1', 'name': 'Read', 'done': false},
          {'id': '2', 'name': 'Walk', 'done': false},
          {'id': '3', 'name': 'Meditate', 'done': false},
        ]),
        'pm_history': jsonEncode(history),
        'pm_streak': 0,
        'pm_streak_freezes': 0,
      });

      final beforeToday = await HabitStorageService.recalculateStreak();
      expect(beforeToday, 3);

      // Completing just 1 of 3 habits today extends the regular streak to 4.
      SharedPreferences.setMockInitialValues({
        'pm_habits': jsonEncode([
          {'id': '1', 'name': 'Read', 'done': true},
          {'id': '2', 'name': 'Walk', 'done': false},
          {'id': '3', 'name': 'Meditate', 'done': false},
        ]),
        'pm_history': jsonEncode(history),
        'pm_streak': beforeToday,
        'pm_streak_freezes': 0,
      });

      final afterOneToday = await HabitStorageService.recalculateStreak();
      expect(afterOneToday, 4);
    });
  });

  group('Streak freezes', () {
    test('bridges a missed day, consumes 1 freeze, and does not charge twice',
        () async {
      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day);
      final missedKey = _dateKey(today.subtract(const Duration(days: 2)));
      final history = {
        _dateKey(today.subtract(const Duration(days: 1))): {
          'done': 1,
          'total': 3,
          'pct': 33,
        },
        // day -2 is missed (done: 0)
        missedKey: {
          'done': 0,
          'total': 3,
          'pct': 0,
        },
        _dateKey(today.subtract(const Duration(days: 3))): {
          'done': 3,
          'total': 3,
          'pct': 100,
        },
        _dateKey(today.subtract(const Duration(days: 4))): {
          'done': 2,
          'total': 3,
          'pct': 67,
        },
      };

      SharedPreferences.setMockInitialValues({
        'pm_habits': jsonEncode([
          {'id': '1', 'name': 'Read', 'done': false},
          {'id': '2', 'name': 'Walk', 'done': false},
          {'id': '3', 'name': 'Meditate', 'done': false},
        ]),
        'pm_history': jsonEncode(history),
        'pm_streak': 0,
        'pm_streak_freezes': 2,
      });

      final firstRun = await HabitStorageService.recalculateStreak();
      // Counts active days (-1, -3, -4 = 3); missed day -2 bridges without +1.
      expect(firstRun, 3);
      expect(await HabitStorageService.loadStreakFreezes(), 1);
      final frozen = await HabitStorageService.loadFrozenDates();
      expect(frozen, contains(missedKey));

      // Calling recalculateStreak again must be idempotent (still 1 freeze left).
      final secondRun = await HabitStorageService.recalculateStreak();
      expect(secondRun, 3);
      expect(await HabitStorageService.loadStreakFreezes(), 1);
    });

    test('miss 3 consecutive days breaks streak and uses no freeze', () async {
      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day);
      final history = {
        _dateKey(today.subtract(const Duration(days: 1))): {
          'done': 0,
          'total': 3,
          'pct': 0,
        },
        _dateKey(today.subtract(const Duration(days: 2))): {
          'done': 0,
          'total': 3,
          'pct': 0,
        },
        _dateKey(today.subtract(const Duration(days: 3))): {
          'done': 0,
          'total': 3,
          'pct': 0,
        },
        _dateKey(today.subtract(const Duration(days: 4))): {
          'done': 3,
          'total': 3,
          'pct': 100,
        },
      };

      SharedPreferences.setMockInitialValues({
        'pm_habits': jsonEncode([
          {'id': '1', 'name': 'Read', 'done': false},
          {'id': '2', 'name': 'Walk', 'done': false},
          {'id': '3', 'name': 'Meditate', 'done': false},
        ]),
        'pm_history': jsonEncode(history),
        'pm_streak': 5,
        'pm_streak_freezes': 2,
      });

      final streak = await HabitStorageService.recalculateStreak();
      expect(streak, 0);
      expect(await HabitStorageService.loadStreakFreezes(), 2);
      expect(await HabitStorageService.loadFrozenDates(), isEmpty);
    });

    test(
        'opening Progress first on a new day before daily reset does not consume a freeze',
        () async {
      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day);
      final yesterdayKey = _dateKey(today.subtract(const Duration(days: 1)));
      final twoDaysAgoKey = _dateKey(today.subtract(const Duration(days: 2)));

      // Yesterday's completed habit is still in pm_habits (not archived yet)
      // because checkDailyReset has not run yet.
      SharedPreferences.setMockInitialValues({
        'pm_last_reset': yesterdayKey,
        'pm_habits': jsonEncode([
          {'id': '1', 'name': 'Read', 'done': true},
          {'id': '2', 'name': 'Walk', 'done': false},
          {'id': '3', 'name': 'Meditate', 'done': false},
        ]),
        'pm_history': jsonEncode({
          twoDaysAgoKey: {'done': 2, 'total': 3, 'pct': 67},
        }),
        'pm_streak': 2,
        'pm_streak_freezes': 2,
      });

      // Step 1: Progress calls recalculateStreak() before checkDailyReset.
      final beforeReset = await HabitStorageService.recalculateStreak();
      expect(beforeReset, 2);
      expect(await HabitStorageService.loadStreakFreezes(), 2);
      expect(await HabitStorageService.loadFrozenDates(), isEmpty);

      // Step 2: Habits runs checkDailyReset (archives yesterday's 1/3 done),
      // then calls recalculateStreak().
      final loaded = await HabitStorageService.loadHabits();
      final afterResetHabits = await HabitStorageService.checkDailyReset(loaded);
      await HabitStorageService.saveHabits(afterResetHabits);
      final afterReset = await HabitStorageService.recalculateStreak();

      expect(afterReset, 2);
      expect(await HabitStorageService.loadStreakFreezes(), 2);
      expect(await HabitStorageService.loadFrozenDates(), isEmpty);
    });

    test('does not waste freezes when there is no earlier active day', () {
      final res = HabitStorageService.calculateRegularStreakWithFreezes(
        todayDone: false,
        history: {
          '2026-12-30': {'done': 0, 'total': 3, 'pct': 0},
        },
        availableFreezes: 2,
        alreadyFrozenDates: const {},
        now: DateTime(2026, 12, 31),
      );
      expect(res.streak, 0);
      expect(res.freezesLeft, 2);
      expect(res.frozenDates, isEmpty);
    });

    test('frozen days never count toward zero-miss perfectStreak', () {
      final now = DateTime(2026, 12, 31);
      final history = {
        _dateKey(now.subtract(const Duration(days: 1))): {
          'done': 0,
          'total': 3,
          'pct': 0,
          'frozen': true,
        },
        _dateKey(now.subtract(const Duration(days: 2))): {
          'done': 3,
          'total': 3,
          'pct': 100,
        },
      };
      expect(
        HabitStorageService.calculatePerfectStreak(
          todayHasHabits: true,
          todayAllDone: true,
          history: history,
          now: now,
        ),
        1,
      );
    });
  });

  group('Zero-miss 100% streak rule for Levels 7-10', () {
    test('keeps Level 7 locked until both streak and perfectStreak hit 365', () {
      expect(
        RivalsService.levelForStreak(400, perfectStreak: 10),
        lessThan(7),
      );
      expect(
        RivalsService.levelForStreak(365, perfectStreak: 365),
        equals(7),
      );

      final now = DateTime(2026, 12, 29);
      final partialHistory = {
        _dateKey(now.subtract(const Duration(days: 1))): {
          'done': 2,
          'total': 3,
          'pct': 67,
        },
        _dateKey(now.subtract(const Duration(days: 2))): {
          'done': 3,
          'total': 3,
          'pct': 100,
        },
      };
      expect(
        HabitStorageService.calculatePerfectStreak(
          todayHasHabits: true,
          todayAllDone: true,
          history: partialHistory,
          now: now,
        ),
        1,
      );
    });
  });
}
