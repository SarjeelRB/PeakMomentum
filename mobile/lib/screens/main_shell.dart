import 'package:flutter/material.dart';
import '../l10n/app_localizations.dart';
import '../services/app_settings_service.dart';
import '../services/family_service.dart';
import '../services/notification_service.dart';
import '../services/shield_service.dart';
import '../services/theme_service.dart';
import '../widgets/nav_visibility.dart';
import 'habits_screen.dart';
import 'progress_screen.dart';
import 'focus_screen.dart';
import 'achievements_screen.dart';
import 'coach_screen.dart';
import 'family_screen.dart';

class MainShell extends StatefulWidget {
  const MainShell({super.key});

  static final ValueNotifier<int?> requestedTab = ValueNotifier<int?>(null);

  static void switchToTab(int index) {
    requestedTab.value = index;
  }

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> with WidgetsBindingObserver {
  int _currentIndex = 0;
  bool _locked = false;
  bool _authInProgress = false;

  static const int _tabCount = 5;
  final Set<int> _builtTabs = {0};

  Widget _buildTab(int index) {
    if (!_builtTabs.contains(index)) {
      return const SizedBox.shrink();
    }
    switch (index) {
      case 0:
        return const HabitsScreen();
      case 1:
        return const ProgressScreen();
      case 2:
        return const FocusScreen();
      case 3:
        return const AchievementsScreen();
      case 4:
        return const CoachScreen();
      default:
        return const SizedBox.shrink();
    }
  }

  void _onRequestedTab() {
    final target = MainShell.requestedTab.value;
    if (target != null && target >= 0 && target < _tabCount) {
      MainShell.requestedTab.value = null;
      _selectTab(target);
    }
  }

  void _openTabFromNative(int tab) {
    if (!mounted) return;
    Navigator.of(context).popUntil((route) => route.isFirst);
    _selectTab(tab);
  }

  Future<void> _checkPendingNativeNavigation() async {
    final tab = await ShieldService.instance.consumePendingNavigation();
    if (tab != null && tab >= 0 && tab < _tabCount) {
      _openTabFromNative(tab);
    }
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    MainShell.requestedTab.addListener(_onRequestedTab);
    ShieldService.instance.bindNavigationHandler(_openTabFromNative);
    _locked = AppSettingsService.instance.biometricLockEnabled &&
        AppSettingsService.instance.isBiometricPlatformSupported;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      FamilyService.instance.syncTodayForActiveLinks();
      if (_locked) {
        _promptUnlock();
      } else {
        NotificationService.instance.onAuthenticatedShellReady(context);
        _checkPendingNativeNavigation();
      }
    });
  }

  @override
  void dispose() {
    MainShell.requestedTab.removeListener(_onRequestedTab);
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused) {
      if (!_authInProgress &&
          AppSettingsService.instance.biometricLockEnabled &&
          AppSettingsService.instance.isBiometricPlatformSupported) {
        setState(() => _locked = true);
      }
    } else if (state == AppLifecycleState.resumed) {
      if (_locked && !_authInProgress) {
        _promptUnlock();
      } else {
        _checkPendingNativeNavigation();
      }
      FamilyService.instance.syncTodayForActiveLinks();
      NotificationService.instance.rescheduleAll();
    }
  }

  Future<void> _promptUnlock() async {
    if (_authInProgress) return;
    setState(() => _authInProgress = true);
    final ok = await AppSettingsService.instance.authenticate(
      reason: 'Unlock PeakMomentum',
    );
    if (!mounted) return;
    setState(() {
      _authInProgress = false;
      if (ok) _locked = false;
    });
    if (ok) {
      NotificationService.instance.onAuthenticatedShellReady(context);
    }
  }

  void _selectTab(int index) {
    NavVisibilityController.show();
    if (_currentIndex != index || !_builtTabs.contains(index)) {
      setState(() {
        _builtTabs.add(index);
        _currentIndex = index;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: Listenable.merge([
        ThemeService.instance,
        FamilyService.instance,
        NavVisibilityController.navVisible,
      ]),
      builder: (context, _) {
        final theme = ThemeService.instance.current;
        final animEnabled = ThemeService.instance.animationsEnabled;
        final isChildLinked = FamilyService.instance.activeChildLinks.isNotEmpty;
        final incomingInvites = FamilyService.instance.incomingInvites;
        final keyboardOpen = MediaQuery.viewInsetsOf(context).bottom > 0;
        final isCoach = _currentIndex == 4;
        final showNav =
            NavVisibilityController.navVisible.value && !(isCoach && keyboardOpen);
        final duration =
            animEnabled ? const Duration(milliseconds: 350) : Duration.zero;

        if (_locked) {
          return Scaffold(
            backgroundColor: theme.background,
            body: SafeArea(
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.all(32),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 68,
                        height: 68,
                        decoration: BoxDecoration(
                          color: theme.accent.withOpacity(0.14),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          Icons.lock_outline_rounded,
                          color: theme.accent,
                          size: 32,
                        ),
                      ),
                      const SizedBox(height: 18),
                      Text('PeakMomentum Locked', style: theme.title),
                      const SizedBox(height: 8),
                      Text(
                        'Verify your fingerprint, face, or screen lock to continue.',
                        textAlign: TextAlign.center,
                        style: theme.caption.copyWith(fontSize: 13.5),
                      ),
                      const SizedBox(height: 24),
                      SizedBox(
                        width: 200,
                        child: ElevatedButton.icon(
                          onPressed: _authInProgress ? null : _promptUnlock,
                          icon: const Icon(Icons.fingerprint_rounded),
                          label: const Text('Unlock'),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        }

        return Scaffold(
          backgroundColor: theme.background,
          body: Stack(
            children: [
              Column(
                children: [
                  if (incomingInvites.isNotEmpty)
                    Material(
                      color: theme.accent.withOpacity(0.14),
                      child: SafeArea(
                        bottom: false,
                        child: InkWell(
                          onTap: () => Navigator.of(context).push(
                            MaterialPageRoute(
                                builder: (_) => const FamilyScreen()),
                          ),
                          child: Container(
                            width: double.infinity,
                            padding: const EdgeInsets.symmetric(
                                horizontal: 16, vertical: 10),
                            decoration: BoxDecoration(
                              border: Border(
                                bottom: BorderSide(
                                    color: theme.accent.withOpacity(0.45)),
                              ),
                            ),
                            child: Row(
                              children: [
                                Icon(Icons.notifications_active_rounded,
                                    size: 16, color: theme.accent),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    incomingInvites.length == 1
                                        ? '${incomingInvites.first.parentName} sent a Family Link request · Tap to review'
                                        : '${incomingInvites.length} Family Link requests · Tap to review',
                                    overflow: TextOverflow.ellipsis,
                                    style: theme.caption.copyWith(
                                      color: theme.text,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                                Icon(Icons.chevron_right_outlined,
                                    size: 18, color: theme.accent),
                              ],
                            ),
                          ),
                        ),
                      ),
                    )
                  else if (isChildLinked)
                    Material(
                      color: theme.surface,
                      child: SafeArea(
                        bottom: false,
                        child: InkWell(
                          onTap: () => Navigator.of(context).push(
                            MaterialPageRoute(
                                builder: (_) => const FamilyScreen()),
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
                                    style: theme.caption
                                        .copyWith(color: theme.text),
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
                    child: MediaQuery.removePadding(
                      context: context,
                      removeTop: incomingInvites.isNotEmpty || isChildLinked,
                      child: IndexedStack(
                        index: _currentIndex,
                        children: List.generate(_tabCount, _buildTab),
                      ),
                    ),
                  ),
                ],
              ),
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                child: IgnorePointer(
                  ignoring: !showNav,
                  child: AnimatedSlide(
                    offset: showNav ? Offset.zero : const Offset(0, 1.1),
                    duration: duration,
                    curve: Curves.ease,
                    child: AnimatedOpacity(
                      opacity: showNav ? 1.0 : 0.0,
                      duration: duration,
                      curve: Curves.ease,
                      child: _BottomNavBar(
                        currentIndex: _currentIndex,
                        onSelect: _selectTab,
                        theme: theme,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _BottomNavBar extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int> onSelect;
  final AppTheme theme;

  const _BottomNavBar({
    required this.currentIndex,
    required this.onSelect,
    required this.theme,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final textScale = MediaQuery.textScalerOf(context).scale(1.0);
    final narrow = MediaQuery.sizeOf(context).width < 360;
    final achievementsLabel = (textScale >= 1.25 && narrow)
        ? l10n.navAchievementsShort
        : l10n.navAchievements;

    final items = [
      (
        icon: Icons.calendar_today_outlined,
        selectedIcon: Icons.calendar_today,
        label: l10n.navHabits,
      ),
      (
        icon: Icons.bar_chart_outlined,
        selectedIcon: Icons.bar_chart_rounded,
        label: l10n.navProgress,
      ),
      (
        icon: Icons.timer_outlined,
        selectedIcon: Icons.timer,
        label: l10n.navFocus,
      ),
      (
        icon: Icons.emoji_events_outlined,
        selectedIcon: Icons.emoji_events,
        label: achievementsLabel,
      ),
      (
        icon: Icons.psychology_outlined,
        selectedIcon: Icons.psychology,
        label: l10n.navCoach,
      ),
    ];

    return Material(
      color: theme.surface,
      elevation: 0,
      child: Container(
        decoration: BoxDecoration(
          border: Border(top: BorderSide(color: theme.hairline)),
        ),
        child: SafeArea(
          top: false,
          child: SizedBox(
            height: 68,
            child: Row(
              children: List.generate(items.length, (i) {
                final item = items[i];
                final selected = currentIndex == i;
                final label = item.label == '__ACHIEVEMENTS__'
                    ? achievementsLabel
                    : item.label;

                return Expanded(
                  child: InkWell(
                    onTap: () => onSelect(i),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 14, vertical: 4),
                          decoration: BoxDecoration(
                            color: selected
                                ? theme.accent.withOpacity(0.16)
                                : Colors.transparent,
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Icon(
                            selected ? item.selectedIcon : item.icon,
                            size: 22,
                            color: selected
                                ? theme.accent
                                : theme.textSecondary,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 2),
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              label,
                              maxLines: 1,
                              softWrap: false,
                              style: theme.caption.copyWith(
                                fontSize: 11,
                                fontWeight: selected
                                    ? FontWeight.w700
                                    : FontWeight.w500,
                                color: selected
                                    ? theme.accent
                                    : theme.textSecondary,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }),
            ),
          ),
        ),
      ),
    );
  }
}
