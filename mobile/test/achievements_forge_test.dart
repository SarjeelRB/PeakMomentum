import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:peakmomentum/config/badges_config.dart';
import 'package:peakmomentum/services/rivals_service.dart';

void main() {
  group('Forge Badge rarity colors and helpers', () {
    test('each rarity uses distinct non-grayscale gradient colors', () {
      expect(BadgeRarity.gold.iconStart, const Color(0xFFFF906A));
      expect(BadgeRarity.gold.iconEnd, const Color(0xFFFF6B35));
      expect(BadgeRarity.diamond.iconStart, const Color(0xFF64C8FF));
      expect(BadgeRarity.diamond.iconEnd, const Color(0xFF0072FF));
      expect(BadgeRarity.obsidian.iconStart, const Color(0xFFB464FF));
      expect(BadgeRarity.obsidian.iconEnd, const Color(0xFF7C3AED));
    });

    test('countForgedBadges matches real unlock thresholds', () {
      expect(
        countForgedBadges(
          todayDone: 0,
          streak: 0,
          focusWeekMins: 0,
          focusTotalMins: 0,
          totalHabitsDone: 0,
          perfectDays: 0,
          blockedAttempts: 0,
        ),
        0,
      );

      // First step (1) + streak7 (1) + shield30 (1) = 3
      expect(
        countForgedBadges(
          todayDone: 1,
          streak: 7,
          focusWeekMins: 0,
          focusTotalMins: 0,
          totalHabitsDone: 10,
          perfectDays: 1,
          blockedAttempts: 30,
        ),
        3,
      );

      // All 10 badges unlocked
      expect(
        countForgedBadges(
          todayDone: 5,
          streak: 45,
          focusWeekMins: 600,
          focusTotalMins: 3000,
          totalHabitsDone: 100,
          perfectDays: 7,
          blockedAttempts: 30,
        ),
        badgesConfig.length,
      );
    });
  });

  group('PublicProfile optional leaderboard stats', () {
    test('parses legacy 8-field docs cleanly with null optional stats', () {
      final profile = PublicProfile.fromMap('u1', {
        'username': 'rahul',
        'level': 3,
        'streak': 21,
        'weeklyPoints': 450,
        'weekId': '2026-12-28',
        'tier': 'Gold',
        'showOnLeaderboards': true,
      });

      expect(profile.username, 'rahul');
      expect(profile.level, 3);
      expect(profile.streak, 21);
      expect(profile.totalHabitsDone, isNull);
      expect(profile.forgedBadgesCount, isNull);
      expect(profile.bestStreak, isNull);
    });

    test('parses totalHabitsDone, forgedBadgesCount, and bestStreak', () {
      final profile = PublicProfile.fromMap('u2', {
        'username': 'sarjeel',
        'level': 4,
        'streak': 30,
        'weeklyPoints': 820,
        'weekId': '2026-12-28',
        'tier': 'Platinum',
        'showOnLeaderboards': true,
        'totalHabitsDone': 142,
        'forgedBadgesCount': 6,
        'bestStreak': 38,
      });

      expect(profile.totalHabitsDone, 142);
      expect(profile.forgedBadgesCount, 6);
      expect(profile.bestStreak, 38);
    });
  });
}
