import 'package:flutter/material.dart';
import '../services/family_service.dart';
import '../services/notification_service.dart';
import '../services/theme_service.dart';
import 'habits_screen.dart';
import 'progress_screen.dart';
import 'focus_screen.dart';
import 'achievements_screen.dart';
import 'coach_screen.dart';
import 'family_screen.dart';

class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> with WidgetsBindingObserver {
  int _currentIndex = 0;

  final List<Widget> _screens = const [
    HabitsScreen(),
    ProgressScreen(),
    FocusScreen(),
    AchievementsScreen(),
    CoachScreen(),
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    FamilyService.instance.onAppResumed();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        NotificationService.instance.onAuthenticatedShellReady(context);
      }
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      FamilyService.instance.onAppResumed();
      NotificationService.instance.rescheduleAll();
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: Listenable.merge([ThemeService.instance, FamilyService.instance]),
      builder: (context, _) {
        final theme = ThemeService.instance.current;
        final isChildLinked = FamilyService.instance.isChildLinked;

        return Scaffold(
          backgroundColor: theme.background,
          body: Column(
            children: [
              if (isChildLinked)
                Material(
                  color: theme.surface,
                  child: SafeArea(
                    bottom: false,
                    child: InkWell(
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(builder: (_) => const FamilyScreen()),
                      ),
                      child: Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 10),
                        decoration: BoxDecoration(
                          border: Border(
                            bottom: BorderSide(color: theme.hairline),
                          ),
                        ),
                        child: Row(
                          children: [
                            Icon(Icons.verified_user_outlined,
                                size: 16, color: theme.accent),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'Family Link active · Tap to manage permissions',
                                overflow: TextOverflow.ellipsis,
                                style: theme.caption.copyWith(color: theme.text),
                              ),
                            ),
                            Icon(Icons.chevron_right_outlined,
                                size: 18, color: theme.textSecondary),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              Expanded(
                child: IndexedStack(
                  index: _currentIndex,
                  children: _screens,
                ),
              ),
            ],
          ),
          bottomNavigationBar: NavigationBar(
            selectedIndex: _currentIndex,
            onDestinationSelected: (index) =>
                setState(() => _currentIndex = index),
            destinations: const [
              NavigationDestination(
                icon: Icon(Icons.calendar_today_outlined),
                selectedIcon: Icon(Icons.calendar_today),
                label: 'Habits',
              ),
              NavigationDestination(
                icon: Icon(Icons.bar_chart_outlined),
                selectedIcon: Icon(Icons.bar_chart_rounded),
                label: 'Progress',
              ),
              NavigationDestination(
                icon: Icon(Icons.timer_outlined),
                selectedIcon: Icon(Icons.timer),
                label: 'Focus',
              ),
              NavigationDestination(
                icon: Icon(Icons.emoji_events_outlined),
                selectedIcon: Icon(Icons.emoji_events),
                label: 'Awards',
              ),
              NavigationDestination(
                icon: Icon(Icons.psychology_outlined),
                selectedIcon: Icon(Icons.psychology),
                label: 'Coach',
              ),
            ],
          ),
        );
      },
    );
  }
}
