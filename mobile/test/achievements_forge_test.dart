import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:peakmomentum/config/badges_config.dart';
import 'package:peakmomentum/config/countries.dart';
import 'package:peakmomentum/services/habit_storage_service.dart';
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

    test('countForgedBadges matches real unlock thresholds including Flawless Year', () {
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

      // Without 365 zero-miss days, Flawless Year stays locked
      expect(
        countForgedBadges(
          todayDone: 5,
          streak: 365,
          focusWeekMins: 600,
          focusTotalMins: 3000,
          totalHabitsDone: 100,
          perfectDays: 7,
          perfectStreak: 120,
          blockedAttempts: 30,
        ),
        badgesConfig.length - 1,
      );

      // All badges unlocked with 365 zero-miss days
      expect(
        countForgedBadges(
          todayDone: 5,
          streak: 365,
          focusWeekMins: 600,
          focusTotalMins: 3000,
          totalHabitsDone: 100,
          perfectDays: 7,
          perfectStreak: 365,
          blockedAttempts: 30,
        ),
        badgesConfig.length,
      );
    });

    test('calculatePerfectStreak breaks as soon as 1 habit is missed', () {
      final now = DateTime(2026, 12, 29);
      final history = {
        '2026-12-28': {'done': 5, 'total': 5, 'pct': 100},
        '2026-12-27': {'done': 5, 'total': 5, 'pct': 100},
        '2026-12-26': {'done': 4, 'total': 5, 'pct': 80}, // missed 1 habit!
        '2026-12-25': {'done': 5, 'total': 5, 'pct': 100},
      };
      expect(
        HabitStorageService.calculatePerfectStreak(
          todayHasHabits: true,
          todayAllDone: true,
          history: history,
          now: now,
        ),
        3,
      );
      expect(
        HabitStorageService.calculatePerfectStreak(
          todayHasHabits: true,
          todayAllDone: false,
          history: history,
          now: now,
        ),
        2,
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
      expect(profile.countryCode, isNull);
    });

    test('parses totalHabitsDone, forgedBadgesCount, bestStreak, and countryCode', () {
      final profile = PublicProfile.fromMap('u2', {
        'username': 'sarjeel',
        'level': 7,
        'streak': 365,
        'weeklyPoints': 820,
        'weekId': '2026-12-28',
        'tier': 'Platinum',
        'showOnLeaderboards': true,
        'totalHabitsDone': 142,
        'forgedBadgesCount': 6,
        'bestStreak': 380,
        'countryCode': 'in',
      });

      expect(profile.totalHabitsDone, 142);
      expect(profile.forgedBadgesCount, 6);
      expect(profile.bestStreak, 380);
      expect(profile.countryCode, 'IN');
    });
  });

  group('Countries and Global Legends ranking', () {
    test('country helpers normalize codes and render flag emojis', () {
      expect(normalizeCountryCode(' in '), 'IN');
      expect(normalizeCountryCode('USA'), isNull);
      expect(normalizeCountryCode('12'), isNull);
      expect(countryFlag('IN'), '🇮🇳');
      expect(countryFlag('US'), '🇺🇸');
      expect(countryFlag(null), '🌍');
      expect(findCountry('IN')?.name, 'India');
    });

    test('sortGlobalLegends ranks high-to-low by streak, level, badges, points', () {
      final ranked = RivalsService.sortGlobalLegends([
        const PublicProfile(
          uid: '1',
          username: 'alpha',
          level: 7,
          streak: 400,
          weeklyPoints: 200,
          weekId: '2026-12-28',
          tier: 'Silver',
          forgedBadgesCount: 5,
        ),
        const PublicProfile(
          uid: '2',
          username: 'beta',
          level: 8,
          streak: 740,
          weeklyPoints: 100,
          weekId: '2026-12-28',
          tier: 'Bronze',
          forgedBadgesCount: 4,
        ),
        const PublicProfile(
          uid: '3',
          username: 'gamma',
          level: 7,
          streak: 380,
          weeklyPoints: 300,
          weekId: '2026-12-28',
          tier: 'Silver',
          forgedBadgesCount: 9,
        ),
      ]);

      expect(ranked.map((p) => p.username).toList(), ['beta', 'alpha', 'gamma']);
    });

    test('initialsForName and computeRivalMatchupByStreak handle all cases', () {
      expect(RivalsService.initialsForName('sarjeel_rb'), 'SR');
      expect(RivalsService.initialsForName('@alex'), 'AL');
      expect(RivalsService.initialsForName('z'), 'Z');
      expect(RivalsService.initialsForName(''), '?');

      const me = ArenaEntry(
        uid: 'me',
        username: 'me',
        level: 3,
        streak: 10,
        weeklyPoints: 20,
        tier: 'Bronze',
        isMe: true,
      );
      const aheadClose = ArenaEntry(
        uid: 'a',
        username: 'close_rival',
        level: 4,
        streak: 14,
        weeklyPoints: 15,
        tier: 'Bronze',
        isMe: false,
      );
      const aheadFar = ArenaEntry(
        uid: 'b',
        username: 'far_rival',
        level: 5,
        streak: 25,
        weeklyPoints: 50,
        tier: 'Silver',
        isMe: false,
      );
      const behind = ArenaEntry(
        uid: 'c',
        username: 'behind_rival',
        level: 2,
        streak: 6,
        weeklyPoints: 10,
        tier: 'Bronze',
        isMe: false,
      );

      // No rivals -> null
      expect(RivalsService.computeRivalMatchupByStreak(me, [me]), isNull);

      // Picks closest rival strictly ABOVE me in streak
      final behindMatch = RivalsService.computeRivalMatchupByStreak(
        me,
        [aheadFar, aheadClose, me, behind],
      );
      expect(behindMatch?.rival.username, 'close_rival');
      expect(behindMatch?.delta, -4);

      // Already #1 -> picks closest rival below me with positive lead
      final leadingMatch = RivalsService.computeRivalMatchupByStreak(
        me,
        [me, behind],
      );
      expect(leadingMatch?.rival.username, 'behind_rival');
      expect(leadingMatch?.delta, 4);
    });
  });
}
