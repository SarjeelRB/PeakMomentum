import 'package:flutter/material.dart';
import '../services/habit_storage_service.dart';
import '../services/shield_service.dart';
import '../services/theme_service.dart';
import '../widgets/app_states.dart';
import '../widgets/brand_header.dart';
import 'settings_screen.dart';

class BadgeItem {
  final String title;
  final String desc;
  final String howToEarn;
  final IconData icon;
  final Color color;
  final int current;
  final int target;
  final String unit;
  final bool isUnlocked;

  BadgeItem({
    required this.title,
    required this.desc,
    required this.howToEarn,
    required this.icon,
    required this.color,
    required this.current,
    required this.target,
    required this.unit,
    required this.isUnlocked,
  });

  double get progress =>
      target <= 0 ? 0.0 : (current / target).clamp(0.0, 1.0);

  String get progressLabel {
    final clamped = current.clamp(0, target);
    return '$clamped/$target $unit';
  }
}

class AchievementsScreen extends StatefulWidget {
  const AchievementsScreen({super.key});

  @override
  State<AchievementsScreen> createState() => _AchievementsScreenState();
}

class _AchievementsScreenState extends State<AchievementsScreen> {
  bool _isLoading = true;
  int _streak = 0;
  int _weeklyPoints = 0;
  int _momentumScore = 0;
  int _focusWeekMins = 0;
  int _blockedAttempts = 0;
  int _todayDone = 0;

  @override
  void initState() {
    super.initState();
    _loadStats();
  }

  Future<void> _loadStats() async {
    final habits = await HabitStorageService.loadHabits();
    final streak = await HabitStorageService.loadStreak();
    final history = await HabitStorageService.loadHistory();
    final focusWeekMins = await FocusStorage.loadWeekMinutes();
    final blockedAttempts = ShieldService.instance.blockedAttempts;

    final now = DateTime.now();
    final todayStr = now.toIso8601String().substring(0, 10);
    final todayDone = habits.where((h) => h.done).length;
    final todayTotal = habits.length;

    int weeklyPoints = 0;
    int sumPct = 0;
    int countedDays = 0;

    for (int i = 6; i >= 0; i--) {
      final key =
          now.subtract(Duration(days: i)).toIso8601String().substring(0, 10);
      if (key == todayStr) {
        weeklyPoints += todayDone;
        if (todayTotal > 0) {
          sumPct += ((todayDone / todayTotal) * 100).round();
          countedDays++;
        }
      } else if (history.containsKey(key)) {
        final day = history[key]!;
        weeklyPoints += (day['done'] as num?)?.toInt() ?? 0;
        sumPct += (day['pct'] as num?)?.toInt() ?? 0;
        countedDays++;
      }
    }

    final dailyScore =
        todayTotal > 0 ? ((todayDone / todayTotal) * 40).round() : 0;
    final streakScore = ((streak / 21.0) * 30).clamp(0, 30).round();
    final avgPct = countedDays > 0 ? (sumPct / countedDays) : 0.0;
    final consistencyScore = ((avgPct / 100.0) * 20).clamp(0, 20).round();
    final focusScore = ((focusWeekMins / 300.0) * 10).clamp(0, 10).round();
    final score =
        (dailyScore + streakScore + consistencyScore + focusScore).clamp(0, 100);

    if (!mounted) return;
    setState(() {
      _streak = streak;
      _weeklyPoints = weeklyPoints;
      _momentumScore = score;
      _focusWeekMins = focusWeekMins;
      _blockedAttempts = blockedAttempts;
      _todayDone = todayDone;
      _isLoading = false;
    });
  }

  ({int level, int nextThreshold, int prevThreshold}) _levelInfo(int streak) {
    if (streak < 7) return (level: 1, nextThreshold: 7, prevThreshold: 0);
    if (streak < 14) return (level: 2, nextThreshold: 14, prevThreshold: 7);
    if (streak < 30) return (level: 3, nextThreshold: 30, prevThreshold: 14);
    if (streak < 60) return (level: 4, nextThreshold: 60, prevThreshold: 30);
    return (level: 5, nextThreshold: 90, prevThreshold: 60);
  }

  String _tierLabel(int score) {
    if (score >= 90) return 'Peak Legend';
    if (score >= 75) return 'Momentum Master';
    if (score >= 50) return 'Disciplined Builder';
    if (score >= 25) return 'Habit Builder';
    return 'Starter';
  }

  String _nextTierLabel(int score) {
    if (score >= 90) return 'Top tier reached';
    if (score >= 75) return 'Next tier at 90';
    if (score >= 50) return 'Next tier at 75';
    if (score >= 25) return 'Next tier at 50';
    return 'Next tier at 25';
  }

  void _showBadgeSheet(
      BuildContext context, BadgeItem badge, AppTheme theme) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) => Container(
        decoration: BoxDecoration(
          color: theme.surface,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          border: Border(top: BorderSide(color: theme.hairline)),
        ),
        padding: const EdgeInsets.fromLTRB(24, 14, 24, 28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 36,
              height: 4,
              decoration: BoxDecoration(
                color: theme.textSecondary.withOpacity(0.3),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 20),
            _buildBadgeCircle(badge, theme, size: 68, iconSize: 32),
            const SizedBox(height: 16),
            Text(
              badge.title,
              style: theme.title.copyWith(
                color: badge.isUnlocked ? badge.color : theme.text,
              ),
            ),
            const SizedBox(height: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
              decoration: BoxDecoration(
                color: badge.isUnlocked
                    ? badge.color.withOpacity(0.16)
                    : theme.surfaceHigh,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                badge.isUnlocked ? 'Unlocked' : 'Locked',
                style: theme.caption.copyWith(
                  color: badge.isUnlocked ? badge.color : theme.textSecondary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            const SizedBox(height: 18),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: theme.highCardDecoration,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('HOW TO EARN', style: theme.overline),
                  const SizedBox(height: 4),
                  Text(badge.howToEarn, style: theme.body),
                  const SizedBox(height: 14),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('Current progress', style: theme.caption),
                      Text(
                        badge.progressLabel,
                        style: theme.bodyStrong.copyWith(
                          color: badge.color,
                          fontSize: 13.5,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: LinearProgressIndicator(
                      value: badge.progress,
                      minHeight: 7,
                      backgroundColor: theme.surface,
                      valueColor: AlwaysStoppedAnimation<Color>(badge.color),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Done'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBadgeCircle(
    BadgeItem badge,
    AppTheme theme, {
    double size = 44,
    double iconSize = 22,
  }) {
    if (badge.isUnlocked) {
      return Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: LinearGradient(
            colors: [
              badge.color,
              Color.lerp(badge.color, Colors.white, 0.22) ?? badge.color,
            ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          boxShadow: [
            BoxShadow(
              color: badge.color.withOpacity(0.42),
              blurRadius: 14,
              spreadRadius: 1,
            ),
          ],
        ),
        alignment: Alignment.center,
        child: Icon(badge.icon, size: iconSize, color: Colors.white),
      );
    }

    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          SizedBox(
            width: size,
            height: size,
            child: CircularProgressIndicator(
              value: badge.progress,
              strokeWidth: 2.5,
              backgroundColor: theme.surfaceHigh,
              valueColor: AlwaysStoppedAnimation<Color>(
                badge.color.withOpacity(0.65),
              ),
            ),
          ),
          Container(
            width: size - 6,
            height: size - 6,
            decoration: BoxDecoration(
              color: theme.surfaceHigh,
              shape: BoxShape.circle,
            ),
            alignment: Alignment.center,
            child: Icon(
              badge.icon,
              size: iconSize - 2,
              color: theme.textSecondary.withOpacity(0.6),
            ),
          ),
          Positioned(
            right: 0,
            bottom: 0,
            child: Container(
              width: 16,
              height: 16,
              decoration: BoxDecoration(
                color: theme.surface,
                shape: BoxShape.circle,
                border: Border.all(color: theme.hairline, width: 1),
              ),
              alignment: Alignment.center,
              child: Icon(
                Icons.lock_rounded,
                size: 9.5,
                color: theme.textSecondary,
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final firstStepCount =
        (_todayDone >= 1 || _weeklyPoints >= 1) ? 1 : 0;
    final List<BadgeItem> badges = [
      BadgeItem(
        title: 'First Step',
        desc: 'Complete 1 habit',
        howToEarn: 'Complete at least 1 habit in a day to ignite your momentum.',
        icon: Icons.bolt_rounded,
        color: AppStatsColors.coral,
        current: firstStepCount,
        target: 1,
        unit: 'habit',
        isUnlocked: firstStepCount >= 1,
      ),
      BadgeItem(
        title: 'Streak Lord',
        desc: '7 day streak',
        howToEarn: 'Maintain an active habit streak for 7 consecutive days.',
        icon: Icons.local_fire_department_rounded,
        color: const Color(0xFFFF8A3D),
        current: _streak,
        target: 7,
        unit: 'days',
        isUnlocked: _streak >= 7,
      ),
      BadgeItem(
        title: 'Habit King',
        desc: '21 day streak',
        howToEarn: 'Keep your habit streak going for 21 days straight.',
        icon: Icons.workspace_premium_rounded,
        color: AppStatsColors.yellow,
        current: _streak,
        target: 21,
        unit: 'days',
        isUnlocked: _streak >= 21,
      ),
      BadgeItem(
        title: 'Diamond Mind',
        desc: '30 day streak',
        howToEarn: 'Reach a 30-day habit streak to forge unbreakable focus.',
        icon: Icons.diamond_rounded,
        color: AppStatsColors.sky,
        current: _streak,
        target: 30,
        unit: 'days',
        isUnlocked: _streak >= 30,
      ),
      BadgeItem(
        title: 'Focus Beast',
        desc: '10h focus/week',
        howToEarn: 'Log 600 minutes (10 hours) of Focus Sessions in a week.',
        icon: Icons.psychology_rounded,
        color: AppStatsColors.lilac,
        current: _focusWeekMins,
        target: 600,
        unit: 'mins',
        isUnlocked: _focusWeekMins >= 600,
      ),
      BadgeItem(
        title: 'Shielded',
        desc: '30 blocks',
        howToEarn: 'Let Focus Shield block 30 distracting app attempts.',
        icon: Icons.shield_rounded,
        color: AppStatsColors.mint,
        current: _blockedAttempts,
        target: 30,
        unit: 'blocks',
        isUnlocked: _blockedAttempts >= 30,
      ),
    ];

    final unlockedCount = badges.where((b) => b.isUnlocked).length;
    final levelInfo = _levelInfo(_streak);
    final levelSpan =
        (levelInfo.nextThreshold - levelInfo.prevThreshold).clamp(1, 90);
    final levelProgress =
        ((_streak - levelInfo.prevThreshold) / levelSpan).clamp(0.0, 1.0);
    final daysToNext =
        (levelInfo.nextThreshold - _streak).clamp(0, levelInfo.nextThreshold);

    return AnimatedBuilder(
      animation: ThemeService.instance,
      builder: (context, _) {
        final theme = ThemeService.instance.current;

        return Scaffold(
          backgroundColor: theme.background,
          appBar: AppBar(
            title: const BrandHeaderTitle(),
            actions: [
              BrandPmAvatarButton(
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const SettingsScreen()),
                  );
                },
              ),
            ],
          ),
          body: _isLoading
              ? const AppLoadingState(label: 'Loading awards...')
              : RefreshIndicator(
                  onRefresh: _loadStats,
                  color: theme.accent,
                  backgroundColor: theme.surface,
                  child: ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.pagePadding,
                      vertical: 8,
                    ),
                    children: [
                      Text('Momentum identity', style: theme.overline),
                      const SizedBox(height: 6),
                      GradientHeading(
                        prefix: 'Your ',
                        highlighted: 'Awards',
                        style: theme.display,
                        baseColor: theme.text,
                      ),
                      const SizedBox(height: 16),

                      // Momentum Score Hero Card
                      Container(
                        padding: const EdgeInsets.all(AppSpacing.cardPadding),
                        decoration: theme.cardDecoration,
                        child: Column(
                          children: [
                            Text('Momentum score', style: theme.caption),
                            const SizedBox(height: 8),
                            Text(
                              '$_momentumScore',
                              style: theme.display.copyWith(
                                fontSize: 44,
                                color: AppStatsColors.level,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              _tierLabel(_momentumScore),
                              style: theme.bodyStrong,
                            ),
                            const SizedBox(height: 16),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(4),
                              child: TweenAnimationBuilder<double>(
                                tween: Tween<double>(
                                    begin: 0, end: _momentumScore / 100.0),
                                duration: AppSpacing.animDuration,
                                curve: Curves.easeOutCubic,
                                builder: (context, val, _) {
                                  return LinearProgressIndicator(
                                    value: val,
                                    minHeight: 7,
                                    backgroundColor: theme.surfaceHigh,
                                    valueColor: AlwaysStoppedAnimation<Color>(
                                        theme.accent),
                                  );
                                },
                              ),
                            ),
                            const SizedBox(height: 10),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  '+$_weeklyPoints pts this week',
                                  style: theme.caption
                                      .copyWith(color: theme.text),
                                ),
                                Text(
                                  _nextTierLabel(_momentumScore),
                                  style: theme.caption,
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: AppSpacing.cardGap),

                      // 3 Stats row
                      Row(
                        children: [
                          _buildMiniCard(
                            '${_streak}d',
                            'Streak',
                            theme,
                            valueColor: AppStatsColors.streak,
                          ),
                          const SizedBox(width: AppSpacing.cardGap),
                          _buildMiniCard(
                            '$unlockedCount/${badges.length}',
                            'Badges',
                            theme,
                            valueColor: AppStatsColors.badges,
                          ),
                          const SizedBox(width: AppSpacing.cardGap),
                          _buildMiniCard(
                            'L${levelInfo.level}',
                            'Level',
                            theme,
                            valueColor: AppStatsColors.level,
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.cardGap),

                      // Level Forge
                      Container(
                        padding: const EdgeInsets.all(AppSpacing.cardPadding),
                        decoration: theme.cardDecoration,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text('Current level', style: theme.caption),
                                    const SizedBox(height: 2),
                                    Text('Level ${levelInfo.level}',
                                        style: theme.title),
                                  ],
                                ),
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: [
                                    Text('Next', style: theme.caption),
                                    const SizedBox(height: 2),
                                    Text(
                                      levelInfo.level < 5
                                          ? 'Level ${levelInfo.level + 1}'
                                          : 'Max level',
                                      style: theme.title,
                                    ),
                                  ],
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(4),
                              child: TweenAnimationBuilder<double>(
                                tween:
                                    Tween<double>(begin: 0, end: levelProgress),
                                duration: AppSpacing.animDuration,
                                curve: Curves.easeOutCubic,
                                builder: (context, val, _) {
                                  return LinearProgressIndicator(
                                    value: val,
                                    minHeight: 7,
                                    backgroundColor: theme.surfaceHigh,
                                    valueColor: AlwaysStoppedAnimation<Color>(
                                        theme.accent),
                                  );
                                },
                              ),
                            ),
                            const SizedBox(height: 8),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  '$_streak / ${levelInfo.nextThreshold} streak days',
                                  style: theme.caption,
                                ),
                                Text(
                                  '$daysToNext days left',
                                  style: theme.caption,
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 20),

                      // Badges Grid
                      GradientHeading(
                        prefix: 'Badge ',
                        highlighted: 'vault',
                        style: theme.title,
                        baseColor: theme.text,
                      ),
                      const SizedBox(height: AppSpacing.cardGap),
                      GridView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        gridDelegate:
                            const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 3,
                          crossAxisSpacing: AppSpacing.cardGap,
                          mainAxisSpacing: AppSpacing.cardGap,
                          mainAxisExtent: 146,
                        ),
                        itemCount: badges.length,
                        itemBuilder: (context, i) {
                          final b = badges[i];
                          return Material(
                            color: theme.surface,
                            borderRadius:
                                BorderRadius.circular(AppSpacing.cardRadius),
                            child: InkWell(
                              borderRadius:
                                  BorderRadius.circular(AppSpacing.cardRadius),
                              onTap: () => _showBadgeSheet(context, b, theme),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 10,
                                ),
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    _buildBadgeCircle(b, theme,
                                        size: 44, iconSize: 22),
                                    const SizedBox(height: 8),
                                    Text(
                                      b.title,
                                      style: theme.bodyStrong.copyWith(
                                        fontSize: 12,
                                        height: 1.2,
                                        color: b.isUnlocked
                                            ? b.color
                                            : theme.text.withOpacity(0.75),
                                      ),
                                      textAlign: TextAlign.center,
                                      maxLines: 2,
                                    ),
                                    const SizedBox(height: 3),
                                    Text(
                                      b.isUnlocked ? b.desc : b.progressLabel,
                                      style: theme.caption.copyWith(
                                        fontSize: 10.5,
                                        color: b.isUnlocked
                                            ? theme.textSecondary
                                            : theme.textSecondary
                                                .withOpacity(0.85),
                                      ),
                                      textAlign: TextAlign.center,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                      const SizedBox(height: AppSpacing.cardGap),

                      // Guidance Card
                      Container(
                        padding: const EdgeInsets.all(AppSpacing.cardPadding),
                        decoration: theme.cardDecoration,
                        child: Row(
                          children: [
                            Icon(Icons.auto_awesome_outlined,
                                color: theme.textSecondary, size: 22),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                _weeklyPoints == 0
                                    ? 'Complete your first habit today to start building your Momentum Score.'
                                    : 'You logged $_weeklyPoints habit wins in the last 7 days.',
                                style: theme.body.copyWith(
                                  color: theme.textSecondary,
                                  fontSize: 13.5,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 32),
                    ],
                  ),
                ),
        );
      },
    );
  }

  Widget _buildMiniCard(String val, String label, AppTheme theme,
      {required Color valueColor}) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.cardPadding),
        decoration: theme.cardDecoration,
        child: Column(
          children: [
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                val,
                style: theme.title.copyWith(color: valueColor),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.caption,
            ),
          ],
        ),
      ),
    );
  }
}
