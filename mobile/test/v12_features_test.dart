import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:peakmomentum/screens/achievements_screen.dart';
import 'package:peakmomentum/services/rivals_service.dart';
import 'package:peakmomentum/services/theme_service.dart';
import 'package:peakmomentum/widgets/usage_widgets.dart';

void main() {
  group('MomentumShieldInsight', () {
    test('prompts for Usage Access when missing and avoids neural-network claims', () {
      final insight = buildMomentumShieldInsight(
        isSupported: true,
        hasUsageAccess: false,
        summary: null,
        blockedAttempts: 0,
      );
      expect(insight.hasAlert, isFalse);
      expect(insight.message, contains('Usage Access'));
      expect(insight.message.toLowerCase(), isNot(contains('neural')));
    });

    test('detects late-night usage and frequent re-opens from real summary', () {
      final summary = LocalUsageSummary.fromMap(
        {
          'totalScreenMinutes': 140,
          'pickups': 22,
          'lateNightMinutes': 30,
          'apps': [
            {'package': 'com.ig', 'label': 'Instagram', 'minutes': 75, 'opens': 12},
            {'package': 'com.yt', 'label': 'YouTube', 'minutes': 35, 'opens': 3},
          ],
        },
        dateKey: '2026-12-26',
      );

      final insight = buildMomentumShieldInsight(
        isSupported: true,
        hasUsageAccess: true,
        summary: summary,
        blockedAttempts: 2,
      );
      expect(insight.hasAlert, isTrue);
      expect(insight.message, contains('30m'));
      expect(insight.message, contains('Instagram was opened 12 times'));
      expect(insight.tags, contains('Late-night: 30m'));
      expect(insight.tags, contains('Instagram: 12 opens'));
      expect(insight.tags, contains('2 blocked'));
      expect(insight.message.toLowerCase(), isNot(contains('neural')));
    });

    test('reports steady pattern when no spikes exist', () {
      final summary = LocalUsageSummary.fromMap(
        {
          'totalScreenMinutes': 40,
          'pickups': 8,
          'lateNightMinutes': 0,
          'apps': [
            {'package': 'com.notes', 'label': 'Notes', 'minutes': 25, 'opens': 3},
          ],
        },
        dateKey: '2026-12-26',
      );

      final insight = buildMomentumShieldInsight(
        isSupported: true,
        hasUsageAccess: true,
        summary: summary,
        blockedAttempts: 0,
      );
      expect(insight.hasAlert, isFalse);
      expect(insight.message, contains('Steady pattern today'));
    });

    testWidgets('MomentumShieldAiCard renders message and tag chips', (tester) async {
      final insight = buildMomentumShieldInsight(
        isSupported: true,
        hasUsageAccess: true,
        summary: LocalUsageSummary.fromMap(
          {
            'totalScreenMinutes': 60,
            'pickups': 10,
            'lateNightMinutes': 20,
            'apps': [
              {'package': 'com.ig', 'label': 'Instagram', 'minutes': 30, 'opens': 9},
            ],
          },
          dateKey: '2026-12-26',
        ),
        blockedAttempts: 1,
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: MomentumShieldAiCard(
              theme: AppTheme.orange,
              insight: insight,
            ),
          ),
        ),
      );

      expect(find.text('Momentum Shield AI'), findsOneWidget);
      expect(find.text('Late-night: 20m'), findsOneWidget);
      expect(find.text('Instagram: 9 opens'), findsOneWidget);
    });
  });

  group('Forge levels and motivation', () {
    test('forgeLevelForStreak matches RivalsService.levelForStreak with zero-miss lock', () {
      expect(forgeLevelForStreak(0).current.name, 'Fast Start');
      expect(forgeLevelForStreak(6).current.level, 1);
      expect(forgeLevelForStreak(7).current.name, 'Momentum');
      expect(forgeLevelForStreak(21).current.name, 'Locked In');
      expect(forgeLevelForStreak(45).current.name, 'Elite');
      expect(forgeLevelForStreak(90).current.name, 'Master');
      expect(forgeLevelForStreak(180).current.name, 'Grandmaster');

      // High regular streak WITHOUT 365 zero-miss days stays locked at L6!
      expect(forgeLevelForStreak(400, perfectStreak: 100).current.level, 6);
      expect(RivalsService.levelForStreak(400, perfectStreak: 100), 6);
      expect(forgeLevelForStreak(400, perfectStreak: 364).current.level, 6);

      // Zero-miss days unlock L7-L10!
      expect(forgeLevelForStreak(365, perfectStreak: 365).current.name, 'Legend');
      expect(
        forgeLevelForStreak(365, perfectStreak: 365).current.level,
        RivalsService.globalLegendsMinLevel,
      );
      expect(forgeLevelForStreak(730, perfectStreak: 730).current.name, 'Titan');
      expect(forgeLevelForStreak(1095, perfectStreak: 1095).current.name, 'Mythic');
      expect(forgeLevelForStreak(1825, perfectStreak: 1825).current.name, 'Immortal');
      expect(forgeLevelForStreak(1825, perfectStreak: 1825).next, isNull);

      for (final s in [0, 6, 7, 21, 44, 45, 90, 179, 180, 364, 365, 730, 1095, 1825, 2500]) {
        expect(
          RivalsService.levelForStreak(s, perfectStreak: s),
          forgeLevelForStreak(s, perfectStreak: s).current.level,
        );
      }
    });

    test('nextLevelMotivation computes exact streak and zero-miss days remaining', () {
      expect(
        nextLevelMotivation(0),
        '7 more streak days to reach Momentum. Keep pushing.',
      );
      expect(
        nextLevelMotivation(6),
        '1 more streak day to reach Momentum. Keep pushing.',
      );
      expect(
        nextLevelMotivation(10),
        '11 more streak days to reach Locked In. Keep pushing.',
      );
      expect(
        nextLevelMotivation(364, perfectStreak: 364),
        '1 more zero-miss day (all habits done, 0 missed) to reach Legend.',
      );
      expect(
        nextLevelMotivation(400, perfectStreak: 100),
        '265 more zero-miss days (all habits done, 0 missed) to reach Legend.',
      );
      expect(
        nextLevelMotivation(1825, perfectStreak: 1825),
        'Immortal status achieved. You are at the very top.',
      );
    });
  });
}
