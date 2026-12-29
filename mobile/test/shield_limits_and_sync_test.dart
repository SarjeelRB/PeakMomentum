import 'package:flutter_test/flutter_test.dart';
import 'package:peakmomentum/models/shield_app.dart';
import 'package:peakmomentum/services/shield_service.dart';

void main() {
  group('ShieldApp.isOverLimit', () {
    test('uses strict > for opens and keeps >= for minutes', () {
      final app = ShieldApp(
        id: 'com.example.video',
        name: 'Video',
        icon: '▶️',
        usageMinutes: 29,
        dailyLimitMinutes: 30,
        openCount: 5,
        maxOpens: 5,
      );

      // 5 opens with maxOpens=5 is allowed (not over limit).
      expect(app.isOverLimit, isFalse);

      // 6th open exceeds maxOpens=5.
      app.openCount = 6;
      expect(app.isOverLimit, isTrue);

      // Minutes check remains >=.
      app.openCount = 1;
      app.usageMinutes = 30;
      expect(app.isOverLimit, isTrue);
    });

    test('supports 30-min timed block and whole-day block modes', () {
      const now = 1000000;
      final timed = ShieldApp(
        id: 'com.google.android.youtube',
        name: 'YouTube',
        icon: '▶️',
        blockMode: ShieldApp.modeThirtyMinutes,
        blockedUntilMs: now + ShieldApp.thirtyMinutesMs,
      );
      expect(timed.isTimedBlockActiveAt(now), isTrue);
      expect(timed.remainingTimedBlockMinutes(now), 30);
      expect(timed.isTimedBlockActiveAt(now + ShieldApp.thirtyMinutesMs), isFalse);
      expect(timed.remainingTimedBlockMinutes(now + ShieldApp.thirtyMinutesMs), 0);

      final roundTrip = ShieldApp.fromJson(timed.toJson());
      expect(roundTrip.blockMode, ShieldApp.modeThirtyMinutes);
      expect(roundTrip.blockedUntilMs, now + ShieldApp.thirtyMinutesMs);

      final wholeDay = ShieldApp(
        id: 'com.instagram.android',
        name: 'Instagram',
        icon: '📸',
        isHardLocked: true,
      );
      expect(wholeDay.blockMode, ShieldApp.modeWholeDay);
      expect(wholeDay.isStrictBlocked, isTrue);
    });
  });

  group('ShieldService.computeNativeBlockDelta', () {
    test('adds only new native blocks on same day and never double-counts', () {
      final first = ShieldService.computeNativeBlockDelta(
        lastSyncedDate: null,
        lastSyncedCount: 0,
        nativeDate: '2026-12-29',
        nativeCount: 3,
      );
      expect(first.delta, 3);
      expect(first.nextBaseline, 3);

      final repeat = ShieldService.computeNativeBlockDelta(
        lastSyncedDate: '2026-12-29',
        lastSyncedCount: first.nextBaseline,
        nativeDate: '2026-12-29',
        nativeCount: 3,
      );
      expect(repeat.delta, 0);
      expect(repeat.nextBaseline, 3);

      final growth = ShieldService.computeNativeBlockDelta(
        lastSyncedDate: '2026-12-29',
        lastSyncedCount: repeat.nextBaseline,
        nativeDate: '2026-12-29',
        nativeCount: 5,
      );
      expect(growth.delta, 2);
      expect(growth.nextBaseline, 5);
    });

    test('handles midnight rollover and unexpected counter reset safely', () {
      final nextDay = ShieldService.computeNativeBlockDelta(
        lastSyncedDate: '2026-12-29',
        lastSyncedCount: 5,
        nativeDate: '2026-12-30',
        nativeCount: 2,
      );
      expect(nextDay.delta, 2);
      expect(nextDay.nextBaseline, 2);

      final resetSameDay = ShieldService.computeNativeBlockDelta(
        lastSyncedDate: '2026-12-30',
        lastSyncedCount: 5,
        nativeDate: '2026-12-30',
        nativeCount: 1,
      );
      expect(resetSameDay.delta, 0);
      expect(resetSameDay.nextBaseline, 1);

      final negative = ShieldService.computeNativeBlockDelta(
        lastSyncedDate: '2026-12-30',
        lastSyncedCount: 4,
        nativeDate: '2026-12-30',
        nativeCount: -1,
      );
      expect(negative.delta, 0);
      expect(negative.nextBaseline, 4);
    });
  });
}
