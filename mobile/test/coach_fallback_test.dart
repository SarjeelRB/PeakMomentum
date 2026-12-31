import 'package:flutter_test/flutter_test.dart';
import 'package:peakmomentum/services/coach_service.dart';

void main() {
  group('CoachService local fallbacks', () {
    test('buildLocalDailyBrief uses real habits, streak, focus, and time', () {
      const ctx = CoachContext(
        streak: 7,
        bestStreak: 12,
        habitsDone: 3,
        habitsTotal: 5,
        habitNames: ['Study', 'Walk', 'Read', 'Water', 'Sleep'],
        focusMinsToday: 45,
        blockedAttempts: 2,
        hourOfDay: 14,
      );

      final brief = CoachService.buildLocalDailyBrief(ctx);
      expect(brief, contains('Good afternoon.'));
      expect(brief, contains('7-day streak'));
      expect(brief, contains('3/5 habits done'));
      expect(brief, contains('2 left'));
      expect(brief, contains('45m focused'));
      expect(brief, contains('2 distractions blocked'));
    });

    test('buildLocalDailyBrief handles all habits completed and zero habits', () {
      const allDone = CoachContext(
        streak: 1,
        bestStreak: 1,
        habitsDone: 2,
        habitsTotal: 2,
        habitNames: ['A', 'B'],
        focusMinsToday: 0,
        blockedAttempts: 0,
        hourOfDay: 22,
      );
      expect(CoachService.buildLocalDailyBrief(allDone), contains('all 2 habits are done'));

      const empty = CoachContext(
        streak: 0,
        bestStreak: 0,
        habitsDone: 0,
        habitsTotal: 0,
        habitNames: [],
        focusMinsToday: 0,
        blockedAttempts: 0,
        hourOfDay: 8,
      );
      expect(CoachService.buildLocalDailyBrief(empty), contains('Good morning.'));
      expect(CoachService.buildLocalDailyBrief(empty), contains('add your first habit'));
    });

    test('buildLocalWeeklyReview reflects real weekly stats', () {
      final review = CoachService.buildLocalWeeklyReview(
        dateRangeLabel: 'Dec 21 – Dec 27',
        streak: 9,
        avgCompletionPct: 82,
        completedTargets: 29,
        totalTargets: 35,
        focusMinutes: 135,
        blockedAttempts: 4,
      );
      expect(review, contains('Strong consistency'));
      expect(review, contains('82%'));
      expect(review, contains('29/35'));
      expect(review, contains('9d streak'));
      expect(review, contains('2h 15m focused'));
      expect(review, contains('4 distraction attempts'));
    });

    test('timeoutForRequest allows 90s on first request and after idle', () {
      final now = DateTime(2026, 12, 28, 12, 0);
      expect(
        CoachService.timeoutForRequest(now: now, lastSuccessAt: null),
        const Duration(seconds: 90),
      );
      expect(
        CoachService.timeoutForRequest(
          now: now,
          lastSuccessAt: now.subtract(const Duration(minutes: 2)),
        ),
        const Duration(seconds: 30),
      );
      expect(
        CoachService.timeoutForRequest(
          now: now,
          lastSuccessAt: now.subtract(const Duration(minutes: 15)),
        ),
        const Duration(seconds: 90),
      );
    });

    test('CoachErrorType.auth returns friendly sign-in message', () {
      const err = CoachException(CoachErrorType.auth, '');
      expect(err.userMessage, contains('sign in'));
    });
  });
}
