import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import '../models/habit.dart';
import '../widgets/habit_card.dart';
import '../widgets/add_habit_sheet.dart';
import '../widgets/brand_header.dart';
import '../widgets/confetti_celebration.dart';
import '../services/habit_storage_service.dart';
import '../services/theme_service.dart';
import 'settings_screen.dart';
import 'journal_screen.dart';

class HabitsScreen extends StatefulWidget {
  const HabitsScreen({super.key});

  @override
  State<HabitsScreen> createState() => _HabitsScreenState();
}

class _HabitsScreenState extends State<HabitsScreen> {
  static const _dayNames = ['MON', 'TUE', 'WED', 'THU', 'FRI', 'SAT', 'SUN'];
  static const _monthNames = ['JAN', 'FEB', 'MAR', 'APR', 'MAY', 'JUN', 'JUL', 'AUG', 'SEP', 'OCT', 'NOV', 'DEC'];
  static const _fullDayNames = ['MONDAY', 'TUESDAY', 'WEDNESDAY', 'THURSDAY', 'FRIDAY', 'SATURDAY', 'SUNDAY'];

  List<Habit> _habits = [];
  int _streakDays = 12;
  int _streakFreezes = 2;
  bool _isLoading = true;
  late int _selectedDayIndex;
  late List<Map<String, String>> _weekDays;
  late String _dateLabel;

  @override
  void initState() {
    super.initState();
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

  Future<void> _loadData() async {
    final loadedHabits = await HabitStorageService.loadHabits();
    final refreshedHabits = await HabitStorageService.checkDailyReset(loadedHabits);
    final streak = await HabitStorageService.loadStreak();
    final freezes = await HabitStorageService.loadStreakFreezes();

    if (mounted) {
      setState(() {
        _habits = refreshedHabits;
        _streakDays = streak;
        _streakFreezes = freezes;
        _isLoading = false;
      });
    }
  }

  void _checkAllDoneCelebration() {
    final doneCount = _habits.where((h) => h.done).length;
    if (_habits.isNotEmpty && doneCount == _habits.length) {
      try {
        HapticFeedback.heavyImpact();
      } catch (_) {}
      ConfettiCelebrationDialog.show(context, _streakDays);
    }
  }

  void _toggleHabit(int index) {
    try {
      HapticFeedback.mediumImpact();
    } catch (_) {}
    setState(() {
      final habit = _habits[index];
      final isNowDone = !habit.done;
      _habits[index] = habit.copyWith(
        done: isNowDone,
        progress: isNowDone ? habit.target : 0.0,
      );
    });
    HabitStorageService.saveHabits(_habits);
    _checkAllDoneCelebration();
  }

  void _incrementHabit(int index) {
    try {
      HapticFeedback.mediumImpact();
    } catch (_) {}
    setState(() {
      final habit = _habits[index];
      if (habit.done) return;

      final newProgress = habit.progress + 1;
      final isDone = newProgress >= habit.target;
      _habits[index] = habit.copyWith(
        progress: isDone ? habit.target : newProgress,
        done: isDone,
      );
    });
    HabitStorageService.saveHabits(_habits);
    _checkAllDoneCelebration();
  }

  void _showStreakFreezeModal() {
    final theme = ThemeService.instance.current;

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        decoration: BoxDecoration(
          color: theme.cardBg,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
          border: Border(top: BorderSide(color: theme.border)),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 22),
        child: SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                  color: theme.textSub.withOpacity(0.3),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 18),
              const Text('🧊', style: TextStyle(fontSize: 40)),
              const SizedBox(height: 10),
              Text(
                'Streak Freeze Shield',
                style: GoogleFonts.epilogue(fontSize: 20, fontWeight: FontWeight.w900, color: theme.text),
              ),
              const SizedBox(height: 6),
              Text(
                'If life gets in the way and you miss a day, an active Streak Freeze automatically preserves your streak without resetting to zero.',
                textAlign: TextAlign.center,
                style: GoogleFonts.manrope(fontSize: 13, color: theme.textSub, height: 1.4),
              ),
              const SizedBox(height: 20),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: theme.surfaceVariant,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('Available Freezes:', style: GoogleFonts.manrope(fontWeight: FontWeight.bold, color: theme.text)),
                    Text('$_streakFreezes Tokens', style: GoogleFonts.epilogue(fontWeight: FontWeight.w900, fontSize: 16, color: const Color(0xFF38BDF8))),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF0EA5E9),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                  onPressed: () => Navigator.pop(ctx),
                  child: Text('KEEP SHIELD ACTIVE', style: GoogleFonts.manrope(fontWeight: FontWeight.w900, fontSize: 13)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _openAddHabitModal() {
    final theme = ThemeService.instance.current;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => AddHabitSheet(
        onHabitCreated: (newHabit) {
          setState(() {
            _habits.add(newHabit);
          });
          HabitStorageService.saveHabits(_habits);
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
            backgroundColor: theme.bg,
            body: Center(
              child: CircularProgressIndicator(color: theme.primary),
            ),
          );
        }

        final completedCount = _habits.where((h) => h.done).length;
        final totalCount = _habits.length;
        final remainingCount = totalCount - completedCount;

        return Scaffold(
          backgroundColor: theme.bg,
          appBar: AppBar(
            title: const BrandHeaderTitle(),
            backgroundColor: Colors.transparent,
            elevation: 0,
            actions: [
              IconButton(
                tooltip: 'Habit Journal',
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
          body: ListView(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
            children: [
              // Date label
              Text(
                _dateLabel,
                style: GoogleFonts.manrope(
                  color: theme.textSub,
                  fontSize: 11,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1.5,
                ),
              ),
              const SizedBox(height: 4),

              // Main Title: Today's Momentum (Epilogue font like Web hf)
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    "Today's",
                    style: GoogleFonts.epilogue(
                      fontSize: 46,
                      fontWeight: FontWeight.w900,
                      height: 1.05,
                      letterSpacing: -1.5,
                      color: theme.text,
                    ),
                  ),
                  Text(
                    "Momentum",
                    style: GoogleFonts.epilogue(
                      fontSize: 46,
                      fontWeight: FontWeight.w900,
                      height: 1.05,
                      letterSpacing: -1.5,
                      color: theme.primary,
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 8),

              // Subtitle
              Text(
                '$remainingCount habits remaining  ·  $_streakDays-day streak 🔥',
                style: GoogleFonts.manrope(
                  color: theme.textSub,
                  fontWeight: FontWeight.w600,
                  fontSize: 13,
                ),
              ),

              const SizedBox(height: 18),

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
                        onTap: () {
                          setState(() => _selectedDayIndex = index);
                        },
                        child: Column(
                          children: [
                            Text(
                              item['day']!,
                              style: GoogleFonts.manrope(
                                fontSize: 9,
                                fontWeight: FontWeight.w900,
                                color: isSelected ? theme.primary : theme.textSub,
                                letterSpacing: 1.0,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Container(
                              width: 38,
                              height: 38,
                              decoration: BoxDecoration(
                                color: isSelected
                                    ? theme.surfaceVariant
                                    : (isPast ? theme.primary : theme.cardBg),
                                shape: BoxShape.circle,
                                border: isSelected
                                    ? Border.all(color: theme.primary, width: 2)
                                    : null,
                              ),
                              alignment: Alignment.center,
                              child: Text(
                                item['num']!,
                                style: GoogleFonts.epilogue(
                                  fontWeight: FontWeight.w900,
                                  fontSize: 13,
                                  color: isSelected
                                      ? theme.primary
                                      : (isPast ? theme.primaryDark : theme.textSub),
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

              const SizedBox(height: 20),

              // 3 Stats Row (Monthly %, Streak, Done)
              Row(
                children: [
                  _buildStatCard('84%', 'Monthly', theme.primary, theme),
                  const SizedBox(width: 10),
                  _buildStatCard('$_streakDays', 'Streak', theme.secondary, theme),
                  const SizedBox(width: 10),
                  _buildStatCard('$completedCount/$totalCount', 'Done', theme.tertiary, theme, isShareable: true),
                ],
              ),

              const SizedBox(height: 20),

              // Quote Card
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                decoration: BoxDecoration(
                  color: theme.cardBg,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: theme.border.withOpacity(0.3)),
                ),
                child: Row(
                  children: [
                    Icon(Icons.format_quote, color: theme.primary, size: 22),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Small habits, big life. One rep at a time.',
                        style: GoogleFonts.manrope(
                          fontStyle: FontStyle.italic,
                          color: theme.textSub,
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 12),

              // Streak Freeze Card
              InkWell(
                onTap: _showStreakFreezeModal,
                borderRadius: BorderRadius.circular(16),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  decoration: BoxDecoration(
                    color: const Color(0xFF0EA5E9).withOpacity(0.12),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: const Color(0xFF0EA5E9).withOpacity(0.3)),
                  ),
                  child: Row(
                    children: [
                      const Text('🧊', style: TextStyle(fontSize: 22)),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '$_streakFreezes STREAK FREEZES ACTIVE',
                              style: GoogleFonts.epilogue(
                                fontSize: 12,
                                fontWeight: FontWeight.w900,
                                letterSpacing: 1.0,
                                color: const Color(0xFF38BDF8),
                              ),
                            ),
                            Text(
                              'Your $_streakDays-day streak is shielded against missed days',
                              style: GoogleFonts.manrope(fontSize: 11, color: theme.textSub),
                            ),
                          ],
                        ),
                      ),
                      Icon(Icons.chevron_right, size: 18, color: theme.textSub),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 14),

              // AI Coach Card (Gemini)
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: theme.cardBg,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: theme.primary.withOpacity(0.2)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.auto_awesome, color: theme.primary, size: 16),
                        const SizedBox(width: 8),
                        Text(
                          'AI COACH · GEMINI',
                          style: GoogleFonts.manrope(
                            color: theme.textSub,
                            fontSize: 10,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 1.5,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Consistency beats intensity. Win the morning routine, win the entire day.',
                      style: GoogleFonts.manrope(
                        color: theme.text,
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                        height: 1.4,
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 24),

              // Habit Cards Section
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'YOUR HABITS',
                    style: GoogleFonts.manrope(
                      color: theme.textSub,
                      fontSize: 11,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 1.5,
                    ),
                  ),
                  Text(
                    '$totalCount TOTAL',
                    style: GoogleFonts.manrope(
                      color: theme.textSub,
                      fontSize: 11,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              ..._habits.asMap().entries.map((entry) {
                final idx = entry.key;
                final habit = entry.value;
                return HabitCard(
                  habit: habit,
                  onToggle: () => _toggleHabit(idx),
                  onIncrement: () => _incrementHabit(idx),
                );
              }),

              const SizedBox(height: 60),
            ],
          ),
          floatingActionButton: FloatingActionButton(
            backgroundColor: theme.primary,
            foregroundColor: theme.primaryDark,
            onPressed: _openAddHabitModal,
            child: const Icon(Icons.add, size: 28),
          ),
        );
      },
    );
  }

  Widget _buildStatCard(String value, String label, Color accentColor, AppTheme theme, {bool isShareable = false}) {
    return Expanded(
      child: GestureDetector(
        onTap: () {
          if (isShareable) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('🎉 Shared your progress: $value ($label) completed!'),
                backgroundColor: theme.primary,
              ),
            );
          }
        },
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
          decoration: BoxDecoration(
            color: theme.cardBg,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: theme.border.withOpacity(0.3)),
          ),
          child: Column(
            children: [
              Text(
                value,
                style: GoogleFonts.epilogue(
                  fontSize: 28,
                  fontWeight: FontWeight.w900,
                  color: accentColor,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                label.toUpperCase(),
                style: GoogleFonts.manrope(
                  fontSize: 10,
                  fontWeight: FontWeight.w900,
                  color: theme.textSub,
                  letterSpacing: 1.0,
                ),
              ),
              if (isShareable) ...[
                const SizedBox(height: 2),
                Text(
                  'SHARE ↗',
                  style: GoogleFonts.manrope(
                    fontSize: 9,
                    fontWeight: FontWeight.w900,
                    color: theme.primary,
                    letterSpacing: 0.8,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
