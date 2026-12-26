import 'package:flutter/material.dart';

enum BadgeRarity {
  iron('IRON', Color(0xFF8A8A93)),
  steel('STEEL', Color(0xFF9DB4D6)),
  gold('GOLD', Color(0xFFFFC857)),
  diamond('DIAMOND', Color(0xFF6CC5FF)),
  obsidian('OBSIDIAN', Color(0xFFE4A0F7));

  final String label;
  final Color color;
  const BadgeRarity(this.label, this.color);
}

enum BadgeMetric {
  firstHabit,
  streakDays,
  focusWeekMinutes,
  focusTotalMinutes,
  totalHabitsDone,
  perfectDays,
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
];
