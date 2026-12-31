import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../l10n/app_localizations.dart';
import '../models/habit.dart';
import '../services/coach_service.dart';
import '../services/habit_storage_service.dart';
import '../services/shield_service.dart';
import '../services/theme_service.dart';
import '../widgets/app_states.dart';
import '../widgets/brand_header.dart';
import '../widgets/nav_visibility.dart';
import '../widgets/usage_widgets.dart';
import 'settings_screen.dart';
import 'weekly_report_screen.dart';

class _DensityDay {
  final DateTime date;
  final int completionPct;
  final int done;
  final int total;
  final bool hasRecord;

  const _DensityDay({
    required this.date,
    required this.completionPct,
    required this.done,
    required this.total,
    required this.hasRecord,
  });

  double get fraction => (completionPct / 100.0).clamp(0.0, 1.0);
}

class ProgressScreen extends StatefulWidget {
  const ProgressScreen({super.key});

  @override
  State<ProgressScreen> createState() => _ProgressScreenState();
}

class _ProgressScreenState extends State<ProgressScreen>
    with WidgetsBindingObserver {
  bool _isHeatmapTab = true;
  bool _isLoading = true;

  List<Habit> _habits = [];
  int _streak = 0;
  int _todayPct = 0;
  int _weekFocusMinutes = 0;
  int _consistencyScore = 0;
  List<_DensityDay> _density35 = const [];
  int? _selectedDensityIndex;
  List<({DateTime date, String singleLabel, int minutes})> _weekFocusDays =
      const [];
  Map<String, double> _categoryBreakdown = {};

  String? _dailyBrief;
  bool _briefLoading = false;
  bool _briefIsLocal = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    FocusStorage.focusDataVersion.addListener(_onFocusDataChanged);
    HabitStorageService.habitsDataVersion.addListener(_onHabitsDataChanged);
    _loadData();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    FocusStorage.focusDataVersion.removeListener(_onFocusDataChanged);
    HabitStorageService.habitsDataVersion.removeListener(_onHabitsDataChanged);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && mounted) {
      _loadData();
    }
  }

  void _onFocusDataChanged() {
    if (mounted) _loadData();
  }

  void _onHabitsDataChanged() {
    if (mounted) _loadData();
  }

  Future<void> _loadData() async {
    final habits = await HabitStorageService.loadHabits();
    final streak = await HabitStorageService.recalculateStreak();
    final history = await HabitStorageService.loadHistory();
    final shield = ShieldService.instance;
    final weekly = await WeeklyStats.load(
      blockedAttempts: shield.blockedAttempts,
      minutesSaved: shield.minutesSaved,
    );
    final weekFocusDays = await FocusStorage.loadLast7DaysMinutes();

    final now = DateTime.now();
    final todayDate = DateTime(now.year, now.month, now.day);
    final todayStr = todayDate.toIso8601String().substring(0, 10);
    final todayDone = habits.where((h) => h.done).length;
    final todayPct =
        habits.isEmpty ? 0 : ((todayDone / habits.length) * 100).round();

    final List<_DensityDay> density = [];
    for (int i = 34; i >= 0; i--) {
      final date = todayDate.subtract(Duration(days: i));
      final key = date.toIso8601String().substring(0, 10);
      if (key == todayStr) {
        density.add(_DensityDay(
          date: date,
          completionPct: todayPct,
          done: todayDone,
          total: habits.length,
          hasRecord: habits.isNotEmpty,
        ));
      } else if (history.containsKey(key)) {
        final entry = history[key]!;
        final pct = ((entry['pct'] as num?)?.toInt() ?? 0).clamp(0, 100);
        final done = (entry['done'] as num?)?.toInt() ?? 0;
        final total = (entry['total'] as num?)?.toInt() ?? 0;
        density.add(_DensityDay(
          date: date,
          completionPct: pct,
          done: done,
          total: total,
          hasRecord: true,
        ));
      } else {
        density.add(_DensityDay(
          date: date,
          completionPct: 0,
          done: 0,
          total: 0,
          hasRecord: false,
        ));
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
      _density35 = density;
      _selectedDensityIndex =
          _selectedDensityIndex != null && _selectedDensityIndex! < density.length
              ? _selectedDensityIndex
              : density.length - 1;
      _weekFocusDays = weekFocusDays;
      _categoryBreakdown = breakdown;
      _isLoading = false;
    });

    await _loadDailyBrief();
  }

  Future<void> _loadDailyBrief({bool forceRefresh = false}) async {
    final today = DateTime.now().toIso8601String().substring(0, 10);
    final prefs = await SharedPreferences.getInstance();
    if (!forceRefresh && prefs.getString('pm_daily_brief_date') == today) {
      final cached = prefs.getString('pm_daily_brief_text');
      if (cached != null && cached.isNotEmpty) {
        if (mounted) {
          setState(() {
            _dailyBrief = cached;
            _briefIsLocal = false;
            _briefLoading = false;
          });
        }
        return;
      }
    }

    final ctx = await CoachContext.fromStorage();
    if (_dailyBrief == null && mounted) {
      setState(() {
        _dailyBrief = CoachService.buildLocalDailyBrief(ctx);
        _briefIsLocal = true;
        _briefLoading = true;
      });
    } else if (mounted) {
      setState(() {
        _briefLoading = true;
      });
    }

    try {
      final reply = await CoachService.sendMessage(
        'Give me a punchy 1-2 sentence daily brief based on my habits, streak, and time of day.',
        const [],
        ctx,
      );
      await prefs.setString('pm_daily_brief_date', today);
      await prefs.setString('pm_daily_brief_text', reply);
      if (!mounted) return;
      setState(() {
        _dailyBrief = reply;
        _briefIsLocal = false;
        _briefLoading = false;
      });
    } catch (_) {
      final localBrief = CoachService.buildLocalDailyBrief(ctx);
      if (!mounted) return;
      setState(() {
        _dailyBrief = localBrief;
        _briefIsLocal = true;
        _briefLoading = false;
      });
    }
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
                            Text(
                              AppLocalizations.of(context).progressOverview,
                              style: theme.overline,
                            ),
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
                                  label: AppLocalizations.of(context).heatmap,
                                  selected: _isHeatmapTab,
                                  onTap: () =>
                                      setState(() => _isHeatmapTab = true),
                                  theme: theme,
                                ),
                                const SizedBox(width: 8),
                                _buildTabChip(
                                  label: AppLocalizations.of(context).stats,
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
                              // 35-Day Activity Density Card
                              _buildActivityDensityCard(theme),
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
                                            style: theme.display
                                                .copyWith(color: theme.accent),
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
                                            style: theme.display
                                                .copyWith(color: theme.accent),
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
                                          style: theme.display
                                              .copyWith(color: theme.accent),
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

                            const SizedBox(height: 20),

                            // Progress Snapshot — Weekly Focus Time + 7-day bar chart
                            Text('THIS WEEK', style: theme.overline),
                            const SizedBox(height: 4),
                            GradientHeading(
                              prefix: 'Progress ',
                              highlighted: 'Snapshot',
                              style: theme.title.copyWith(fontSize: 22),
                              baseColor: theme.text,
                            ),
                            const SizedBox(height: 10),
                            Container(
                              padding:
                                  const EdgeInsets.all(AppSpacing.cardPadding),
                              decoration: theme.cardDecoration,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Expanded(
                                        child: _snapshotStatTile(
                                          'HABITS TODAY',
                                          '${_habits.where((h) => h.done).length}/${_habits.length}',
                                          theme.accent,
                                          theme,
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: _snapshotStatTile(
                                          'STREAK',
                                          '${_streak}d',
                                          theme.accent,
                                          theme,
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: _snapshotStatTile(
                                          'WEEK AVG',
                                          '$_consistencyScore%',
                                          theme.accent,
                                          theme,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 16),
                                  Text('TOTAL FOCUS TIME THIS WEEK',
                                      style: theme.overline),
                                  const SizedBox(height: 6),
                                  Text(
                                    '${focusHours}h ${focusMinsRem}m',
                                    style: theme.display
                                        .copyWith(color: theme.accent),
                                  ),
                                  const SizedBox(height: 16),
                                  if (_weekFocusDays.isNotEmpty)
                                    _buildFocusWeekChart(theme),
                                ],
                              ),
                            ),

                            const SizedBox(height: AppSpacing.cardGap),

                            // Daily brief (last section on Progress page)
                            _buildDailyBriefCard(theme),
                            const SizedBox(height: 24),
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

  Widget _buildActivityDensityCard(AppTheme theme) {
    const weekdayHeaders = ['MON', 'TUE', 'WED', 'THU', 'FRI', 'SAT', 'SUN'];
    final headers = _density35.length >= 7
        ? List.generate(
            7, (i) => weekdayHeaders[_density35[i].date.weekday - 1])
        : weekdayHeaders;
    final selectedIdx = _selectedDensityIndex;
    final selectedDay =
        selectedIdx != null && selectedIdx >= 0 && selectedIdx < _density35.length
            ? _density35[selectedIdx]
            : null;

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
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(AppLocalizations.of(context).activityDensity,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.title),
                    const SizedBox(height: 2),
                    Text(AppLocalizations.of(context).last35Days,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.caption),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text('Less ', style: theme.caption.copyWith(fontSize: 10)),
                  _heatmapLegendBox(0.0, theme),
                  _heatmapLegendBox(0.35, theme),
                  _heatmapLegendBox(0.7, theme),
                  _heatmapLegendBox(1.0, theme),
                  Text(' More', style: theme.caption.copyWith(fontSize: 10)),
                ],
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: headers
                .map(
                  (label) => Expanded(
                    child: Text(
                      label,
                      textAlign: TextAlign.center,
                      style: theme.overline.copyWith(fontSize: 9),
                    ),
                  ),
                )
                .toList(),
          ),
          const SizedBox(height: 8),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 7,
              crossAxisSpacing: 6,
              mainAxisSpacing: 6,
              childAspectRatio: 1.0,
            ),
            itemCount: _density35.length,
            itemBuilder: (context, index) {
              final day = _density35[index];
              final val = day.fraction;
              final isSelected = index == selectedIdx;
              Color cellColor;
              if (!day.hasRecord || val <= 0.0) {
                cellColor = theme.surfaceHigh;
              } else if (val <= 0.4) {
                cellColor = theme.accent.withOpacity(0.3);
              } else if (val <= 0.75) {
                cellColor = theme.accent.withOpacity(0.65);
              } else {
                cellColor = theme.accent;
              }

              return InkWell(
                key: ValueKey('density_cell_${formatUsageDateKey(day.date)}'),
                borderRadius: BorderRadius.circular(6),
                onTap: () => setState(() => _selectedDensityIndex = index),
                child: Container(
                  decoration: BoxDecoration(
                    color: cellColor,
                    borderRadius: BorderRadius.circular(6),
                    border: isSelected
                        ? Border.all(color: theme.text, width: 1.8)
                        : null,
                  ),
                ),
              );
            },
          ),
          const SizedBox(height: 12),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
            decoration: theme.highCardDecoration,
            child: selectedDay == null
                ? Text('Tap a day box to inspect completion.',
                    style: theme.caption)
                : Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        formatUsageDayLabel(selectedDay.date),
                        style: theme.bodyStrong.copyWith(fontSize: 13),
                      ),
                      Text(
                        selectedDay.hasRecord
                            ? (selectedDay.total > 0
                                ? '${selectedDay.completionPct}% (${selectedDay.done}/${selectedDay.total})'
                                : '${selectedDay.completionPct}% completed')
                            : '0% · No data',
                        style: theme.caption.copyWith(
                          color: selectedDay.hasRecord &&
                                  selectedDay.completionPct > 0
                              ? theme.accent
                              : theme.textSecondary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
          ),
        ],
      ),
    );
  }

  Widget _snapshotStatTile(
    String label,
    String value,
    Color color,
    AppTheme theme,
  ) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
      decoration: BoxDecoration(
        color: theme.surfaceHigh,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: theme.hairline),
      ),
      child: Column(
        children: [
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              value,
              style: theme.title.copyWith(
                fontSize: 18,
                color: color,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
          const SizedBox(height: 2),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              label,
              style: theme.overline.copyWith(fontSize: 9.5),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFocusWeekChart(AppTheme theme) {
    final maxMins = _weekFocusDays
        .map((d) => d.minutes)
        .fold<int>(0, (prev, m) => m > prev ? m : prev)
        .clamp(1, 1440);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          height: 100,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: _weekFocusDays
                .map((d) => _buildWeekBar(
                      d.singleLabel,
                      d.minutes / maxMins,
                      d.minutes,
                      theme,
                    ))
                .toList(),
          ),
        ),
        if (_weekFocusMinutes == 0) ...[
          const SizedBox(height: 10),
          Text(
            'Complete a focus timer session on the Focus page to fill this chart.',
            style: theme.caption.copyWith(fontSize: 11.5),
          ),
        ],
      ],
    );
  }

  Widget _buildWeekBar(
      String day, double heightFactor, int minutes, AppTheme theme) {
    final clamped = heightFactor.clamp(0.0, 1.0);
    return Expanded(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              minutes > 0 ? formatScreenTimeMinutes(minutes) : '',
              style: theme.caption.copyWith(fontSize: 9.5),
            ),
          ),
          const SizedBox(height: 4),
          TweenAnimationBuilder<double>(
            tween: Tween<double>(begin: 0, end: minutes > 0 ? 6 + (42 * clamped) : 6),
            duration: AppSpacing.animDuration,
            curve: Curves.easeOutCubic,
            builder: (context, h, _) {
              return Container(
                width: 18,
                height: h,
                decoration: BoxDecoration(
                  color: minutes > 0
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

  Widget _buildDailyBriefCard(AppTheme theme) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.cardPadding),
      decoration: BoxDecoration(
        color: theme.surface,
        borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
        border: Border.all(color: theme.accent.withOpacity(0.22)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.auto_awesome_outlined,
                  color: theme.accent, size: 18),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Daily brief',
                  style: theme.bodyStrong,
                ),
              ),
              IconButton(
                tooltip: 'Refresh brief',
                onPressed: _briefLoading
                    ? null
                    : () => _loadDailyBrief(forceRefresh: true),
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                icon: _briefLoading
                    ? SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: theme.accent,
                        ),
                      )
                    : Icon(
                        Icons.refresh_rounded,
                        size: 18,
                        color: theme.textSecondary,
                      ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          if (_briefLoading && (_dailyBrief == null || _dailyBrief!.isEmpty))
            Row(
              children: [
                SizedBox(
                  width: 14,
                  height: 14,
                  child: CircularProgressIndicator(
                      strokeWidth: 2, color: theme.accent),
                ),
                const SizedBox(width: 8),
                Text(
                  'Loading your daily brief...',
                  style: theme.caption,
                ),
              ],
            )
          else ...[
            Text(
              _dailyBrief ?? '',
              style: theme.body.copyWith(fontSize: 13.5, height: 1.5),
            ),
            if (_briefIsLocal) ...[
              const SizedBox(height: 6),
              Text(
                'On-device brief · AI server not connected',
                style: theme.caption.copyWith(
                  fontSize: 11,
                  color: theme.textSecondary,
                ),
              ),
            ],
          ],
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
