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
      });

      final afterOneToday = await HabitStorageService.recalculateStreak();
      expect(afterOneToday, 4);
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
