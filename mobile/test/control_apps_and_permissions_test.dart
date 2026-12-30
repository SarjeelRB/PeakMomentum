import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:peakmomentum/models/shield_app.dart';
import 'package:peakmomentum/services/family_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('ShieldApp.resolveBlockedUntilMs', () {
    const baseMs = 1700000000000;

    test('whole day returns 0 (hard lock)', () {
      expect(
        ShieldApp.resolveBlockedUntilMs(
          ShieldApp.modeWholeDay,
          customMinutes: 60,
          nowMs: baseMs,
        ),
        0,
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
