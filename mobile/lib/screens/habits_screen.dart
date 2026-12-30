import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../l10n/app_localizations.dart';
import '../models/habit.dart';
import '../widgets/habit_card.dart';
import '../widgets/nav_visibility.dart';
import '../widgets/add_habit_sheet.dart';
import '../widgets/app_states.dart';
import '../widgets/brand_header.dart';
import '../widgets/confetti_celebration.dart';
import '../widgets/voice_command_handler.dart';
import '../services/app_settings_service.dart';
import '../services/coach_service.dart';
import '../services/family_service.dart';
import '../services/habit_detector.dart';
import '../services/habit_storage_service.dart';
import '../services/shield_service.dart';
import '../services/sync_service.dart';
import '../services/theme_service.dart';
import 'settings_screen.dart';
import 'journal_screen.dart';

class HabitsScreen extends StatefulWidget {
  const HabitsScreen({super.key});

  @override
  State<HabitsScreen> createState() => _HabitsScreenState();
}

class _HabitsScreenState extends State<HabitsScreen>
    with WidgetsBindingObserver {
  static const _dayNames = ['MON', 'TUE', 'WED', 'THU', 'FRI', 'SAT', 'SUN'];
  static const _monthNames = ['JAN', 'FEB', 'MAR', 'APR', 'MAY', 'JUN', 'JUL', 'AUG', 'SEP', 'OCT', 'NOV', 'DEC'];
  static const _fullDayNames = ['MONDAY', 'TUESDAY', 'WEDNESDAY', 'THURSDAY', 'FRIDAY', 'SATURDAY', 'SUNDAY'];

  List<Habit> _habits = [];
  int _streakDays = 0;
  int _streakFreezes = 2;
  int _monthlyPct = 0;
  bool _isLoading = true;
  String? _dailyBrief;
  bool _briefLoading = false;
  bool _briefIsLocal = false;
  late int _selectedDayIndex;
  late List<Map<String, String>> _weekDays;
  late String _dateLabel;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    final now = DateTime.now();
    _selectedDayIndex = now.weekday - 1;
    _dateLabel = '${_fullDayNames[now.weekday - 1]}, ${_monthNames[now.month - 1]} ${now.day}';

    final monday = now.subtract(Duration(days: now.weekday - 1));
    _weekDays = List.generate(7, (i) {
      final d = monday.add(Duration(days: i));
      return {
        'day': _dayNames[i],
        'num': '${d.day}',
      };
    });

    _loadData();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _refreshOnResume();
    }
  }

  Future<void> _refreshOnResume() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.reload();
    } catch (_) {}
    if (!mounted) return;
    await _loadData();
  }

  Future<void> _loadData() async {
    bool nativeDirty = false;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.reload();
      nativeDirty = prefs.getBool('pm_habits_dirty_from_native') == true;
      if (nativeDirty) {
        await prefs.remove('pm_habits_dirty_from_native');
      }
    } catch (_) {}

    final List<Habit> loadedHabits;
    if (nativeDirty) {
      loadedHabits = await HabitStorageService.loadHabits();
      await SyncService.pushHabits(loadedHabits);
      FamilyService.instance.syncTodayForActiveLinks();
    } else {
      loadedHabits =
          await SyncService.pullHabits() ?? await HabitStorageService.loadHabits();
    }
    final resetHabits = await HabitStorageService.checkDailyReset(loadedHabits);
    final migration = await HabitStorageService.migrateUnitsIfNeeded(resetHabits);
    final refreshedHabits = migration.habits;
    if (migration.changed) {
      SyncService.pushHabits(refreshedHabits);
    }
    final streak = await HabitStorageService.recalculateStreak();
    final freezes = await HabitStorageService.loadStreakFreezes();
    final history = await HabitStorageService.loadHistory();

    int sumPct = 0;
    int countedDays = 0;
    for (final entry in history.values) {
      final pct = (entry['pct'] as num?)?.toInt();
      if (pct != null) {
        sumPct += pct;
        countedDays++;
      }
    }
    if (refreshedHabits.isNotEmpty) {
      final doneToday = refreshedHabits.where((h) => h.done).length;
      sumPct += ((doneToday / refreshedHabits.length) * 100).round();
      countedDays++;
    }
    final monthlyPct = countedDays > 0 ? (sumPct / countedDays).round() : 0;

    if (mounted) {
      setState(() {
        _habits = List<Habit>.from(refreshedHabits);
        _streakDays = streak;
        _streakFreezes = freezes;
        _monthlyPct = monthlyPct;
        _isLoading = false;
      });
      _loadDailyBrief();
    }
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

  void _checkAllDoneCelebration() {
    final doneCount = _habits.where((h) => h.done).length;
    if (_habits.isNotEmpty && doneCount == _habits.length) {
      AppSettingsService.instance.heavyImpact();
      ConfettiCelebrationDialog.show(context, _streakDays);
    }
  }

  Future<void> _maybeRewardTaskUnlock(Habit habit) async {
    final pendingName = ShieldService.instance.pendingUnlockAppName;
    if (pendingName == null || pendingName.isEmpty) return;
    final granted =
        await ShieldService.instance.grantTaskUnlockForHabit('${habit.id}');
    if (granted && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            '"${habit.name}" done! +10 min unlocked for $pendingName.',
          ),
        ),
      );
    }
  }

  void _toggleHabit(int index) {
    AppSettingsService.instance.lightImpact();
    late Habit updated;
    bool becameDone = false;
    setState(() {
      final habit = _habits[index];
      final isNowDone = !habit.done;
      becameDone = isNowDone;
      updated = habit.copyWith(
        done: isNowDone,
        progress: isNowDone ? habit.target : 0.0,
      );
      _habits[index] = updated;
    });
    SyncService.pushHabits(_habits);
    FamilyService.instance.syncTodayForActiveLinks();
    _checkAllDoneCelebration();
    if (becameDone) {
      _maybeRewardTaskUnlock(updated);
    }
  }

  void _incrementHabit(int index) {
    AppSettingsService.instance.lightImpact();
    Habit? updated;
    bool becameDone = false;
    setState(() {
      final habit = _habits[index];
      if (habit.done) return;

      final step = HabitDetector.stepForUnit(habit.unit);
      final newProgress = ((habit.progress + step) * 100).round() / 100.0;
      final isDone = newProgress >= habit.target;
      becameDone = isDone;
      updated = habit.copyWith(
        progress: isDone ? habit.target : newProgress,
        done: isDone,
      );
      _habits[index] = updated!;
    });
    SyncService.pushHabits(_habits);
    FamilyService.instance.syncTodayForActiveLinks();
    _checkAllDoneCelebration();
    if (becameDone && updated != null) {
      _maybeRewardTaskUnlock(updated!);
    }
  }

  Future<void> _confirmDeleteHabit(int index) async {
    final theme = ThemeService.instance.current;
    final habit = _habits[index];
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: theme.cardBg,
        title: Text(
          'Delete this habit?',
          style: theme.title,
        ),
        content: Text(
          '"${habit.name}" will be removed from your habit list.',
          style: theme.body.copyWith(color: theme.textSecondary),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text('Cancel',
                style: theme.body.copyWith(color: theme.textSecondary)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: theme.danger,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    setState(() {
      _habits.removeAt(index);
    });
    SyncService.pushHabits(_habits);
    FamilyService.instance.syncTodayForActiveLinks();
  }

  void _showStreakFreezeModal() {
    final theme = ThemeService.instance.current;

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        decoration: BoxDecoration(
          color: theme.surface,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
        child: SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                  color: theme.hairline,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 18),
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: theme.surfaceHigh,
                  shape: BoxShape.circle,
                ),
                child: Icon(Icons.ac_unit_outlined, size: 26, color: theme.accent),
              ),
              const SizedBox(height: 12),
              Text(
                'Streak Freeze Shield',
                style: theme.title,
              ),
              const SizedBox(height: 6),
              Text(
                'If life gets in the way and you miss a day, an active Streak Freeze automatically preserves your streak without resetting to zero.',
                textAlign: TextAlign.center,
                style: theme.body.copyWith(color: theme.textSecondary, fontSize: 13.5),
              ),
              const SizedBox(height: 18),
              Container(
                padding: const EdgeInsets.all(AppSpacing.cardPadding),
                decoration: theme.highCardDecoration,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('Available freezes', style: theme.bodyStrong),
                    Text('$_streakFreezes', style: theme.title.copyWith(color: theme.accent)),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: const Text('Keep shield active'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _openAddHabitModal({
    String? initialName,
    String? initialEmoji,
    String? initialCategory,
    String? initialGoal,
  }) {
    final theme = ThemeService.instance.current;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => AddHabitSheet(
        initialName: initialName,
        initialEmoji: initialEmoji,
        initialCategory: initialCategory,
        initialGoal: initialGoal,
        onHabitCreated: (newHabit) {
          setState(() {
            _habits.add(newHabit);
          });
          SyncService.pushHabits(_habits);
          FamilyService.instance.syncTodayForActiveLinks();
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('⚡ Added "${newHabit.name}"!'),
              backgroundColor: theme.primary,
              behavior: SnackBarBehavior.floating,
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: ThemeService.instance,
      builder: (context, _) {
        final theme = ThemeService.instance.current;

        if (_isLoading) {
          return Scaffold(
            backgroundColor: theme.background,
            appBar: AppBar(title: const BrandHeaderTitle()),
            body: const AppLoadingState(label: 'Loading your habits...'),
          );
        }

        final completedCount = _habits.where((h) => h.done).length;
        final totalCount = _habits.length;
        final remainingCount = totalCount - completedCount;

        return Scaffold(
          backgroundColor: theme.background,
          appBar: AppBar(
            title: const BrandHeaderTitle(),
            actions: [
              IconButton(
                tooltip: AppLocalizations.of(context).voiceCommand,
                icon: Icon(Icons.mic_none_rounded, color: theme.accent, size: 22),
                onPressed: () => triggerVoiceCommandFlow(
                  context,
                  onHabitsUpdated: _loadData,
                ),
              ),
              IconButton(
                tooltip: AppLocalizations.of(context).habitJournal,
                icon: Icon(Icons.menu_book_outlined, color: theme.text, size: 22),
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const JournalScreen()),
                  );
                },
              ),
              BrandPmAvatarButton(
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const SettingsScreen()),
                  );
                },
              ),
            ],
          ),
          body: CollapsingNavScrollListener(
            child: RefreshIndicator(
              color: theme.accent,
              backgroundColor: theme.surface,
              onRefresh: _loadData,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.pagePadding,
                  8,
                  AppSpacing.pagePadding,
                  168,
                ),
              children: [
                Text(
                  _dateLabel,
                  style: theme.overline,
                ),
                const SizedBox(height: 6),
                GradientHeading(
                  prefix: "Today's ",
                  highlighted: 'Momentum',
                  style: theme.display,
                  baseColor: theme.text,
                ),
                const SizedBox(height: 6),
                Text(
                  '$remainingCount habits remaining · $_streakDays-day streak',
                  style: theme.caption.copyWith(fontSize: 13),
                ),
                const SizedBox(height: 16),

                // Horizontal Week Strip (Mon - Sun)
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: _weekDays.asMap().entries.map((entry) {
                      final index = entry.key;
                      final item = entry.value;
                      final isSelected = index == _selectedDayIndex;
                      final isPast = index < _selectedDayIndex;

                      return Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: GestureDetector(
                          onTap: () => setState(() => _selectedDayIndex = index),
                          child: Column(
                            children: [
                              Text(
                                item['day']!,
                                style: theme.caption.copyWith(
                                  fontSize: 11,
                                  color: isSelected
                                      ? theme.accent
                                      : theme.textSecondary,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Container(
                                width: 38,
                                height: 38,
                                decoration: BoxDecoration(
                                  color: isSelected
                                      ? theme.accent.withOpacity(0.15)
                                      : (isPast
                                          ? theme.surfaceHigh
                                          : theme.surface),
                                  shape: BoxShape.circle,
                                ),
                                alignment: Alignment.center,
                                child: Text(
                                  item['num']!,
                                  style: theme.bodyStrong.copyWith(
                                    fontSize: 13,
                                    color: isSelected
                                        ? theme.accent
                                        : (isPast
                                            ? theme.text
                                            : theme.textSecondary),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ),

                const SizedBox(height: 16),

                // 3 Stats Row (Monthly %, Streak, Done)
                Row(
                  children: [
                    _buildStatCard('$_monthlyPct%', 'Monthly', theme,
                        valueColor: theme.accent),
                    const SizedBox(width: AppSpacing.cardGap),
                    _buildStatCard('$_streakDays', 'Streak', theme,
                        valueColor: theme.accent),
                    const SizedBox(width: AppSpacing.cardGap),
                    _buildStatCard('$completedCount/$totalCount', 'Done', theme,
                        valueColor: theme.accent),
                  ],
                ),

                const SizedBox(height: AppSpacing.cardGap),

                // Streak Freeze Card
                if (_streakFreezes > 0 && _streakDays > 0) ...[
                  Material(
                    color: theme.surface,
                    borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
                    child: InkWell(
                      onTap: _showStreakFreezeModal,
                      borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
                      child: Padding(
                        padding: const EdgeInsets.all(AppSpacing.cardPadding),
                        child: Row(
                          children: [
                            Container(
                              width: 38,
                              height: 38,
                              decoration: BoxDecoration(
                                color: theme.surfaceHigh,
                                shape: BoxShape.circle,
                              ),
                              child: Icon(Icons.ac_unit_outlined,
                                  size: 20, color: theme.textSecondary),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    '$_streakFreezes Streak freezes active',
                                    style: theme.bodyStrong,
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    'Your $_streakDays-day streak is shielded against missed days',
                                    style: theme.caption,
                                  ),
                                ],
                              ),
                            ),
                            Icon(Icons.chevron_right_outlined,
                                size: 20, color: theme.textSecondary),
                          ],
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: AppSpacing.cardGap),
                ],

                // AI Coach Card (Gemini)
                Container(
                  padding: const EdgeInsets.all(AppSpacing.cardPadding),
                  decoration: theme.cardDecoration,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(Icons.auto_awesome_outlined,
                              color: theme.textSecondary, size: 18),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Daily brief',
                              style: theme.bodyStrong,
                            ),
                          ),
                          IconButton(
                            icon: Icon(Icons.refresh_outlined,
                                size: 18, color: theme.textSecondary),
                            padding: EdgeInsets.zero,
                            constraints: const BoxConstraints(),
                            onPressed: _briefLoading
                                ? null
                                : () => _loadDailyBrief(forceRefresh: true),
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
                          style: theme.body.copyWith(fontSize: 14),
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
                ),

                const SizedBox(height: 20),

                // Habit Cards Section
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: GradientHeading(
                          prefix: 'Your ',
                          highlighted: 'habits',
                          style: theme.title,
                          baseColor: theme.text,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      '$totalCount total',
                      style: theme.caption,
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.cardGap),

                if (_habits.isEmpty)
                  _buildEmptyHabitsState(theme)
                else ...[
                  ..._habits.asMap().entries.map((entry) {
                    final idx = entry.key;
                    final habit = entry.value;
                    return HabitCard(
                      habit: habit,
                      onToggle: () => _toggleHabit(idx),
                      onIncrement: () => _incrementHabit(idx),
                      onDelete: () => _confirmDeleteHabit(idx),
                    );
                  }),
                  _buildHabitsFooter(theme),
                ],
              ],
            ),
          ),
          ),
          floatingActionButton: ValueListenableBuilder<bool>(
            valueListenable: NavVisibilityController.navVisible,
            builder: (context, visible, child) {
              final animEnabled = ThemeService.instance.animationsEnabled;
              final duration = animEnabled
                  ? const Duration(milliseconds: 350)
                  : Duration.zero;
              return Padding(
                padding: const EdgeInsets.only(bottom: 72),
                child: IgnorePointer(
                  ignoring: !visible,
                  child: AnimatedSlide(
                    offset: visible ? Offset.zero : const Offset(0, 1.8),
                    duration: duration,
                    curve: Curves.ease,
                    child: AnimatedOpacity(
                      opacity: visible ? 1.0 : 0.0,
                      duration: duration,
                      curve: Curves.ease,
                      child: child,
                    ),
                  ),
                ),
              );
            },
            child: FloatingActionButton(
              backgroundColor: theme.accent,
              foregroundColor: theme.onAccent,
              elevation: 0,
              onPressed: _openAddHabitModal,
              child: const Icon(Icons.add_outlined, size: 26),
            ),
          ),
        );
      },
    );
  }

  static const List<_HabitSuggestion> _habitSuggestions = [
    _HabitSuggestion(
      name: 'Drink water',
      emoji: '💧',
      category: 'Wellness',
      goal: '8 glasses',
    ),
    _HabitSuggestion(
      name: 'Read 10 pages',
      emoji: '📖',
      category: 'Mindset',
      goal: '10 pages',
    ),
    _HabitSuggestion(
      name: 'Walk 20 min',
      emoji: '🏃',
      category: 'Fitness',
      goal: '20 min',
    ),
    _HabitSuggestion(
      name: 'Meditate 5 min',
      emoji: '🧘',
      category: 'Mindfulness',
      goal: '5 min',
    ),
  ];

  Widget _buildSuggestionChip(_HabitSuggestion suggestion, AppTheme theme) {
    return Material(
      color: theme.surfaceHigh,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: () => _openAddHabitModal(
          initialName: suggestion.name,
          initialEmoji: suggestion.emoji,
          initialCategory: suggestion.category,
          initialGoal: suggestion.goal,
        ),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: theme.hairline),
          ),
          child: Text(
            '${suggestion.emoji} ${suggestion.name}',
            style: theme.caption.copyWith(
              color: theme.text,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyHabitsState(AppTheme theme) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      decoration: theme.cardDecoration,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: theme.accent.withOpacity(0.12),
              shape: BoxShape.circle,
              border: Border.all(
                color: theme.accent.withOpacity(0.6),
                width: 1.5,
              ),
            ),
            child: Icon(
              Icons.check_circle_outline,
              size: 26,
              color: theme.accent,
            ),
          ),
          const SizedBox(height: 14),
          GradientHeading(
            prefix: 'No ',
            highlighted: 'habits yet',
            style: theme.title,
            baseColor: theme.text,
          ),
          const SizedBox(height: 6),
          Text(
            'Small steps build momentum.',
            textAlign: TextAlign.center,
            style: theme.body.copyWith(
              color: theme.textSecondary,
              fontSize: 13.5,
            ),
          ),
          const SizedBox(height: 16),
          ElevatedButton(
            onPressed: _openAddHabitModal,
            style: ElevatedButton.styleFrom(
              backgroundColor: theme.accent,
              foregroundColor: theme.onAccent,
            ),
            child: const Text('Add your first habit'),
          ),
          const SizedBox(height: 16),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 8,
            runSpacing: 8,
            children: _habitSuggestions
                .map((s) => _buildSuggestionChip(s, theme))
                .toList(),
          ),
        ],
      ),
    );
  }

  Widget _buildHabitsFooter(AppTheme theme) {
    final existingNames =
        _habits.map((h) => h.name.trim().toLowerCase()).toSet();
    final availableSuggestions = _habitSuggestions
        .where((s) => !existingNames.contains(s.name.toLowerCase()))
        .toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        CustomPaint(
          painter: _DashedRoundedRectPainter(
            color: theme.textSecondary.withOpacity(0.35),
            radius: AppSpacing.cardRadius,
          ),
          child: Material(
            color: Colors.transparent,
            borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
            child: InkWell(
              onTap: _openAddHabitModal,
              borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.cardPadding,
                  vertical: 16,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.add_circle_outline,
                      size: 20,
                      color: theme.accent,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'Add a new habit',
                      style: theme.bodyStrong.copyWith(color: theme.text),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        if (availableSuggestions.isNotEmpty) ...[
          const SizedBox(height: 16),
          Text(
            'Suggested for you',
            style: theme.caption,
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: availableSuggestions
                .map((s) => _buildSuggestionChip(s, theme))
                .toList(),
          ),
        ],
        const SizedBox(height: 16),
        Center(
          child: Text(
            'Small steps. Every day.',
            style: theme.caption,
          ),
        ),
      ],
    );
  }

  Widget _buildStatCard(String value, String label, AppTheme theme,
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
                value,
                style: theme.display.copyWith(
                  color: valueColor,
                ),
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

class _HabitSuggestion {
  final String name;
  final String emoji;
  final String category;
  final String goal;

  const _HabitSuggestion({
    required this.name,
    required this.emoji,
    required this.category,
    required this.goal,
  });
}

class _DashedRoundedRectPainter extends CustomPainter {
  final Color color;
  final double radius;

  const _DashedRoundedRectPainter({
    required this.color,
    required this.radius,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final rrect = RRect.fromRectAndRadius(
      Offset.zero & size,
      Radius.circular(radius),
    );
    final path = Path()..addRRect(rrect);
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;

    const dashLength = 6.0;
    const gapLength = 4.0;

    for (final metric in path.computeMetrics()) {
      double distance = 0.0;
      while (distance < metric.length) {
        final next = (distance + dashLength).clamp(0.0, metric.length);
        canvas.drawPath(metric.extractPath(distance, next), paint);
        distance += dashLength + gapLength;
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DashedRoundedRectPainter oldDelegate) =>
      oldDelegate.color != color || oldDelegate.radius != radius;
}
