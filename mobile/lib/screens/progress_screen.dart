import 'package:flutter/material.dart';
import '../models/habit.dart';
import '../services/habit_storage_service.dart';
import '../services/theme_service.dart';
import '../widgets/app_states.dart';
import '../widgets/brand_header.dart';
import '../widgets/nav_visibility.dart';
import 'settings_screen.dart';
import 'weekly_report_screen.dart';

class ProgressScreen extends StatefulWidget {
  const ProgressScreen({super.key});

  @override
  State<ProgressScreen> createState() => _ProgressScreenState();
}

class _ProgressScreenState extends State<ProgressScreen> {
  bool _isHeatmapTab = true;
  bool _isLoading = true;

  List<Habit> _habits = [];
  int _streak = 0;
  int _todayPct = 0;
  int _weekFocusMinutes = 0;
  int _consistencyScore = 0;
  List<double> _density30 = List.filled(30, 0.0);
  List<WeeklyDayStat> _weekDays = const [];
  Map<String, double> _categoryBreakdown = {};

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    final habits = await HabitStorageService.loadHabits();
    final streak = await HabitStorageService.loadStreak();
    final history = await HabitStorageService.loadHistory();
    final weekly = await WeeklyStats.load(blockedAttempts: 0, minutesSaved: 0);

    final now = DateTime.now();
    final todayStr = now.toIso8601String().substring(0, 10);
    final todayDone = habits.where((h) => h.done).length;
    final todayPct =
        habits.isEmpty ? 0 : ((todayDone / habits.length) * 100).round();

    final List<double> density = [];
    for (int i = 29; i >= 0; i--) {
      final d = now.subtract(Duration(days: i)).toIso8601String().substring(0, 10);
      if (d == todayStr) {
        density.add(habits.isEmpty ? 0.0 : todayDone / habits.length);
      } else if (history.containsKey(d)) {
        final pct = (history[d]!['pct'] as num?)?.toInt() ?? 0;
        density.add((pct / 100.0).clamp(0.0, 1.0));
      } else {
        density.add(0.0);
      }
    }

    final Map<String, List<double>> grouped = {};
    for (final h in habits) {
      grouped.putIfAbsent(h.category, () => []).add(h.completionPercentage);
    }
    final Map<String, double> breakdown = grouped.map(
      (k, v) => MapEntry(k, v.reduce((a, b) => a + b) / v.length),
    );

    if (!mounted) return;
    setState(() {
      _habits = habits;
      _streak = streak;
      _todayPct = todayPct;
      _weekFocusMinutes = weekly.focusMinutes;
      _consistencyScore = weekly.avgCompletionPct;
      _density30 = density;
      _weekDays = weekly.days;
      _categoryBreakdown = breakdown;
      _isLoading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: ThemeService.instance,
      builder: (context, _) {
        final theme = ThemeService.instance.current;
        final focusHours = _weekFocusMinutes ~/ 60;
        final focusMinsRem = _weekFocusMinutes % 60;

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
              ? const AppLoadingState(label: 'Loading progress...')
              : CollapsingNavScrollListener(
                  child: RefreshIndicator(
                  color: theme.accent,
                  backgroundColor: theme.surface,
                  onRefresh: _loadData,
                  child: _habits.isEmpty && _weekFocusMinutes == 0
                      ? ListView(
                          physics: const AlwaysScrollableScrollPhysics(),
                          children: [
                            AppEmptyState(
                              icon: Icons.bar_chart_outlined,
                              message:
                                  'Complete habits or focus sessions to see your progress.',
                              actionLabel: 'Refresh',
                              onAction: _loadData,
                            ),
                          ],
                        )
                      : ListView(
                          physics: const AlwaysScrollableScrollPhysics(),
                          padding: const EdgeInsets.fromLTRB(
                            AppSpacing.pagePadding,
                            8,
                            AppSpacing.pagePadding,
                            104,
                          ),
                          children: [
                            Text('Progress overview', style: theme.overline),
                            const SizedBox(height: 6),
                            GradientHeading(
                              prefix: 'Your ',
                              highlighted: 'Progress',
                              style: theme.display,
                              baseColor: theme.text,
                            ),
                            const SizedBox(height: 16),

                            // Segmented toggle: Heatmap / Stats
                            Row(
                              children: [
                                _buildTabChip(
                                  label: 'Heatmap',
                                  selected: _isHeatmapTab,
                                  onTap: () =>
                                      setState(() => _isHeatmapTab = true),
                                  theme: theme,
                                ),
                                const SizedBox(width: 8),
                                _buildTabChip(
                                  label: 'Stats',
                                  selected: !_isHeatmapTab,
                                  onTap: () =>
                                      setState(() => _isHeatmapTab = false),
                                  theme: theme,
                                ),
                              ],
                            ),
                            const SizedBox(height: AppSpacing.cardGap),

                            // Weekly Review Card
                            Material(
                              color: theme.surface,
                              borderRadius:
                                  BorderRadius.circular(AppSpacing.cardRadius),
                              child: InkWell(
                                borderRadius: BorderRadius.circular(
                                    AppSpacing.cardRadius),
                                onTap: () => Navigator.of(context).push(
                                  MaterialPageRoute(
                                    builder: (_) => const WeeklyReportScreen(),
                                  ),
                                ),
                                child: Padding(
                                  padding: const EdgeInsets.all(
                                      AppSpacing.cardPadding),
                                  child: Row(
                                    children: [
                                      Container(
                                        width: 40,
                                        height: 40,
                                        decoration: BoxDecoration(
                                          color: theme.surfaceHigh,
                                          borderRadius:
                                              BorderRadius.circular(12),
                                        ),
                                        child: Icon(
                                          Icons.insights_outlined,
                                          color: theme.accent,
                                          size: 20,
                                        ),
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              'Weekly review',
                                              style: theme.bodyStrong,
                                            ),
                                            const SizedBox(height: 2),
                                            Text(
                                              'View your weekly summary and top habits',
                                              style: theme.caption,
                                            ),
                                          ],
                                        ),
                                      ),
                                      Icon(
                                        Icons.chevron_right_outlined,
                                        color: theme.textSecondary,
                                        size: 20,
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: AppSpacing.cardGap),

                            if (_isHeatmapTab) ...[
                              // 30-Day Activity Heatmap Card
                              Container(
                                padding: const EdgeInsets.all(
                                    AppSpacing.cardPadding),
                                decoration: theme.cardDecoration,
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceBetween,
                                      children: [
                                        Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text('Activity density',
                                                style: theme.title),
                                            const SizedBox(height: 2),
                                            Text('Last 30 days',
                                                style: theme.caption),
                                          ],
                                        ),
                                        Row(
                                          children: [
                                            Text('Less ', style: theme.caption),
                                            _heatmapLegendBox(0.0, theme),
                                            _heatmapLegendBox(0.35, theme),
                                            _heatmapLegendBox(0.7, theme),
                                            _heatmapLegendBox(1.0, theme),
                                            Text(' More', style: theme.caption),
                                          ],
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 16),
                                    GridView.builder(
                                      shrinkWrap: true,
                                      physics:
                                          const NeverScrollableScrollPhysics(),
                                      gridDelegate:
                                          const SliverGridDelegateWithFixedCrossAxisCount(
                                        crossAxisCount: 6,
                                        crossAxisSpacing: 8,
                                        mainAxisSpacing: 8,
                                        childAspectRatio: 1.15,
                                      ),
                                      itemCount: _density30.length,
                                      itemBuilder: (context, index) {
                                        final val = _density30[index];
                                        Color cellColor;
                                        if (val <= 0.05) {
                                          cellColor = theme.surfaceHigh;
                                        } else if (val <= 0.4) {
                                          cellColor =
                                              theme.accent.withOpacity(0.3);
                                        } else if (val <= 0.75) {
                                          cellColor =
                                              theme.accent.withOpacity(0.65);
                                        } else {
                                          cellColor = theme.accent;
                                        }

                                        return Tooltip(
                                          message:
                                              'Day ${index + 1}: ${(val * 100).toInt()}% completed',
                                          child: Container(
                                            decoration: BoxDecoration(
                                              color: cellColor,
                                              borderRadius:
                                                  BorderRadius.circular(6),
                                            ),
                                          ),
                                        );
                                      },
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: AppSpacing.cardGap),

                              // Today Completion & Streak
                              Row(
                                children: [
                                  Expanded(
                                    child: Container(
                                      padding: const EdgeInsets.all(
                                          AppSpacing.cardPadding),
                                      decoration: theme.cardDecoration,
                                      child: Column(
                                        children: [
                                          Text('Today', style: theme.caption),
                                          const SizedBox(height: 6),
                                          Text(
                                            '$_todayPct%',
                                            style: theme.display.copyWith(
                                                color:
                                                    AppStatsColors.completion),
                                          ),
                                          const SizedBox(height: 4),
                                          Text('Completion',
                                              style: theme.caption),
                                        ],
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: AppSpacing.cardGap),
                                  Expanded(
                                    child: Container(
                                      padding: const EdgeInsets.all(
                                          AppSpacing.cardPadding),
                                      decoration: theme.cardDecoration,
                                      child: Column(
                                        children: [
                                          Text('Current streak',
                                              style: theme.caption),
                                          const SizedBox(height: 6),
                                          Text(
                                            '${_streak}d',
                                            style: theme.display.copyWith(
                                                color: AppStatsColors.streak),
                                          ),
                                          const SizedBox(height: 4),
                                          Text('Days active',
                                              style: theme.caption),
                                        ],
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ] else ...[
                              // Category Breakdown
                              Container(
                                padding: const EdgeInsets.all(
                                    AppSpacing.cardPadding),
                                decoration: theme.cardDecoration,
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text('Category breakdown',
                                        style: theme.title),
                                    const SizedBox(height: 14),
                                    if (_categoryBreakdown.isEmpty)
                                      Text('No categories yet.',
                                          style: theme.caption)
                                    else
                                      ..._categoryBreakdown.entries.map(
                                        (e) => Padding(
                                          padding:
                                              const EdgeInsets.only(bottom: 12),
                                          child: _buildCategoryBar(
                                              e.key, e.value, theme),
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: AppSpacing.cardGap),
                              Container(
                                padding: const EdgeInsets.all(
                                    AppSpacing.cardPadding),
                                decoration: theme.cardDecoration,
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text('7-day consistency',
                                        style: theme.title),
                                    const SizedBox(height: 4),
                                    Text('Average habit completion this week',
                                        style: theme.caption),
                                    const SizedBox(height: 12),
                                    Row(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.baseline,
                                      textBaseline: TextBaseline.alphabetic,
                                      children: [
                                        Text(
                                          '$_consistencyScore',
                                          style: theme.display.copyWith(
                                              color: AppStatsColors.completion),
                                        ),
                                        Text(
                                          ' / 100',
                                          style: theme.title.copyWith(
                                              color: theme.textSecondary),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            ],

                            const SizedBox(height: AppSpacing.cardGap),

                            // Weekly Focus Snapshot
                            Container(
                              padding:
                                  const EdgeInsets.all(AppSpacing.cardPadding),
                              decoration: theme.cardDecoration,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text('Focus time this week',
                                      style: theme.caption),
                                  const SizedBox(height: 6),
                                  Text(
                                    '${focusHours}h ${focusMinsRem}m',
                                    style: theme.display.copyWith(
                                        color: AppStatsColors.focusTime),
                                  ),
                                  const SizedBox(height: 16),
                                  if (_weekDays.isNotEmpty)
                                    SizedBox(
                                      height: 76,
                                      child: Row(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.end,
                                        children: _weekDays
                                            .map((d) => _buildWeekBar(
                                                d.singleLabel,
                                                d.completion,
                                                theme))
                                            .toList(),
                                      ),
                                    ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 32),
                          ],
                        ),
                ),
                ),
        );
      },
    );
  }

  Widget _buildTabChip({
    required String label,
    required bool selected,
    required VoidCallback onTap,
    required AppTheme theme,
  }) {
    return Material(
      color: selected ? theme.accent.withOpacity(0.15) : theme.surface,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
          child: Text(
            label,
            style: theme.bodyStrong.copyWith(
              fontSize: 13.5,
              color: selected ? theme.accent : theme.textSecondary,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildCategoryBar(String name, double pct, AppTheme theme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Flexible(
              child: Text(
                name,
                overflow: TextOverflow.ellipsis,
                style: theme.bodyStrong.copyWith(fontSize: 13.5),
              ),
            ),
            Text('${(pct * 100).toInt()}%', style: theme.caption),
          ],
        ),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: TweenAnimationBuilder<double>(
            tween: Tween<double>(begin: 0, end: pct),
            duration: AppSpacing.animDuration,
            curve: Curves.easeOutCubic,
            builder: (context, value, _) {
              return LinearProgressIndicator(
                value: value,
                minHeight: 7,
                backgroundColor: theme.surfaceHigh,
                valueColor: AlwaysStoppedAnimation<Color>(theme.accent),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildWeekBar(String day, double heightFactor, AppTheme theme) {
    final clamped = heightFactor.clamp(0.0, 1.0);
    return Expanded(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          TweenAnimationBuilder<double>(
            tween: Tween<double>(begin: 0, end: 4 + (44 * clamped)),
            duration: AppSpacing.animDuration,
            curve: Curves.easeOutCubic,
            builder: (context, h, _) {
              return Container(
                width: 18,
                height: h,
                decoration: BoxDecoration(
                  color: clamped > 0
                      ? theme.accent.withOpacity(0.35 + (0.65 * clamped))
                      : theme.surfaceHigh,
                  borderRadius:
                      const BorderRadius.vertical(top: Radius.circular(6)),
                ),
              );
            },
          ),
          const SizedBox(height: 6),
          Text(day, style: theme.caption),
        ],
      ),
    );
  }

  Widget _heatmapLegendBox(double opacity, AppTheme theme) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 2),
      width: 10,
      height: 10,
      decoration: BoxDecoration(
        color: opacity <= 0.05
            ? theme.surfaceHigh
            : theme.accent.withOpacity(opacity),
        borderRadius: BorderRadius.circular(2),
      ),
    );
  }
}
