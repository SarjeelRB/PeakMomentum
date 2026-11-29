import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../services/theme_service.dart';
import 'habits_screen.dart';
import 'progress_screen.dart';
import 'focus_screen.dart';
import 'achievements_screen.dart';
import 'coach_screen.dart';

class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _currentIndex = 0;

  final List<Widget> _screens = const [
    HabitsScreen(),
    ProgressScreen(),
    FocusScreen(),
    AchievementsScreen(),
    CoachScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: ThemeService.instance,
      builder: (context, _) {
        final theme = ThemeService.instance.current;

        return Scaffold(
          backgroundColor: theme.bg,
          body: IndexedStack(
            index: _currentIndex,
            children: _screens,
          ),
          bottomNavigationBar: Container(
            decoration: BoxDecoration(
              color: theme.cardBg,
              borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
              border: Border(
                top: BorderSide(color: theme.border.withOpacity(0.4), width: 1),
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(theme.isDark ? 0.6 : 0.08),
                  blurRadius: 30,
                  offset: const Offset(0, -8),
                ),
              ],
            ),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            child: SafeArea(
              top: false,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _buildNavItem(
                    index: 0,
                    label: 'HABITS',
                    icon: Icon(Icons.calendar_month_outlined, size: 22, color: theme.textSub),
                    activeIcon: Icon(Icons.calendar_month, size: 22, color: theme.navActiveText),
                    theme: theme,
                  ),
                  _buildNavItem(
                    index: 1,
                    label: 'PROGRESS',
                    icon: Icon(Icons.bar_chart_outlined, size: 24, color: theme.textSub),
                    activeIcon: Icon(Icons.bar_chart_rounded, size: 24, color: theme.navActiveText),
                    theme: theme,
                  ),
                  _buildNavItem(
                    index: 2,
                    label: 'FOCUS',
                    icon: Icon(Icons.timer_outlined, size: 22, color: theme.textSub),
                    activeIcon: Icon(Icons.timer, size: 22, color: theme.navActiveText),
                    theme: theme,
                  ),
                  _buildNavItem(
                    index: 3,
                    label: 'ACHIEVE',
                    icon: Icon(Icons.emoji_events_outlined, size: 22, color: theme.textSub),
                    activeIcon: Icon(Icons.emoji_events, size: 22, color: theme.navActiveText),
                    theme: theme,
                  ),
                  _buildNavItem(
                    index: 4,
                    label: 'PEAK AI',
                    icon: Icon(Icons.smart_toy_outlined, size: 22, color: theme.textSub),
                    activeIcon: Icon(Icons.smart_toy, size: 22, color: theme.navActiveText),
                    theme: theme,
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildNavItem({
    required int index,
    required String label,
    required Widget icon,
    required Widget activeIcon,
    required AppTheme theme,
  }) {
    final isSelected = _currentIndex == index;

    return GestureDetector(
      onTap: () => setState(() => _currentIndex = index),
      behavior: HitTestBehavior.opaque,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: EdgeInsets.symmetric(
          horizontal: isSelected ? 16 : 8,
          vertical: 6,
        ),
        decoration: BoxDecoration(
          color: isSelected ? theme.navActiveBg : Colors.transparent,
          borderRadius: BorderRadius.circular(16),
          border: isSelected
              ? Border.all(color: theme.navActiveBorder.withOpacity(0.6), width: 1.2)
              : null,
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: theme.navActiveBorder.withOpacity(0.18),
                    blurRadius: 12,
                    spreadRadius: 1,
                  ),
                ]
              : null,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            isSelected ? activeIcon : icon,
            const SizedBox(height: 3),
            Text(
              label,
              style: GoogleFonts.manrope(
                fontSize: 9.5,
                fontWeight: isSelected ? FontWeight.w900 : FontWeight.w700,
                letterSpacing: 0.8,
                color: isSelected ? theme.navActiveText : theme.textSub,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
