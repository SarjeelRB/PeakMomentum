import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:peakmomentum/models/habit.dart';
import 'package:peakmomentum/models/shield_app.dart';
import 'package:peakmomentum/services/family_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Habit.defaultHabits clean first launch', () {
    test('no starter habit is pre-completed or has fake progress', () {
      final defaults = Habit.defaultHabits();
      expect(defaults, isNotEmpty);
      for (final h in defaults) {
        expect(h.done, isFalse, reason: '${h.name} should start incomplete');
        expect(h.progress, 0.0, reason: '${h.name} should start at 0 progress');
      }
    });
  });

  group('ShieldApp.resolveBlockedUntilMs', () {
    const baseMs = 1700000000000;

    test('whole day expires at 12:01 AM next day (local time)', () {
      final start = DateTime(2026, 12, 30, 14, 30);
      final expected = DateTime(2026, 12, 31, 0, 1).millisecondsSinceEpoch;
      expect(
        ShieldApp.resolveBlockedUntilMs(
          ShieldApp.modeWholeDay,
          customMinutes: 60,
          nowMs: start.millisecondsSinceEpoch,
        ),
        expected,
      );
    });

    test('30m block started at 11:50 PM continues past midnight to 12:20 AM', () {
      final lateNight = DateTime(2026, 12, 30, 23, 50);
      final expected = DateTime(2026, 12, 31, 0, 20).millisecondsSinceEpoch;
      expect(
        ShieldApp.resolveBlockedUntilMs(
          ShieldApp.modeThirtyMinutes,
          nowMs: lateNight.millisecondsSinceEpoch,
        ),
        expected,
      );
    });

    test('30m mode adds exactly 30 minutes', () {
      expect(
        ShieldApp.resolveBlockedUntilMs(
          ShieldApp.modeThirtyMinutes,
          nowMs: baseMs,
        ),
        baseMs + 30 * 60 * 1000,
      );
    });

    test('custom mode uses exact typed minutes without rounding', () {
      expect(
        ShieldApp.resolveBlockedUntilMs(
          ShieldApp.modeCustom,
          customMinutes: 20,
          nowMs: baseMs,
        ),
        baseMs + 20 * 60 * 1000,
      );
      expect(
        ShieldApp.resolveBlockedUntilMs(
          ShieldApp.modeCustom,
          customMinutes: 73,
          nowMs: baseMs,
        ),
        baseMs + 73 * 60 * 1000,
      );
      expect(
        ShieldApp.resolveBlockedUntilMs(
          ShieldApp.modeCustom,
          customMinutes: 120,
          nowMs: baseMs,
        ),
        baseMs + 120 * 60 * 1000,
      );
    });
  });

  group('ChildLinkPermissions persistence', () {
    test('defaults all three toggles to true for existing links', () async {
      SharedPreferences.setMockInitialValues({});
      final perms = await FamilyService.loadChildLinkPermissions('link_new');
      expect(perms.shareUsage, isTrue);
      expect(perms.shareHabits, isTrue);
      expect(perms.allowLimits, isTrue);
    });

    test('persists each of the three toggles independently', () async {
      SharedPreferences.setMockInitialValues({});
      await FamilyService.saveChildLinkPermissions(
        'link_a',
        const ChildLinkPermissions(
          shareUsage: false,
          shareHabits: true,
          allowLimits: false,
        ),
      );
      final loaded = await FamilyService.loadChildLinkPermissions('link_a');
      expect(loaded.shareUsage, isFalse);
      expect(loaded.shareHabits, isTrue);
      expect(loaded.allowLimits, isFalse);

      // Other links remain unaffected
      final other = await FamilyService.loadChildLinkPermissions('link_b');
      expect(other.shareUsage, isTrue);
      expect(other.shareHabits, isTrue);
      expect(other.allowLimits, isTrue);
    });
  });
}
