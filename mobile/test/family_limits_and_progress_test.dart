import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:peakmomentum/services/family_service.dart';
import 'package:peakmomentum/services/habit_storage_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Family Link parent limit sync & ack', () {
    test('persistParentRulesToPrefs writes authoritative rules for native Prefs',
        () async {
      SharedPreferences.setMockInitialValues({});
      await FamilyService.persistParentRulesToPrefs(
        hardBlocked: ['com.flipkart.android'],
        limits: {
          'com.google.android.youtube': {
            'dailyMinutes': 30,
            'maxOpens': 5,
            'delaySeconds': 0,
            'breathingEnabled': false,
          },
        },
        parentSources: {
          'com.flipkart.android': 'Parent',
          'com.google.android.youtube': 'Parent',
        },
        studySchedules: const [],
      );

      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getBool('pm_parent_has_rules'), isTrue);
      expect(
        jsonDecode(prefs.getString('pm_parent_blocked_apps')!),
        ['com.flipkart.android'],
      );
      expect(
        (jsonDecode(prefs.getString('pm_parent_limits')!) as Map)
            .containsKey('com.google.android.youtube'),
        isTrue,
      );

      // Clearing parent rules resets has_rules and blocked list (handles delete/end).
      await FamilyService.persistParentRulesToPrefs(
        hardBlocked: const [],
        limits: const {},
        parentSources: const {},
        studySchedules: const [],
      );
      expect(prefs.getBool('pm_parent_has_rules'), isFalse);
      expect(jsonDecode(prefs.getString('pm_parent_blocked_apps')!), isEmpty);
    });

    test('isLimitAppliedByAck distinguishes Waiting for device vs Applied', () {
      final t1 = DateTime(2026, 12, 30, 10, 0);
      final t2 = DateTime(2026, 12, 30, 10, 5);
      final limit = ParentAppLimit(
        packageName: 'com.flipkart.android',
        blocked: true,
        updatedAt: t2,
      );

      expect(FamilyService.isLimitAppliedByAck(limit, null), isFalse);
      expect(
        FamilyService.isLimitAppliedByAck(
          limit,
          LimitsAck(
            appliedAt: t1,
            limitCount: 1,
            packages: {'com.flipkart.android': t1},
          ),
        ),
        isFalse,
      );
      expect(
        FamilyService.isLimitAppliedByAck(
          limit,
          LimitsAck(
            appliedAt: t2,
            limitCount: 1,
            packages: {'com.flipkart.android': t2},
          ),
        ),
        isTrue,
      );
    });
  });

  group('Progress Days active & Focus Snapshot persistence', () {
    test('recalculateStreak fixes stale 0d Days active from completed habits',
        () async {
      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day);
      final yKey = today.subtract(const Duration(days: 1)).toIso8601String().substring(0, 10);

      SharedPreferences.setMockInitialValues({
        'pm_habits': jsonEncode([
          {'id': '1', 'name': 'Read', 'done': true},
        ]),
        'pm_history': jsonEncode({
          yKey: {'done': 1, 'total': 1, 'pct': 100},
        }),
        'pm_streak': 0, // stale cached 0d
      });

      final recalculated = await HabitStorageService.recalculateStreak();
      expect(recalculated, 2);
      expect(await HabitStorageService.loadStreak(), 2);
    });

    test('completed focus session persists across simulated app restart',
        () async {
      SharedPreferences.setMockInitialValues({});
      final versionBefore = FocusStorage.focusDataVersion.value;

      final saved = await FocusStorage.addSession(25);
      expect(saved.minutes, 25);
      expect(saved.sessions, 1);
      expect(FocusStorage.focusDataVersion.value, versionBefore + 1);

      // Simulate restart by reading straight from SharedPreferences loaders.
      final weekDays = await FocusStorage.loadLast7DaysMinutes();
      expect(weekDays.length, 7);
      expect(weekDays.last.minutes, 25);
      expect(await FocusStorage.loadWeekMinutes(), 25);
    });
  });
}
