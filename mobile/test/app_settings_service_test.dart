import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:peakmomentum/services/app_settings_service.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('AppSettingsService loads defaults and persists all 5 settings', () async {
    final s = AppSettingsService.instance;
    await s.init();

    expect(s.hapticsEnabled, isTrue);
    expect(s.biometricLockEnabled, isFalse);
    expect(s.focusGuardWindow, '5:00 PM – 8:00 PM');
    expect(s.defaultDelaySecs, 10);
    expect(s.defaultSessionMins, 5);

    await s.setHapticsEnabled(false);
    await s.setBiometricLockEnabled(true);
    await s.setFocusGuardWindow('9:00 AM – 12:00 PM');
    await s.setDefaultDelaySecs(25);
    await s.setDefaultSessionMins(12);

    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getBool('pm_haptics_enabled'), isFalse);
    expect(prefs.getBool('pm_biometric_lock_enabled'), isTrue);
    expect(prefs.getString('pm_focus_guard_window'), '9:00 AM – 12:00 PM');
    expect(prefs.getInt('pm_default_delay_secs'), 25);
    expect(prefs.getInt('pm_default_session_mins'), 12);

    // Reload and verify persistence
    await s.init();
    expect(s.hapticsEnabled, isFalse);
    expect(s.biometricLockEnabled, isTrue);
    expect(s.focusGuardWindow, '9:00 AM – 12:00 PM');
    expect(s.defaultDelaySecs, 25);
    expect(s.defaultSessionMins, 12);

    // Calling haptics while disabled does not throw
    s.lightImpact();
    s.heavyImpact();
    s.selectionClick();
  });

  test('AppSettingsService clamps delay/session and parses Focus Guard windows', () async {
    final s = AppSettingsService.instance;
    await s.init();

    await s.setDefaultDelaySecs(1);
    expect(s.defaultDelaySecs, 5);
    await s.setDefaultDelaySecs(999);
    expect(s.defaultDelaySecs, 120);

    await s.setDefaultSessionMins(0);
    expect(s.defaultSessionMins, 1);
    await s.setDefaultSessionMins(999);
    expect(s.defaultSessionMins, 60);

    final off = AppSettingsService.parseFocusGuardWindow('Off');
    expect(off.enabled, isFalse);

    final morning = AppSettingsService.parseFocusGuardWindow('9:00 AM – 12:00 PM');
    expect(morning.enabled, isTrue);
    expect(morning.start, '09:00');
    expect(morning.end, '12:00');

    final evening = AppSettingsService.parseFocusGuardWindow('5:00 PM – 8:00 PM');
    expect(evening.enabled, isTrue);
    expect(evening.start, '17:00');
    expect(evening.end, '20:00');

    final night = AppSettingsService.parseFocusGuardWindow('8:00 PM – 11:00 PM');
    expect(night.enabled, isTrue);
    expect(night.start, '20:00');
    expect(night.end, '23:00');
  });
}
