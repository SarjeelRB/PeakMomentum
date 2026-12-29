import 'package:flutter/material.dart';

enum BadgeRarity {
  iron(
    label: 'IRON',
    color: Color(0xFF969AA6),
    iconStart: Color(0xFF4A4D56),
    iconEnd: Color(0xFF2D2F36),
    cardStart: Color(0xFF1A1A1D),
    cardEnd: Color(0xFF202026),
  ),
  steel(
    label: 'STEEL',
    color: Color(0xFFAAB4D4),
    iconStart: Color(0xFF6B7894),
    iconEnd: Color(0xFF434C61),
    cardStart: Color(0xFF1A1A20),
    cardEnd: Color(0xFF20232C),
  ),
  gold(
    label: 'GOLD',
    color: Color(0xFFFFB43C),
    iconStart: Color(0xFFFF906A),
    iconEnd: Color(0xFFFF6B35),
    cardStart: Color(0xFF1F1A0E),
    cardEnd: Color(0xFF282010),
  ),
  diamond(
    label: 'DIAMOND',
    color: Color(0xFF64C8FF),
    iconStart: Color(0xFF64C8FF),
    iconEnd: Color(0xFF0072FF),
    cardStart: Color(0xFF0E1A1F),
    cardEnd: Color(0xFF11222C),
  ),
  obsidian(
    label: 'OBSIDIAN',
    color: Color(0xFFC084FC),
    iconStart: Color(0xFFB464FF),
    iconEnd: Color(0xFF7C3AED),
    cardStart: Color(0xFF12091F),
    cardEnd: Color(0xFF1C0F30),
  );

  final String label;
  final Color color;
  final Color iconStart;
  final Color iconEnd;
  final Color cardStart;
  final Color cardEnd;

  const BadgeRarity({
    required this.label,
    required this.color,
    required this.iconStart,
    required this.iconEnd,
    required this.cardStart,
    required this.cardEnd,
  });
}

enum BadgeMetric {
  firstHabit,
  streakDays,
  focusWeekMinutes,
  focusTotalMinutes,
  totalHabitsDone,
  perfectDays,
  perfectStreakDays,
  blockedOpens,
}

class BadgeDefinition {
  final String id;
  final String name;
  final String desc;
  final String howToEarn;
  final BadgeRarity rarity;
  final BadgeMetric metric;
  final int target;
  final String unit;
  final IconData icon;

  const BadgeDefinition({
    required this.id,
    required this.name,
    required this.desc,
    required this.howToEarn,
    required this.rarity,
    required this.metric,
    required this.target,
    required this.unit,
    required this.icon,
  });
}

const List<BadgeDefinition> badgesConfig = [
  BadgeDefinition(
    id: 'first_step',
    name: 'First Step',
    desc: 'Complete 1 habit',
    howToEarn: 'Complete at least 1 habit to start building momentum.',
    rarity: BadgeRarity.iron,
    metric: BadgeMetric.firstHabit,
    target: 1,
    unit: 'habit',
    icon: Icons.bolt_rounded,
  ),
  BadgeDefinition(
    id: 'streak7',
    name: 'Streak Lord',
    desc: '7-day streak',
    howToEarn: 'Maintain an active habit streak for 7 consecutive days.',
    rarity: BadgeRarity.steel,
    metric: BadgeMetric.streakDays,
    target: 7,
    unit: 'days',
    icon: Icons.local_fire_department_rounded,
  ),
  BadgeDefinition(
    id: 'streak21',
    name: 'Habit King',
    desc: '21-day streak',
    howToEarn: 'Keep your habit streak alive for 21 straight days.',
    rarity: BadgeRarity.gold,
    metric: BadgeMetric.streakDays,
    target: 21,
    unit: 'days',
    icon: Icons.workspace_premium_rounded,
  ),
  BadgeDefinition(
    id: 'streak30',
    name: 'Diamond Mind',
    desc: '30-day streak',
    howToEarn: 'Reach a 30-day habit streak to forge unbreakable focus.',
    rarity: BadgeRarity.diamond,
    metric: BadgeMetric.streakDays,
    target: 30,
    unit: 'days',
    icon: Icons.diamond_rounded,
  ),
  BadgeDefinition(
    id: 'streak45',
    name: 'Elite Mode',
    desc: '45-day streak',
    howToEarn: 'Sustain a 45-day habit streak without breaking the chain.',
    rarity: BadgeRarity.obsidian,
    metric: BadgeMetric.streakDays,
    target: 45,
    unit: 'days',
    icon: Icons.auto_awesome_rounded,
  ),
  BadgeDefinition(
    id: 'focus10h',
    name: 'Focus Beast',
    desc: '10h focus this week',
    howToEarn: 'Log 10 hours (600 minutes) of Focus Sessions this week.',
    rarity: BadgeRarity.gold,
    metric: BadgeMetric.focusWeekMinutes,
    target: 600,
    unit: 'mins',
    icon: Icons.psychology_rounded,
  ),
  BadgeDefinition(
    id: 'focus50h',
    name: 'Deep Worker',
    desc: '50h total focus',
    howToEarn: 'Accumulate 50 hours (3,000 minutes) of total focus time.',
    rarity: BadgeRarity.diamond,
    metric: BadgeMetric.focusTotalMinutes,
    target: 3000,
    unit: 'mins',
    icon: Icons.hourglass_full_rounded,
  ),
  BadgeDefinition(
    id: 'habits100',
    name: 'Century',
    desc: '100 habits done',
    howToEarn: 'Complete 100 total habits across your PeakMomentum journey.',
    rarity: BadgeRarity.gold,
    metric: BadgeMetric.totalHabitsDone,
    target: 100,
    unit: 'habits',
    icon: Icons.military_tech_rounded,
  ),
  BadgeDefinition(
    id: 'perfect7',
    name: 'Perfect Week',
    desc: '7 perfect days',
    howToEarn: 'Finish all of your scheduled habits on 7 different days.',
    rarity: BadgeRarity.diamond,
    metric: BadgeMetric.perfectDays,
    target: 7,
    unit: 'days',
    icon: Icons.verified_rounded,
  ),
  BadgeDefinition(
    id: 'shield30',
    name: 'Shielded',
    desc: '30 blocked opens',
    howToEarn: 'Let Focus Shield block 30 distracting app opens.',
    rarity: BadgeRarity.steel,
    metric: BadgeMetric.blockedOpens,
    target: 30,
    unit: 'blocks',
    icon: Icons.shield_rounded,
  ),
  BadgeDefinition(
    id: 'flawless_year',
    name: 'Flawless Year',
    desc: '365 zero-miss days',
    howToEarn:
        'Complete EVERY habit you added every single day for 365 consecutive days. Miss even one habit and the count resets to 0.',
    rarity: BadgeRarity.obsidian,
    metric: BadgeMetric.perfectStreakDays,
    target: 365,
    unit: 'days',
    icon: Icons.workspace_premium_outlined,
  ),
];

int badgeMetricValue(
  BadgeMetric metric, {
  required int todayDone,
  required int streak,
  required int focusWeekMins,
  required int focusTotalMins,
  required int totalHabitsDone,
  required int perfectDays,
  int perfectStreak = 0,
  required int blockedAttempts,
}) {
  switch (metric) {
    case BadgeMetric.firstHabit:
      return (todayDone >= 1 || totalHabitsDone >= 1) ? 1 : 0;
    case BadgeMetric.streakDays:
      return streak;
    case BadgeMetric.focusWeekMinutes:
      return focusWeekMins;
    case BadgeMetric.focusTotalMinutes:
      return focusTotalMins;
    case BadgeMetric.totalHabitsDone:
      return totalHabitsDone;
    case BadgeMetric.perfectDays:
      return perfectDays;
    case BadgeMetric.perfectStreakDays:
      return perfectStreak;
    case BadgeMetric.blockedOpens:
      return blockedAttempts;
  }
}

int countForgedBadges({
  required int todayDone,
  required int streak,
  required int focusWeekMins,
  required int focusTotalMins,
  required int totalHabitsDone,
  required int perfectDays,
  int perfectStreak = 0,
  required int blockedAttempts,
}) {
  int count = 0;
  for (final def in badgesConfig) {
    final val = badgeMetricValue(
      def.metric,
      todayDone: todayDone,
      streak: streak,
      focusWeekMins: focusWeekMins,
      focusTotalMins: focusTotalMins,
      totalHabitsDone: totalHabitsDone,
      perfectDays: perfectDays,
      perfectStreak: perfectStreak,
      blockedAttempts: blockedAttempts,
    );
    if (val >= def.target) count++;
  }
  return count;
}
