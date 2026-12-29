import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../l10n/app_localizations.dart';
import '../config/badges_config.dart';
import '../services/app_settings_service.dart';
import '../services/habit_storage_service.dart';
import '../services/rivals_service.dart';
import '../services/shield_service.dart';
import '../services/theme_service.dart';
import '../widgets/app_states.dart';
import '../widgets/brand_header.dart';
import '../widgets/nav_visibility.dart';
import '../widgets/quote_footer.dart';
import '../widgets/rivals_sheets.dart';
import 'settings_screen.dart';

class BadgeItem {
  final String id;
  final String title;
  final String desc;
  final String howToEarn;
  final BadgeRarity rarity;
  final IconData icon;
  final Color color;
  final int current;
  final int target;
  final String unit;
  final bool isUnlocked;

  BadgeItem({
    required this.id,
    required this.title,
    required this.desc,
    required this.howToEarn,
    required this.rarity,
    required this.icon,
    required this.color,
    required this.current,
    required this.target,
    required this.unit,
    required this.isUnlocked,
  });

  double get progress =>
      target <= 0 ? 0.0 : (current / target).clamp(0.0, 1.0);

  String get shortProgressLabel {
    final clamped = current.clamp(0, target);
    return '$clamped/$target';
  }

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

class ForgeLevel {
  final int level;
  final String name;
  final int streak;

  const ForgeLevel({
    required this.level,
    required this.name,
    required this.streak,
  });
}

const List<ForgeLevel> forgeLevels = [
  ForgeLevel(level: 1, name: 'Fast Start', streak: 0),
  ForgeLevel(level: 2, name: 'Momentum', streak: 7),
  ForgeLevel(level: 3, name: 'Locked In', streak: 21),
  ForgeLevel(level: 4, name: 'Elite', streak: 30),
  ForgeLevel(level: 5, name: 'Legendary', streak: 45),
];

({ForgeLevel current, ForgeLevel? next}) forgeLevelForStreak(int streak) {
  ForgeLevel current = forgeLevels.first;
  ForgeLevel? next;
  for (final lvl in forgeLevels) {
    if (streak >= lvl.streak) {
      current = lvl;
    } else {
      next = lvl;
      break;
    }
  }
  return (current: current, next: next);
}

String nextLevelMotivation(int streak) {
  final info = forgeLevelForStreak(streak);
  final next = info.next;
  if (next == null) {
    return 'Legendary status achieved. You are at the top.';
  }
  final daysLeft = (next.streak - streak).clamp(1, next.streak);
  final dayWord = daysLeft == 1 ? 'day' : 'days';
  return '$daysLeft more streak $dayWord to reach ${next.name}. Keep pushing.';
}

class _AchievementsScreenState extends State<AchievementsScreen> {
  bool _isLoading = true;
  bool _showAllForged = false;
  bool _showAllUnforged = false;
  int _streak = 0;
  int _bestStreak = 0;
  int _weeklyPoints = 0;
  int _momentumScore = 0;
  int _focusWeekMins = 0;
  int _focusTotalMins = 0;
  int _totalHabitsDone = 0;
  int _perfectDays = 0;
  int _blockedAttempts = 0;
  int _todayDone = 0;
  ArenaSnapshot? _arena;
  GlobalLegendsResult? _legends;

  @override
  void initState() {
    super.initState();
    _loadStats();
  }

  Future<void> _loadStats() async {
    final habits = await HabitStorageService.loadHabits();
    final streak = await HabitStorageService.loadStreak();
    final loadedBestStreak = await HabitStorageService.loadBestStreak();
    final history = await HabitStorageService.loadHistory();
    final focusWeekMins = await FocusStorage.loadWeekMinutes();
    final focusTotalMins = await FocusStorage.loadTotalMinutes();
    final totalHabitsDone = await HabitStorageService.loadTotalHabitsDone();
    final perfectDays = await HabitStorageService.loadPerfectDaysCount();
    final blockedAttempts = ShieldService.instance.blockedAttempts;
    final arenaFuture = RivalsService.instance.loadArenaSnapshot();
    final legendsFuture = RivalsService.instance.loadGlobalLegends(limit: 10);
    final arena = await arenaFuture;
    final legends = await legendsFuture;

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
      _bestStreak = loadedBestStreak < streak ? streak : loadedBestStreak;
      _weeklyPoints = weeklyPoints;
      _momentumScore = score;
      _focusWeekMins = focusWeekMins;
      _focusTotalMins = focusTotalMins;
      _totalHabitsDone = totalHabitsDone;
      _perfectDays = perfectDays;
      _blockedAttempts = blockedAttempts;
      _todayDone = todayDone;
      _arena = arena;
      _legends = legends;
      _isLoading = false;
    });
  }

  Future<void> _handleAddFriendFlow() async {
    final rivals = RivalsService.instance;
    if (!rivals.hasOptedIn) {
      final optedIn = await showRivalsOptInScreen(context);
      if (!optedIn || !mounted) return;
    }
    final added = await showAddFriendSheet(context);
    if (added && mounted) {
      await _loadStats();
    }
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
            _buildRarityTile(badge, theme, size: 68, iconSize: 32),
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

  int _metricValue(BadgeMetric metric) => badgeMetricValue(
        metric,
        todayDone: _todayDone,
        streak: _streak,
        focusWeekMins: _focusWeekMins,
        focusTotalMins: _focusTotalMins,
        totalHabitsDone: _totalHabitsDone,
        perfectDays: _perfectDays,
        blockedAttempts: _blockedAttempts,
      );

  void _triggerConfettiBurst(Color accent) {
    AppSettingsService.instance.lightImpact();
    final overlay = Overlay.maybeOf(context);
    if (overlay == null) return;
    late OverlayEntry entry;
    entry = OverlayEntry(
      builder: (_) => _ConfettiBurstOverlay(
        accentColor: accent,
        onComplete: () => entry.remove(),
      ),
    );
    overlay.insert(entry);
  }

  Widget _buildRarityTile(
    BadgeItem badge,
    AppTheme theme, {
    double size = 48,
    double iconSize = 24,
  }) {
    final c = badge.color;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        gradient: LinearGradient(
          colors: [badge.rarity.iconStart, badge.rarity.iconEnd],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        boxShadow: [
          BoxShadow(
            color: c.withOpacity(badge.isUnlocked ? 0.42 : 0.22),
            blurRadius: badge.isUnlocked ? 16 : 10,
            spreadRadius: badge.isUnlocked ? 1 : 0,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      alignment: Alignment.center,
      child: Icon(badge.icon, size: iconSize, color: Colors.white),
    );
  }

  Widget _buildBadgeCard(BadgeItem b, AppTheme theme) {
    final cardGradient = theme.isDark
        ? LinearGradient(
            colors: [b.rarity.cardStart, b.rarity.cardEnd],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          )
        : LinearGradient(
            colors: [
              Color.alphaBlend(
                b.color.withOpacity(b.isUnlocked ? 0.16 : 0.09),
                theme.surface,
              ),
              Color.alphaBlend(
                b.color.withOpacity(b.isUnlocked ? 0.07 : 0.03),
                theme.surface,
              ),
            ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          );

    final card = DecoratedBox(
      decoration: BoxDecoration(
        gradient: cardGradient,
        borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
        border: Border.all(
          color: b.color.withOpacity(b.isUnlocked ? 0.48 : 0.24),
          width: b.isUnlocked ? 1.2 : 1.0,
        ),
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
        child: InkWell(
          borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
          onTap: () {
            if (b.isUnlocked) {
              _triggerConfettiBurst(b.color);
              ScaffoldMessenger.of(context)
                ..hideCurrentSnackBar()
                ..showSnackBar(
                  SnackBar(
                    content: Text('✦ ${b.title} forged!'),
                    duration: const Duration(milliseconds: 1400),
                    behavior: SnackBarBehavior.floating,
                  ),
                );
            } else {
              _showBadgeSheet(context, b, theme);
            }
          },
          onLongPress: () => _showBadgeSheet(context, b, theme),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 7, vertical: 2.5),
                      decoration: BoxDecoration(
                        color: b.color.withOpacity(0.18),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        b.rarity.label,
                        style: theme.caption.copyWith(
                          fontSize: 9,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 0.7,
                          color: b.color,
                        ),
                      ),
                    ),
                    if (!b.isUnlocked)
                      Container(
                        width: 22,
                        height: 22,
                        decoration: BoxDecoration(
                          color: b.color.withOpacity(0.14),
                          shape: BoxShape.circle,
                        ),
                        alignment: Alignment.center,
                        child: Icon(
                          Icons.lock_rounded,
                          size: 12,
                          color: b.color,
                        ),
                      )
                    else
                      Icon(
                        Icons.auto_awesome_rounded,
                        size: 15,
                        color: b.color,
                      ),
                  ],
                ),
                const SizedBox(height: 8),
                _buildRarityTile(b, theme, size: 48, iconSize: 24),
                const SizedBox(height: 10),
                Text(
                  b.title,
                  style: theme.bodyStrong.copyWith(
                    fontSize: 13.5,
                    height: 1.18,
                    color: theme.text,
                  ),
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 3),
                Text(
                  b.desc,
                  style: theme.caption.copyWith(
                    fontSize: 11,
                    color: theme.textSecondary,
                  ),
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                const Spacer(),
                if (b.isUnlocked)
                  Text(
                    '✦ Forged',
                    style: theme.caption.copyWith(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.6,
                      color: b.color,
                    ),
                  )
                else ...[
                  ClipRRect(
                    borderRadius: BorderRadius.circular(3),
                    child: LinearProgressIndicator(
                      value: b.progress,
                      minHeight: 5,
                      backgroundColor: theme.isDark
                          ? Colors.white.withOpacity(0.12)
                          : b.color.withOpacity(0.16),
                      valueColor: AlwaysStoppedAnimation<Color>(b.color),
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    b.shortProgressLabel,
                    style: theme.caption.copyWith(
                      fontSize: 11,
                      color: b.color.withOpacity(0.95),
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );

    if (b.isUnlocked) return card;
    return Opacity(
      opacity: theme.isDark ? 0.84 : 0.90,
      child: card,
    );
  }

  @override
  Widget build(BuildContext context) {
    final List<BadgeItem> badges = badgesConfig.map((def) {
      final current = _metricValue(def.metric);
      return BadgeItem(
        id: def.id,
        title: def.name,
        desc: def.desc,
        howToEarn: def.howToEarn,
        rarity: def.rarity,
        icon: def.icon,
        color: def.rarity.color,
        current: current,
        target: def.target,
        unit: def.unit,
        isUnlocked: current >= def.target,
      );
    }).toList();

    final unlockedBadges = badges.where((b) => b.isUnlocked).toList();
    final lockedBadges = badges.where((b) => !b.isUnlocked).toList();
    final unlockedCount = unlockedBadges.length;
    final levelInfo = forgeLevelForStreak(_streak);
    final currentLevel = levelInfo.current;
    final nextLevel = levelInfo.next;
    final levelSpan = nextLevel == null
        ? 1
        : (nextLevel.streak - currentLevel.streak).clamp(1, 90);
    final levelProgress = nextLevel == null
        ? 1.0
        : ((_streak - currentLevel.streak) / levelSpan).clamp(0.0, 1.0);
    final daysToNext = nextLevel == null
        ? 0
        : (nextLevel.streak - _streak).clamp(0, nextLevel.streak);

    return AnimatedBuilder(
      animation: Listenable.merge([ThemeService.instance, RivalsService.instance]),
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
              ? const AppLoadingState(label: 'Loading achievements...')
              : CollapsingNavScrollListener(
                  child: RefreshIndicator(
                  onRefresh: _loadStats,
                  color: theme.accent,
                  backgroundColor: theme.surface,
                  child: ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.pagePadding,
                      8,
                      AppSpacing.pagePadding,
                      104,
                    ),
                    children: [
                      Text(AppLocalizations.of(context).momentumIdentity,
                          style: theme.overline),
                      const SizedBox(height: 6),
                      GradientHeading(
                        prefix: 'Your ',
                        highlighted: 'Achievements',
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
                            Text(AppLocalizations.of(context).momentumScore,
                                style: theme.caption),
                            const SizedBox(height: 8),
                            Text(
                              '$_momentumScore',
                              style: theme.display.copyWith(
                                fontSize: 44,
                                color: theme.accent,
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
                                Expanded(
                                  child: Text(
                                    '+$_weeklyPoints pts this week',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: theme.caption
                                        .copyWith(color: theme.text),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Flexible(
                                  child: Text(
                                    _nextTierLabel(_momentumScore),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    textAlign: TextAlign.right,
                                    style: theme.caption,
                                  ),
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
                            AppLocalizations.of(context).streak,
                            theme,
                            valueColor: theme.accent,
                          ),
                          const SizedBox(width: AppSpacing.cardGap),
                          _buildMiniCard(
                            '$unlockedCount/${badges.length}',
                            AppLocalizations.of(context).badges,
                            theme,
                            valueColor: theme.accent,
                          ),
                          const SizedBox(width: AppSpacing.cardGap),
                          _buildMiniCard(
                            'L${currentLevel.level}',
                            AppLocalizations.of(context).level,
                            theme,
                            valueColor: theme.accent,
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.cardGap),

                      // Level Forge (matching HTML 5-level grid)
                      Container(
                        padding: const EdgeInsets.all(AppSpacing.cardPadding),
                        decoration: theme.cardDecoration,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text('⚒ LEVEL FORGE',
                                          style: theme.overline),
                                      const SizedBox(height: 4),
                                      Text(
                                        'Level ${currentLevel.level} — ${currentLevel.name}',
                                        style: theme.title
                                            .copyWith(color: theme.accent),
                                      ),
                                    ],
                                  ),
                                ),
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: [
                                    Text('NEXT', style: theme.overline),
                                    const SizedBox(height: 4),
                                    Text(
                                      nextLevel != null
                                          ? 'Level ${nextLevel.level}'
                                          : 'MAX!',
                                      style: theme.title,
                                    ),
                                  ],
                                ),
                              ],
                            ),
                            const SizedBox(height: 14),
                            Row(
                              children: forgeLevels.map((lvl) {
                                final isCurrent =
                                    lvl.level == currentLevel.level;
                                final isUnlocked = _streak >= lvl.streak;
                                return Expanded(
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 2.5),
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                          vertical: 9, horizontal: 2),
                                      decoration: BoxDecoration(
                                        color: isCurrent
                                            ? theme.accent.withOpacity(0.14)
                                            : isUnlocked
                                                ? theme.accent.withOpacity(0.06)
                                                : theme.surfaceHigh
                                                    .withOpacity(0.65),
                                        borderRadius: BorderRadius.circular(12),
                                        border: isCurrent
                                            ? Border.all(
                                                color: theme.accent, width: 1.5)
                                            : null,
                                      ),
                                      child: Column(
                                        children: [
                                          Text(
                                            'L${lvl.level}',
                                            style: theme.overline.copyWith(
                                              fontSize: 9.5,
                                              color: isCurrent
                                                  ? theme.accent
                                                  : theme.textSecondary,
                                            ),
                                          ),
                                          const SizedBox(height: 2),
                                          FittedBox(
                                            fit: BoxFit.scaleDown,
                                            child: Text(
                                              lvl.name,
                                              style: theme.caption.copyWith(
                                                fontSize: 9.5,
                                                fontWeight: FontWeight.w700,
                                                color: isCurrent
                                                    ? theme.accent
                                                    : isUnlocked
                                                        ? theme.text
                                                        : theme.textSecondary,
                                              ),
                                            ),
                                          ),
                                          const SizedBox(height: 2),
                                          Text(
                                            lvl.streak == 0
                                                ? 'Start'
                                                : '${lvl.streak}d',
                                            style: theme.caption.copyWith(
                                              fontSize: 9.5,
                                              color: theme.textSecondary,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                );
                              }).toList(),
                            ),
                            const SizedBox(height: 14),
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
                                Expanded(
                                  child: Text(
                                    nextLevel != null
                                        ? '$_streak / ${nextLevel.streak} streak days'
                                        : '$_streak streak days',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: theme.caption.copyWith(
                                      color: theme.accent,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Flexible(
                                  child: Text(
                                    nextLevel != null
                                        ? '$daysToNext to next level'
                                        : 'MAX LEVEL!',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    textAlign: TextAlign.right,
                                    style: theme.caption,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 20),

                      // Forged & Unforged Badges (4-card preview, tap to expand)
                      Builder(
                        builder: (context) {
                          final sortedLocked = [...lockedBadges]
                            ..sort((a, b) {
                              final p = b.progress.compareTo(a.progress);
                              if (p != 0) return p;
                              return a.rarity.index.compareTo(b.rarity.index);
                            });
                          final visibleForged = _showAllForged
                              ? unlockedBadges
                              : unlockedBadges.take(4).toList();
                          final visibleUnforged = _showAllUnforged
                              ? sortedLocked
                              : sortedLocked.take(4).toList();
                          final hasMoreForged = unlockedBadges.length > 4;
                          final hasMoreUnforged = sortedLocked.length > 4;

                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              GradientHeading(
                                prefix: 'Forge ',
                                highlighted: 'badges',
                                style: theme.title,
                                baseColor: theme.text,
                              ),
                              const SizedBox(height: AppSpacing.cardGap),
                              _buildBadgeSectionHeader(
                                label:
                                    '⚒ ${AppLocalizations.of(context).forgedBadges} (${unlockedBadges.length})',
                                count: unlockedBadges.length,
                                isExpanded: _showAllForged,
                                showToggle: hasMoreForged,
                                theme: theme,
                                onToggle: () => setState(
                                    () => _showAllForged = !_showAllForged),
                              ),
                              const SizedBox(height: 10),
                              if (unlockedBadges.isEmpty)
                                Container(
                                  width: double.infinity,
                                  padding: const EdgeInsets.all(20),
                                  decoration: theme.cardDecoration,
                                  child: Text(
                                    'Complete habits to forge your first badge!',
                                    textAlign: TextAlign.center,
                                    style: theme.caption.copyWith(fontSize: 13),
                                  ),
                                )
                              else ...[
                                GridView.builder(
                                  shrinkWrap: true,
                                  physics: const NeverScrollableScrollPhysics(),
                                  gridDelegate:
                                      const SliverGridDelegateWithFixedCrossAxisCount(
                                    crossAxisCount: 2,
                                    crossAxisSpacing: AppSpacing.cardGap,
                                    mainAxisSpacing: AppSpacing.cardGap,
                                    mainAxisExtent: 184,
                                  ),
                                  itemCount: visibleForged.length,
                                  itemBuilder: (context, i) =>
                                      _buildBadgeCard(visibleForged[i], theme),
                                ),
                                if (hasMoreForged) ...[
                                  const SizedBox(height: 10),
                                  _buildExpandBadgesButton(
                                    label: _showAllForged
                                        ? 'Show fewer forged badges'
                                        : 'View all ${unlockedBadges.length} forged badges',
                                    isExpanded: _showAllForged,
                                    theme: theme,
                                    onTap: () => setState(() =>
                                        _showAllForged = !_showAllForged),
                                  ),
                                ],
                              ],
                              const SizedBox(height: 18),
                              if (sortedLocked.isNotEmpty) ...[
                                _buildBadgeSectionHeader(
                                  label:
                                      '🔒 ${AppLocalizations.of(context).unforged} (${sortedLocked.length})',
                                  count: sortedLocked.length,
                                  isExpanded: _showAllUnforged,
                                  showToggle: hasMoreUnforged,
                                  theme: theme,
                                  onToggle: () => setState(() =>
                                      _showAllUnforged = !_showAllUnforged),
                                ),
                                const SizedBox(height: 10),
                                GridView.builder(
                                  shrinkWrap: true,
                                  physics: const NeverScrollableScrollPhysics(),
                                  gridDelegate:
                                      const SliverGridDelegateWithFixedCrossAxisCount(
                                    crossAxisCount: 2,
                                    crossAxisSpacing: AppSpacing.cardGap,
                                    mainAxisSpacing: AppSpacing.cardGap,
                                    mainAxisExtent: 184,
                                  ),
                                  itemCount: visibleUnforged.length,
                                  itemBuilder: (context, i) => _buildBadgeCard(
                                      visibleUnforged[i], theme),
                                ),
                                if (hasMoreUnforged) ...[
                                  const SizedBox(height: 10),
                                  _buildExpandBadgesButton(
                                    label: _showAllUnforged
                                        ? 'Show fewer unforged badges'
                                        : 'View all ${sortedLocked.length} unforged badges',
                                    isExpanded: _showAllUnforged,
                                    theme: theme,
                                    onTap: () => setState(() =>
                                        _showAllUnforged = !_showAllUnforged),
                                  ),
                                ],
                              ],
                            ],
                          );
                        },
                      ),
                      const SizedBox(height: 20),

                      // Your Rival & Momentum Arena
                      if (_arena != null) ...[
                        _buildYourRivalCard(_arena!, theme),
                        const SizedBox(height: AppSpacing.cardGap),
                        _buildMomentumArenaCard(_arena!, theme),
                        const SizedBox(height: AppSpacing.cardGap),
                      ],

                      // Global Legends (real opted-in users from publicProfiles)
                      _buildGlobalLegendsCard(theme),
                      const SizedBox(height: AppSpacing.cardGap),

                      // Guidance Card
                      Container(
                        padding: const EdgeInsets.all(AppSpacing.cardPadding),
                        decoration: theme.cardDecoration,
                        child: Row(
                          children: [
                            Icon(Icons.auto_awesome_outlined,
                                color: theme.accent, size: 22),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                nextLevelMotivation(_streak),
                                style: theme.body.copyWith(
                                  color: theme.textSecondary,
                                  fontSize: 13.5,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      QuoteFooter(
                        dataLine: _weeklyPoints == 0
                            ? 'Complete your first habit today to start building your Momentum Score.'
                            : 'You logged $_weeklyPoints habit wins in the last 7 days.',
                        bottomPadding: 16,
                      ),
                    ],
                  ),
                ),
                ),
        );
      },
    );
  }

  Widget _buildBadgeSectionHeader({
    required String label,
    required int count,
    required bool isExpanded,
    required bool showToggle,
    required AppTheme theme,
    required VoidCallback onToggle,
  }) {
    final row = Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(
          child: Text(
            label,
            style: theme.overline,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        if (showToggle)
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                isExpanded ? 'Show less' : 'See all $count',
                style: theme.caption.copyWith(
                  color: theme.accent,
                  fontWeight: FontWeight.w700,
                ),
              ),
              Icon(
                isExpanded
                    ? Icons.keyboard_arrow_up_rounded
                    : Icons.keyboard_arrow_down_rounded,
                size: 18,
                color: theme.accent,
              ),
            ],
          ),
      ],
    );
    if (!showToggle) return row;
    return InkWell(
      borderRadius: BorderRadius.circular(8),
      onTap: onToggle,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 2),
        child: row,
      ),
    );
  }

  Widget _buildExpandBadgesButton({
    required String label,
    required bool isExpanded,
    required AppTheme theme,
    required VoidCallback onTap,
  }) {
    return Material(
      color: theme.surfaceHigh,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(vertical: 11, horizontal: 14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: theme.accent.withOpacity(0.28)),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                label,
                style: theme.bodyStrong.copyWith(
                  fontSize: 13,
                  color: theme.accent,
                ),
              ),
              const SizedBox(width: 4),
              Icon(
                isExpanded
                    ? Icons.keyboard_arrow_up_rounded
                    : Icons.keyboard_arrow_down_rounded,
                size: 18,
                color: theme.accent,
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showPlayerDetailSheet({
    required BuildContext context,
    required AppTheme theme,
    required String sourceLabel,
    required int rank,
    required String username,
    required int level,
    required int streak,
    required int weeklyPoints,
    required String tierName,
    required bool isMe,
    bool isHidden = false,
    bool isGlobalTopLegend = false,
    int? totalHabitsDone,
    int? forgedBadgesCount,
    int? bestStreak,
    String? standingNote,
  }) {
    final totalBadgesCount = badgesConfig.length;
    final unforgedCount = forgedBadgesCount == null
        ? null
        : (totalBadgesCount - forgedBadgesCount).clamp(0, totalBadgesCount);
    final levelInfo = forgeLevelForStreak(streak);
    final rankColor = isGlobalTopLegend || rank == 1
        ? const Color(0xFFFFB43C)
        : rank == 2
            ? const Color(0xFFC0C7D4)
            : rank == 3
                ? const Color(0xFFD98A54)
                : theme.accent;
    final rankLabel = isGlobalTopLegend
        ? '🥇 #1 Top Legend'
        : rank == 1
            ? '🥇 #1'
            : rank == 2
                ? '🥈 #2'
                : rank == 3
                    ? '🥉 #3'
                    : '#$rank';
    final initials = username.length >= 2
        ? username.substring(0, 2).toUpperCase()
        : (username.isNotEmpty ? username[0].toUpperCase() : '?');
    final tierColor = ArenaTierConfig.forPoints(weeklyPoints).color;

    String summary;
    if (standingNote != null && standingNote.isNotEmpty) {
      summary = standingNote;
    } else if (isHidden) {
      summary =
          'Leaderboard sharing is off for @$username, so only their username is visible right now.';
    } else if (isGlobalTopLegend) {
      summary =
          '@$username leads Global Legends at Level ${levelInfo.current.level} (${levelInfo.current.name}) with a $streak-day streak'
          '${totalHabitsDone != null ? ', $totalHabitsDone habits done' : ''}'
          '${forgedBadgesCount != null ? ', and $forgedBadgesCount/$totalBadgesCount forged badges' : ''}.';
    } else if (isMe) {
      final forgedText = forgedBadgesCount != null
          ? '$forgedBadgesCount forged and $unforgedCount unforged left'
          : 'keep forging badges';
      summary =
          'You\'re ranked #$rank in $sourceLabel with $weeklyPoints pts this week — $forgedText.';
    } else {
      summary =
          '@$username holds #$rank in $sourceLabel at Level ${levelInfo.current.level} (${levelInfo.current.name}) with a $streak-day streak and $weeklyPoints pts this week.';
    }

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
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 26),
        child: SafeArea(
          top: false,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 38,
                  height: 4,
                  decoration: BoxDecoration(
                    color: theme.textSecondary.withOpacity(0.32),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: rankColor.withOpacity(0.16),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: rankColor.withOpacity(0.38)),
                      ),
                      child: Text(
                        '$rankLabel · $sourceLabel',
                        style: theme.caption.copyWith(
                          color: rankColor,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Container(
                  width: 68,
                  height: 68,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: LinearGradient(
                      colors: [
                        rankColor.withOpacity(0.28),
                        rankColor.withOpacity(0.10),
                      ],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    border: Border.all(color: rankColor, width: 2),
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    initials,
                    style: theme.title.copyWith(
                      color: rankColor,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  isMe ? '@$username (You)' : '@$username',
                  style: theme.title.copyWith(color: theme.text),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 6),
                if (!isHidden)
                  Wrap(
                    alignment: WrapAlignment.center,
                    spacing: 8,
                    runSpacing: 6,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: theme.accent.withOpacity(0.14),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          'Level $level — ${levelInfo.current.name}',
                          style: theme.caption.copyWith(
                            color: theme.accent,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: tierColor.withOpacity(0.14),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          '$tierName Tier',
                          style: theme.caption.copyWith(
                            color: tierColor,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                const SizedBox(height: 14),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(14),
                  decoration: theme.highCardDecoration,
                  child: Text(
                    summary,
                    style: theme.body.copyWith(
                      fontSize: 13.5,
                      color: theme.text,
                      height: 1.4,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),
                if (!isHidden) ...[
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: _buildPlayerStatBox(
                          label: 'HABITS DONE',
                          value: totalHabitsDone?.toString() ?? '—',
                          sub: totalHabitsDone != null
                              ? 'All-time completed'
                              : 'Not synced yet',
                          color: AppStatsColors.mint,
                          theme: theme,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _buildPlayerStatBox(
                          label: 'FORGED BADGES',
                          value: forgedBadgesCount != null
                              ? '$forgedBadgesCount/$totalBadgesCount'
                              : '—',
                          sub: unforgedCount != null
                              ? '$unforgedCount unforged left'
                              : 'Not synced yet',
                          color: const Color(0xFFFFB43C),
                          theme: theme,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: _buildPlayerStatBox(
                          label: 'STREAK',
                          value: '${streak}d',
                          sub: bestStreak != null
                              ? 'Best: ${bestStreak}d'
                              : 'Active streak',
                          color: AppStatsColors.coral,
                          theme: theme,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _buildPlayerStatBox(
                          label: 'WEEKLY PTS',
                          value: '$weeklyPoints',
                          sub: '$tierName Tier',
                          color: AppStatsColors.sky,
                          theme: theme,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: theme.highCardDecoration,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text('FORGE LEVEL LADDER', style: theme.overline),
                            Text(
                              levelInfo.next != null
                                  ? '${(levelInfo.next!.streak - streak).clamp(1, 999)}d to L${levelInfo.next!.level}'
                                  : 'MAX · Legendary',
                              style: theme.caption.copyWith(
                                color: theme.accent,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Row(
                          children: forgeLevels.map((lvl) {
                            final reached = streak >= lvl.streak;
                            final current = lvl.level == levelInfo.current.level;
                            return Expanded(
                              child: Padding(
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 2),
                                child: Container(
                                  padding:
                                      const EdgeInsets.symmetric(vertical: 6),
                                  decoration: BoxDecoration(
                                    color: current
                                        ? theme.accent.withOpacity(0.18)
                                        : reached
                                            ? theme.accent.withOpacity(0.08)
                                            : theme.surface,
                                    borderRadius: BorderRadius.circular(8),
                                    border: current
                                        ? Border.all(
                                            color: theme.accent, width: 1.2)
                                        : null,
                                  ),
                                  child: Text(
                                    'L${lvl.level}',
                                    textAlign: TextAlign.center,
                                    style: theme.caption.copyWith(
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w800,
                                      color: current
                                          ? theme.accent
                                          : reached
                                              ? theme.text
                                              : theme.textSecondary,
                                    ),
                                  ),
                                ),
                              ),
                            );
                          }).toList(),
                        ),
                      ],
                    ),
                  ),
                  if (totalHabitsDone == null || forgedBadgesCount == null) ...[
                    const SizedBox(height: 10),
                    Text(
                      'Habits done and forged badge totals appear once this user syncs on the latest app version.',
                      style: theme.caption.copyWith(fontSize: 11.5),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ],
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () => Navigator.pop(ctx),
                    child: const Text('Close'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildPlayerStatBox({
    required String label,
    required String value,
    required String sub,
    required Color color,
    required AppTheme theme,
  }) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Color.alphaBlend(color.withOpacity(0.08), theme.surfaceHigh),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withOpacity(0.24)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: theme.overline.copyWith(fontSize: 9.5, color: color),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: theme.title.copyWith(fontSize: 20, color: theme.text),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 2),
          Text(
            sub,
            style: theme.caption.copyWith(fontSize: 11),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }

  Widget _buildYourRivalCard(ArenaSnapshot arena, AppTheme theme) {
    final matchup = arena.rivalMatchup;

    return Container(
      padding: const EdgeInsets.all(AppSpacing.cardPadding),
      decoration: theme.cardDecoration,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: GradientHeading(
                    prefix: 'Your ',
                    highlighted: 'rival',
                    style: theme.title,
                    baseColor: theme.text,
                  ),
                ),
              ),
              if (matchup != null) ...[
                const SizedBox(width: 8),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: (matchup.isAhead
                            ? AppStatsColors.mint
                            : AppStatsColors.rose)
                        .withOpacity(0.16),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    matchup.deltaLabel,
                    style: theme.caption.copyWith(
                      color: matchup.isAhead
                          ? AppStatsColors.mint
                          : AppStatsColors.rose,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 12),
          if (matchup == null) ...[
            Text(
              'Add friends to see your closest weekly rival and race up the leaderboard.',
              style: theme.caption,
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: _handleAddFriendFlow,
                icon: const Icon(Icons.person_add_outlined, size: 18),
                label: const Text('Add a friend to compete'),
              ),
            ),
          ] else ...[
            Material(
              color: Colors.transparent,
              child: InkWell(
                borderRadius: BorderRadius.circular(14),
                onTap: () {
                  final r = matchup.rival;
                  final rivalRank =
                      arena.leaderboard.indexWhere((e) => e.uid == r.uid) + 1;
                  final note = r.isHidden
                      ? null
                      : matchup.isAhead
                          ? (matchup.delta == 0
                              ? 'You\'re tied with @${r.username} at ${r.weeklyPoints} pts this week!'
                              : 'You\'re ${matchup.delta} pts ahead of @${r.username} this week. Keep completing habits to stay on top!')
                          : '@${r.username} is ${-matchup.delta} pts ahead of you this week. Complete habits and focus sessions to overtake them!';
                  _showPlayerDetailSheet(
                    context: context,
                    theme: theme,
                    sourceLabel: 'Momentum Arena',
                    rank: rivalRank > 0 ? rivalRank : 1,
                    username: r.username,
                    level: r.level,
                    streak: r.streak,
                    weeklyPoints: r.weeklyPoints,
                    tierName: ArenaTierConfig.forPoints(r.weeklyPoints).name,
                    isMe: false,
                    isHidden: r.isHidden,
                    totalHabitsDone: r.totalHabitsDone,
                    forgedBadgesCount: r.forgedBadgesCount,
                    bestStreak: r.bestStreak,
                    standingNote: note,
                  );
                },
                child: Container(
                  padding: const EdgeInsets.all(14),
                  decoration: theme.highCardDecoration,
                  child: Row(
                    children: [
                      CircleAvatar(
                        radius: 20,
                        backgroundColor: AppStatsColors.coral.withOpacity(0.18),
                        child: Text(
                          matchup.rival.username.isNotEmpty
                              ? matchup.rival.username[0].toUpperCase()
                              : 'R',
                          style: theme.bodyStrong
                              .copyWith(color: AppStatsColors.coral),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '@${matchup.rival.username}',
                              style: theme.bodyStrong,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 2),
                            Text(
                              matchup.rival.isHidden
                                  ? 'Hidden from leaderboards'
                                  : 'Level ${matchup.rival.level} · ${matchup.rival.streak}d streak',
                              style: theme.caption,
                            ),
                          ],
                        ),
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            '${matchup.rival.weeklyPoints}',
                            style: theme.title
                                .copyWith(color: AppStatsColors.yellow),
                          ),
                          Text('pts', style: theme.caption),
                        ],
                      ),
                      const SizedBox(width: 4),
                      Icon(Icons.chevron_right_rounded,
                          size: 18, color: theme.textSecondary),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildMomentumArenaCard(ArenaSnapshot arena, AppTheme theme) {
    final tier = ArenaTierConfig.forPoints(arena.me.weeklyPoints);
    final nextTier = ArenaTierConfig.nextTierForPoints(arena.me.weeklyPoints);

    return Container(
      padding: const EdgeInsets.all(AppSpacing.cardPadding),
      decoration: theme.cardDecoration,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: GradientHeading(
                  prefix: 'Momentum ',
                  highlighted: 'Arena',
                  style: theme.title,
                  baseColor: theme.text,
                ),
              ),
              IconButton(
                onPressed: _handleAddFriendFlow,
                tooltip: 'Add friend',
                icon: Icon(Icons.person_add_outlined,
                    color: theme.accent, size: 20),
                style: IconButton.styleFrom(
                  backgroundColor: theme.surfaceHigh,
                  padding: const EdgeInsets.all(8),
                  minimumSize: const Size(36, 36),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: tier.color.withOpacity(0.16),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  '${tier.name} Tier',
                  style: theme.caption.copyWith(
                    color: tier.color,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Rank #${arena.myRank} · ${arena.me.weeklyPoints} pts',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.caption.copyWith(color: theme.text),
                ),
              ),
              if (nextTier != null)
                Text(
                  '${nextTier.minPoints - arena.me.weeklyPoints} to ${nextTier.name}',
                  style: theme.caption,
                ),
            ],
          ),
          const SizedBox(height: 12),
          if (arena.friends.isEmpty) ...[
            Text(
              'Tap yourself anytime to see your Arena breakdown, or add friends to compete weekly.',
              style: theme.caption,
            ),
            const SizedBox(height: 10),
          ],
          Column(
            children: arena.leaderboard.asMap().entries.map((entry) {
              final rank = entry.key + 1;
              final item = entry.value;
              final itemTier = ArenaTierConfig.forPoints(item.weeklyPoints);
              final rankColor = rank == 1
                  ? const Color(0xFFFFB43C)
                  : rank == 2
                      ? const Color(0xFFC0C7D4)
                      : rank == 3
                          ? const Color(0xFFD98A54)
                          : theme.textSecondary;
              return Container(
                margin: const EdgeInsets.only(bottom: 8),
                decoration: BoxDecoration(
                  color: item.isMe
                      ? theme.accent.withOpacity(0.12)
                      : theme.surfaceHigh,
                  borderRadius: BorderRadius.circular(12),
                  border: item.isMe
                      ? Border.all(color: theme.accent.withOpacity(0.45))
                      : null,
                ),
                child: Material(
                  color: Colors.transparent,
                  borderRadius: BorderRadius.circular(12),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: () {
                      final diff = item.weeklyPoints - arena.me.weeklyPoints;
                      String? note;
                      if (!item.isMe && !item.isHidden) {
                        if (diff > 0) {
                          note =
                              '@${item.username} is ranked #$rank — $diff pts ahead of you this week in ${itemTier.name} Tier.';
                        } else if (diff < 0) {
                          note =
                              '@${item.username} is ranked #$rank — ${-diff} pts behind you this week in ${itemTier.name} Tier.';
                        } else {
                          note =
                              '@${item.username} is tied with you at ${item.weeklyPoints} pts this week!';
                        }
                      }
                      _showPlayerDetailSheet(
                        context: context,
                        theme: theme,
                        sourceLabel: 'Momentum Arena',
                        rank: rank,
                        username: item.username,
                        level: item.level,
                        streak: item.streak,
                        weeklyPoints: item.weeklyPoints,
                        tierName: itemTier.name,
                        isMe: item.isMe,
                        isHidden: item.isHidden,
                        totalHabitsDone: item.totalHabitsDone,
                        forgedBadgesCount: item.forgedBadgesCount,
                        bestStreak: item.bestStreak,
                        standingNote: note,
                      );
                    },
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 10),
                      child: Row(
                        children: [
                          SizedBox(
                            width: 28,
                            child: Text(
                              rank <= 3
                                  ? ['🥇', '🥈', '🥉'][rank - 1]
                                  : '#$rank',
                              style: theme.bodyStrong.copyWith(
                                color: rankColor,
                                fontSize: 13,
                              ),
                            ),
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  item.isMe
                                      ? '@${item.username} (You)'
                                      : '@${item.username}',
                                  style:
                                      theme.bodyStrong.copyWith(fontSize: 13.5),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                Text(
                                  item.isHidden
                                      ? 'Hidden · Tap for info'
                                      : 'L${item.level} · ${item.streak}d · ${itemTier.name}',
                                  style: theme.caption.copyWith(fontSize: 11),
                                ),
                              ],
                            ),
                          ),
                          Text(
                            '${item.weeklyPoints} pts',
                            style: theme.bodyStrong.copyWith(
                              color: AppStatsColors.yellow,
                              fontSize: 13.5,
                            ),
                          ),
                          if (!item.isMe) ...[
                            const SizedBox(width: 4),
                            GestureDetector(
                              behavior: HitTestBehavior.opaque,
                              onTap: () async {
                                await RivalsService.instance
                                    .removeFriend(item.uid);
                                await _loadStats();
                              },
                              child: Padding(
                                padding: const EdgeInsets.all(4),
                                child: Icon(Icons.close,
                                    size: 16, color: theme.textSecondary),
                              ),
                            ),
                          ] else ...[
                            const SizedBox(width: 2),
                            Icon(Icons.chevron_right_rounded,
                                size: 17, color: theme.textSecondary),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
          if (arena.friends.isEmpty) ...[
            const SizedBox(height: 4),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: _handleAddFriendFlow,
                icon: const Icon(Icons.person_add_outlined, size: 18),
                label: const Text('Add a friend to compete'),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildGlobalLegendsCard(AppTheme theme) {
    final legends = _legends;

    Widget body;
    if (legends == null || !legends.signedIn) {
      body = Text(
        'Sign in to view opted-in Global Legends.',
        style: theme.caption.copyWith(fontSize: 13),
      );
    } else if (legends.hasError) {
      body = Text(
        'Global Legends could not load right now. Try again once leaderboard rules are live.',
        style: theme.caption.copyWith(fontSize: 13),
      );
    } else if (legends.profiles.isEmpty) {
      body = Text(
        'No opted-in legends yet. Join the leaderboard from Momentum Arena to appear first.',
        style: theme.caption.copyWith(fontSize: 13),
      );
    } else {
      body = Column(
        children: [
          ...legends.profiles.asMap().entries.map((entry) {
            final rank = entry.key + 1;
            final profile = entry.value;
            final isMe =
                legends.currentUid != null && profile.uid == legends.currentUid;
            final isTopLegend = rank == 1;
            final initials = profile.username.length >= 2
                ? profile.username.substring(0, 2).toUpperCase()
                : (profile.username.isNotEmpty
                    ? profile.username[0].toUpperCase()
                    : '?');
            final rankColor = rank == 1
                ? const Color(0xFFFFB43C)
                : rank == 2
                    ? const Color(0xFFC0C7D4)
                    : rank == 3
                        ? const Color(0xFFD98A54)
                        : theme.textSecondary;

            final cardColor = isTopLegend
                ? Color.alphaBlend(
                    const Color(0xFFFFB43C).withOpacity(0.10),
                    theme.surfaceHigh,
                  )
                : isMe
                    ? theme.accent.withOpacity(0.12)
                    : theme.surfaceHigh;

            return Container(
              margin: const EdgeInsets.only(bottom: 8),
              decoration: BoxDecoration(
                color: cardColor,
                borderRadius: BorderRadius.circular(12),
                border: isTopLegend
                    ? Border.all(
                        color: const Color(0xFFFFB43C).withOpacity(0.55),
                        width: 1.2,
                      )
                    : isMe
                        ? Border.all(color: theme.accent.withOpacity(0.45))
                        : null,
              ),
              child: Material(
                color: Colors.transparent,
                borderRadius: BorderRadius.circular(12),
                child: InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: () {
                    _showPlayerDetailSheet(
                      context: context,
                      theme: theme,
                      sourceLabel: 'Global Legends',
                      rank: rank,
                      username: profile.username,
                      level: profile.level,
                      streak: profile.streak,
                      weeklyPoints: profile.weeklyPoints,
                      tierName: profile.tier,
                      isMe: isMe,
                      isGlobalTopLegend: isTopLegend,
                      totalHabitsDone:
                          isMe ? _totalHabitsDone : profile.totalHabitsDone,
                      forgedBadgesCount: isMe
                          ? countForgedBadges(
                              todayDone: _todayDone,
                              streak: _streak,
                              focusWeekMins: _focusWeekMins,
                              focusTotalMins: _focusTotalMins,
                              totalHabitsDone: _totalHabitsDone,
                              perfectDays: _perfectDays,
                              blockedAttempts: _blockedAttempts,
                            )
                          : profile.forgedBadgesCount,
                      bestStreak: isMe ? _bestStreak : profile.bestStreak,
                    );
                  },
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 10),
                    child: Row(
                      children: [
                        SizedBox(
                          width: 28,
                          child: Text(
                            rank <= 3
                                ? ['🥇', '🥈', '🥉'][rank - 1]
                                : '#$rank',
                            style: theme.bodyStrong.copyWith(
                              fontSize: 13,
                              color: isMe ? theme.accent : rankColor,
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        CircleAvatar(
                          radius: 17,
                          backgroundColor: isTopLegend
                              ? const Color(0xFFFFB43C).withOpacity(0.22)
                              : isMe
                                  ? theme.accent.withOpacity(0.2)
                                  : rankColor.withOpacity(0.14),
                          child: Text(
                            initials,
                            style: theme.caption.copyWith(
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                              color: isTopLegend
                                  ? const Color(0xFFFFB43C)
                                  : isMe
                                      ? theme.accent
                                      : rankColor,
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                isMe
                                    ? '@${profile.username} (You)'
                                    : '@${profile.username}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: theme.bodyStrong.copyWith(
                                  fontSize: 13.5,
                                  color: isTopLegend
                                      ? (theme.isDark
                                          ? const Color(0xFFFFE0A3)
                                          : theme.text)
                                      : isMe
                                          ? theme.accent
                                          : theme.text,
                                ),
                              ),
                              if (isTopLegend)
                                Text(
                                  'Top Legend · Highest streak',
                                  style: theme.caption.copyWith(
                                    fontSize: 10.5,
                                    color: const Color(0xFFFFB43C),
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          '🔥 ${profile.streak}d',
                          style: theme.caption.copyWith(
                            color: theme.text,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: (isTopLegend
                                    ? const Color(0xFFFFB43C)
                                    : theme.accent)
                                .withOpacity(0.16),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            'L${profile.level}',
                            style: theme.caption.copyWith(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w800,
                              color: isTopLegend
                                  ? const Color(0xFFFFB43C)
                                  : theme.accent,
                            ),
                          ),
                        ),
                        const SizedBox(width: 2),
                        Icon(Icons.chevron_right_rounded,
                            size: 16, color: theme.textSecondary),
                      ],
                    ),
                  ),
                ),
              ),
            );
          }),
          const SizedBox(height: 4),
          Text(
            'Tap any legend to see their habits done, forged badges, and level progress.',
            style: theme.caption.copyWith(fontSize: 11.5),
          ),
        ],
      );
    }

    return Container(
      padding: const EdgeInsets.all(AppSpacing.cardPadding),
      decoration: theme.cardDecoration,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('GLOBAL', style: theme.overline),
          const SizedBox(height: 4),
          GradientHeading(
            prefix: 'Global ',
            highlighted: 'Legends',
            style: theme.title,
            baseColor: theme.text,
          ),
          const SizedBox(height: 12),
          body,
        ],
      ),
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

class _ConfettiBurstOverlay extends StatefulWidget {
  final Color accentColor;
  final VoidCallback onComplete;

  const _ConfettiBurstOverlay({
    required this.accentColor,
    required this.onComplete,
  });

  @override
  State<_ConfettiBurstOverlay> createState() => _ConfettiBurstOverlayState();
}

class _ConfettiBurstOverlayState extends State<_ConfettiBurstOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final List<_ConfettiParticle> _particles;

  @override
  void initState() {
    super.initState();
    final rng = math.Random();
    final palette = [
      widget.accentColor,
      AppStatsColors.coral,
      AppStatsColors.yellow,
      AppStatsColors.mint,
      AppStatsColors.sky,
      AppStatsColors.lilac,
    ];
    _particles = List.generate(36, (i) {
      final angle = rng.nextDouble() * math.pi * 2;
      final speed = 120 + rng.nextDouble() * 240;
      return _ConfettiParticle(
        dx: math.cos(angle) * speed,
        dy: math.sin(angle) * speed - 80,
        size: 5 + rng.nextDouble() * 5,
        color: palette[i % palette.length],
        rotation: rng.nextDouble() * math.pi,
      );
    });
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 850),
    )
      ..addStatusListener((s) {
        if (s == AnimationStatus.completed) {
          widget.onComplete();
        }
      })
      ..forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) {
          return CustomPaint(
            size: MediaQuery.sizeOf(context),
            painter: _ConfettiPainter(
              progress: _controller.value,
              particles: _particles,
            ),
          );
        },
      ),
    );
  }
}

class _ConfettiParticle {
  final double dx;
  final double dy;
  final double size;
  final Color color;
  final double rotation;

  const _ConfettiParticle({
    required this.dx,
    required this.dy,
    required this.size,
    required this.color,
    required this.rotation,
  });
}

class _ConfettiPainter extends CustomPainter {
  final double progress;
  final List<_ConfettiParticle> particles;

  _ConfettiPainter({required this.progress, required this.particles});

  @override
  void paint(Canvas canvas, Size size) {
    final origin = Offset(size.width / 2, size.height * 0.45);
    final opacity = (1.0 - progress).clamp(0.0, 1.0);
    final paint = Paint();

    for (final p in particles) {
      final t = progress;
      final x = origin.dx + p.dx * t;
      final y = origin.dy + p.dy * t + 260 * t * t;
      paint.color = p.color.withOpacity(opacity);
      canvas.save();
      canvas.translate(x, y);
      canvas.rotate(p.rotation + t * 4);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset.zero, width: p.size, height: p.size * 0.6),
          const Radius.circular(1.5),
        ),
        paint,
      );
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant _ConfettiPainter oldDelegate) =>
      oldDelegate.progress != progress;
}
