import 'dart:async';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import '../l10n/app_localizations.dart';
import '../services/theme_service.dart';
import '../services/habit_storage_service.dart';
import '../services/shield_service.dart';
import '../widgets/app_states.dart';
import '../widgets/brand_header.dart';
import '../widgets/nav_visibility.dart';
import '../widgets/usage_widgets.dart';
import '../models/shield_app.dart';
import 'settings_screen.dart';
import 'breathing_screen.dart';
import 'shield_permissions_screen.dart';
import 'screen_time_screen.dart';

class FocusScreen extends StatefulWidget {
  const FocusScreen({super.key});

  @override
  State<FocusScreen> createState() => _FocusScreenState();
}

class _FocusScreenState extends State<FocusScreen> with WidgetsBindingObserver {
  int _selectedMinutes = 25;
  late int _remainingSeconds;
  bool _isRunning = false;
  Timer? _timer;

  int _todaySessions = 0;
  int _todayMinutes = 0;
  int _weekMinutes = 0;
  bool _isLoading = true;
  DateTime? _timerEndAt;

  bool _usageLoading = true;
  bool _hasUsageAccess = false;
  LocalUsageSummary? _todayUsageSummary;
  Map<String, Uint8List?> _appIconsByPackage = {};
  Map<String, dynamic> _shieldDiagnostics = const {};

  final List<int> _durations = [25, 45, 60, 90];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _remainingSeconds = _selectedMinutes * 60;
    _loadFocusStats();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _syncTimerWithClock();
      if (ShieldService.instance.isSupported) {
        ShieldService.instance.refreshUsageToday();
      }
      _loadScreenTime();
    }
  }

  Future<void> _loadFocusStats() async {
    final stats = await FocusStorage.loadToday();
    final weekMins = await FocusStorage.loadWeekMinutes();
    if (ShieldService.instance.isSupported) {
      await ShieldService.instance.refreshUsageToday();
    }
    if (!mounted) return;
    setState(() {
      _todaySessions = stats.sessions;
      _todayMinutes = stats.minutes;
      _weekMinutes = weekMins;
      _isLoading = false;
    });
    await _loadScreenTime();
  }

  Future<void> _loadScreenTime() async {
    final shield = ShieldService.instance;
    if (!shield.isSupported) {
      if (!mounted) return;
      setState(() {
        _usageLoading = false;
        _hasUsageAccess = false;
        _todayUsageSummary = null;
        _shieldDiagnostics = const {};
      });
      return;
    }

    var diag = await shield.getShieldDiagnostics();
    if (shield.isShieldActive && diag['nativeShieldActive'] == false) {
      await shield.syncNativeConfig();
      await shield.startShield();
      diag = await shield.getShieldDiagnostics();
    }

    final granted = diag['hasUsageAccess'] == true || await shield.hasUsageAccess();
    if (!mounted) return;
    if (!granted) {
      setState(() {
        _hasUsageAccess = false;
        _todayUsageSummary = null;
        _shieldDiagnostics = diag;
        _usageLoading = false;
      });
      return;
    }

    final now = DateTime.now();
    final dateKey = formatUsageDateKey(now);
    final summaryFuture = shield.getUsageSummary(now);
    final appsFuture = shield.getInstalledApps();
    final rawSummary = await summaryFuture;
    final installedApps = await appsFuture;
    if (!mounted) return;

    final icons = <String, Uint8List?>{};
    for (final info in installedApps) {
      icons[info.package] = info.iconBytes ??
          shield.decodeIcon(info.iconBase64, packageKey: info.package);
    }

    setState(() {
      _hasUsageAccess = true;
      _todayUsageSummary = LocalUsageSummary.fromMap(rawSummary, dateKey: dateKey);
      _appIconsByPackage = icons;
      _shieldDiagnostics = diag;
      _usageLoading = false;
    });
  }

  Future<void> _openShieldPermissions() async {
    await Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const ShieldPermissionsScreen()),
    );
    if (mounted) await _loadScreenTime();
  }

  void _openScreenTime() {
    Navigator.of(context)
        .push(MaterialPageRoute(builder: (_) => const ScreenTimeScreen()))
        .then((_) {
      if (mounted) _loadScreenTime();
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _timer?.cancel();
    super.dispose();
  }

  void _selectDuration(int minutes) {
    if (_isRunning) return;
    setState(() {
      _selectedMinutes = minutes;
      _remainingSeconds = minutes * 60;
    });
  }

  void _syncTimerWithClock() {
    if (!_isRunning || _timerEndAt == null) return;
    final secsLeft =
        _timerEndAt!.difference(DateTime.now()).inSeconds;
    if (secsLeft <= 0) {
      _completeFocusSession();
    } else if (mounted) {
      setState(() => _remainingSeconds = secsLeft);
    }
  }

  void _completeFocusSession() {
    _timer?.cancel();
    _timerEndAt = null;
    final theme = ThemeService.instance.current;
    final completedMins = _selectedMinutes;
    setState(() {
      _isRunning = false;
      _todaySessions++;
      _todayMinutes += completedMins;
      _weekMinutes += completedMins;
      _remainingSeconds = _selectedMinutes * 60;
    });
    FocusStorage.addSession(completedMins).then((stats) {
      if (!mounted) return;
      setState(() {
        _todaySessions = stats.sessions;
        _todayMinutes = stats.minutes;
      });
    });
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('🎉 Focus session complete (+${completedMins}m saved)!'),
          backgroundColor: theme.primary,
        ),
      );
    }
  }

  void _toggleTimer() {
    if (_isRunning) {
      _timer?.cancel();
      if (_timerEndAt != null) {
        final secsLeft = _timerEndAt!.difference(DateTime.now()).inSeconds;
        _remainingSeconds = secsLeft > 0 ? secsLeft : 0;
      }
      _timerEndAt = null;
      setState(() => _isRunning = false);
    } else {
      _timerEndAt = DateTime.now().add(Duration(seconds: _remainingSeconds));
      setState(() => _isRunning = true);
      _timer = Timer.periodic(const Duration(seconds: 1), (_) {
        _syncTimerWithClock();
      });
    }
  }

  void _resetTimer() {
    _timer?.cancel();
    _timerEndAt = null;
    setState(() {
      _isRunning = false;
      _remainingSeconds = _selectedMinutes * 60;
    });
  }

  String _formatTime() {
    final mins = (_remainingSeconds ~/ 60).toString().padLeft(2, '0');
    final secs = (_remainingSeconds % 60).toString().padLeft(2, '0');
    return '$mins:$secs';
  }

  double _progress() {
    final total = _selectedMinutes * 60;
    return 1.0 - (_remainingSeconds / total);
  }

  Future<void> _toggleShieldProtection(bool val) async {
    final shield = ShieldService.instance;
    if (!shield.isSupported) return;

    if (val) {
      final ok = await shield.hasAllRequiredPermissions();
      if (!ok && mounted) {
        await Navigator.of(context).push<bool>(
          MaterialPageRoute(builder: (_) => const ShieldPermissionsScreen()),
        );
        if (!await shield.hasAllRequiredPermissions()) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Grant required permissions to enable blocking'),
              ),
            );
          }
          return;
        }
      }
    }

    await shield.toggleShield(val);
    if (!mounted) return;
    await _loadScreenTime();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(val ? 'Shield blocking active' : 'Shield paused'),
        duration: const Duration(seconds: 1),
      ),
    );
  }

  Future<void> _showInstalledAppsPicker() async {
    final theme = ThemeService.instance.current;
    final shield = ShieldService.instance;
    if (!shield.isSupported) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Not supported on this device')),
      );
      return;
    }

    final selectedPackages = shield.apps.map((a) => a.id).toSet();
    final appsFuture = shield.getInstalledApps();
    String query = '';
    String selectedBlockMode = ShieldApp.modeThirtyMinutes;
    final customMinutesCtrl = TextEditingController(text: '60');

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) {
          return Container(
            height: MediaQuery.of(ctx).size.height * 0.78,
            decoration: BoxDecoration(
              color: theme.surface,
              borderRadius:
                  const BorderRadius.vertical(top: Radius.circular(24)),
              border: Border(top: BorderSide(color: theme.hairline)),
            ),
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
            child: FutureBuilder<List<InstalledAppInfo>>(
              future: appsFuture,
              builder: (ctx, snap) {
                final allApps = snap.data ?? [];
                final filtered = query.isEmpty
                    ? allApps
                    : allApps
                        .where((a) =>
                            a.name.toLowerCase().contains(query) ||
                            a.package.toLowerCase().contains(query))
                        .toList();

                return Column(
                  children: [
                    Container(
                      width: 36,
                      height: 4,
                      decoration: BoxDecoration(
                        color: theme.textSecondary.withOpacity(0.3),
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('Select apps', style: theme.title),
                        Text(
                          '${selectedPackages.length} selected',
                          style: theme.caption.copyWith(
                            color: theme.accent,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      onChanged: (v) =>
                          setModalState(() => query = v.trim().toLowerCase()),
                      style: theme.body.copyWith(fontSize: 14),
                      decoration: InputDecoration(
                        hintText: 'Search installed apps...',
                        prefixIcon: Icon(Icons.search,
                            color: theme.textSecondary, size: 18),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Expanded(
                      child: snap.connectionState == ConnectionState.waiting
                          ? const Center(child: CircularProgressIndicator())
                          : filtered.isEmpty
                              ? Center(
                                  child: Text(
                                    'No matching apps found',
                                    style: theme.caption,
                                  ),
                                )
                              : ListView.builder(
                                  itemCount: filtered.length,
                                  itemBuilder: (_, idx) {
                                    final info = filtered[idx];
                                    final checked =
                                        selectedPackages.contains(info.package);
                                    final iconBytes = info.iconBytes ??
                                        shield.decodeIcon(info.iconBase64,
                                            packageKey: info.package);
                                    return CheckboxListTile(
                                      value: checked,
                                      activeColor: theme.accent,
                                      contentPadding: EdgeInsets.zero,
                                      onChanged: (val) {
                                        setModalState(() {
                                          if (val == true) {
                                            selectedPackages.add(info.package);
                                          } else {
                                            selectedPackages
                                                .remove(info.package);
                                          }
                                        });
                                      },
                                      secondary: _buildAppIconWidget(
                                          iconBytes, theme,
                                          size: 36),
                                      title: Text(
                                        info.name,
                                        style: theme.bodyStrong
                                            .copyWith(fontSize: 14),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                      subtitle: Text(
                                        info.package,
                                        style: theme.caption
                                            .copyWith(fontSize: 11),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    );
                                  },
                                ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: ChoiceChip(
                            label: const Center(
                              child: Text('30 min'),
                            ),
                            selected:
                                selectedBlockMode == ShieldApp.modeThirtyMinutes,
                            selectedColor: theme.accent.withOpacity(0.22),
                            side: BorderSide(
                              color: selectedBlockMode ==
                                      ShieldApp.modeThirtyMinutes
                                  ? theme.accent
                                  : theme.hairline,
                            ),
                            labelStyle: theme.bodyStrong.copyWith(
                              fontSize: 12.5,
                              color: selectedBlockMode ==
                                      ShieldApp.modeThirtyMinutes
                                  ? theme.accent
                                  : theme.textSecondary,
                            ),
                            onSelected: (_) => setModalState(() {
                              selectedBlockMode = ShieldApp.modeThirtyMinutes;
                            }),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: ChoiceChip(
                            label: const Center(
                              child: Text('Whole day'),
                            ),
                            selected:
                                selectedBlockMode == ShieldApp.modeWholeDay,
                            selectedColor: theme.danger.withOpacity(0.20),
                            side: BorderSide(
                              color: selectedBlockMode == ShieldApp.modeWholeDay
                                  ? theme.danger
                                  : theme.hairline,
                            ),
                            labelStyle: theme.bodyStrong.copyWith(
                              fontSize: 12.5,
                              color: selectedBlockMode == ShieldApp.modeWholeDay
                                  ? theme.danger
                                  : theme.textSecondary,
                            ),
                            onSelected: (_) => setModalState(() {
                              selectedBlockMode = ShieldApp.modeWholeDay;
                            }),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: ChoiceChip(
                            label: const Center(
                              child: Text('Custom'),
                            ),
                            selected: selectedBlockMode == ShieldApp.modeCustom,
                            selectedColor: theme.accent.withOpacity(0.22),
                            side: BorderSide(
                              color: selectedBlockMode == ShieldApp.modeCustom
                                  ? theme.accent
                                  : theme.hairline,
                            ),
                            labelStyle: theme.bodyStrong.copyWith(
                              fontSize: 12.5,
                              color: selectedBlockMode == ShieldApp.modeCustom
                                  ? theme.accent
                                  : theme.textSecondary,
                            ),
                            onSelected: (_) => setModalState(() {
                              selectedBlockMode = ShieldApp.modeCustom;
                            }),
                          ),
                        ),
                      ],
                    ),
                    if (selectedBlockMode == ShieldApp.modeCustom) ...[
                      const SizedBox(height: 10),
                      TextField(
                        controller: customMinutesCtrl,
                        keyboardType: TextInputType.number,
                        style: theme.body,
                        decoration: const InputDecoration(
                          labelText: 'Custom limit (minutes)',
                          hintText: 'e.g. 20, 60, 120',
                        ),
                      ),
                    ],
                    const SizedBox(height: 10),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: () async {
                          int? customMins;
                          if (selectedBlockMode == ShieldApp.modeCustom) {
                            final digits = customMinutesCtrl.text
                                .replaceAll(RegExp(r'[^0-9]'), '');
                            customMins = int.tryParse(digits);
                            if (customMins == null || customMins <= 0) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text(
                                      'Enter a valid number of minutes (1 or more).'),
                                ),
                              );
                              return;
                            }
                          }
                          final chosen = allApps
                              .where(
                                  (a) => selectedPackages.contains(a.package))
                              .toList();
                          await shield.setProtectedApps(
                            chosen,
                            blockMode: selectedBlockMode,
                            customMinutes: customMins,
                          );
                          if (ctx.mounted) Navigator.pop(ctx);
                        },
                        child: Text(
                          selectedBlockMode == ShieldApp.modeWholeDay
                              ? 'Block for whole day'
                              : selectedBlockMode == ShieldApp.modeCustom
                                  ? 'Block for custom limit'
                                  : 'Block for 30 min',
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
          );
        },
      ),
    );
  }

  Widget _buildAppIconWidget(dynamic iconBytes, AppTheme theme,
      {double size = 34}) {
    if (iconBytes != null && iconBytes.isNotEmpty) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(8),
        child: Image.memory(
          iconBytes,
          width: size,
          height: size,
          fit: BoxFit.cover,
          gaplessPlayback: true,
        ),
      );
    }
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: theme.surface,
        borderRadius: BorderRadius.circular(8),
      ),
      alignment: Alignment.center,
      child: Icon(Icons.apps_rounded, color: theme.textSecondary, size: 20),
    );
  }

  void _showEditAppSheet(ShieldApp app) {
    final customMinutesCtrl = TextEditingController(
      text: app.isHardLocked
          ? ''
          : app.remainingTimedBlockMinutes() > 0
              ? '${app.remainingTimedBlockMinutes()}'
              : '${app.dailyLimitMinutes}',
    );
    String blockMode = app.isHardLocked
        ? ShieldApp.modeWholeDay
        : app.blockMode;
    final theme = ThemeService.instance.current;
    final iconBytes = ShieldService.instance
        .decodeIcon(app.iconBase64, packageKey: app.id);

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) {
          final timedMins = app.remainingTimedBlockMinutes();
          return Padding(
            padding: EdgeInsets.only(
              left: 20,
              right: 20,
              top: 20,
              bottom: MediaQuery.of(ctx).viewInsets.bottom + 20,
            ),
            child: Container(
              decoration: BoxDecoration(
                color: theme.surface,
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: theme.hairline),
              ),
              padding: const EdgeInsets.all(20),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        _buildAppIconWidget(iconBytes, theme, size: 32),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            app.name,
                            style: theme.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        IconButton(
                          onPressed: () async {
                            await ShieldService.instance.removeApp(app.id);
                            if (ctx.mounted) Navigator.pop(ctx);
                            if (mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                      'Removed ${app.name} from controlled apps.'),
                                ),
                              );
                            }
                          },
                          icon: Icon(Icons.delete_outline, color: theme.danger),
                          tooltip: 'Remove app',
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Text(
                      app.isHardLocked
                          ? 'Blocked for the whole day'
                          : timedMins > 0
                              ? 'Strictly blocked · ${timedMins}m remaining'
                              : 'Usage today: ${app.usageMinutes}m · Limit: ${app.dailyLimitMinutes}m',
                      style: theme.caption.copyWith(
                        fontSize: 13,
                        color: app.isStrictBlocked
                            ? theme.danger
                            : theme.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 14),
                    TextField(
                      controller: customMinutesCtrl,
                      keyboardType: TextInputType.number,
                      style: theme.body,
                      decoration: const InputDecoration(
                        labelText: 'Custom limit (minutes)',
                        hintText: 'e.g. 20, 45, 60, 120',
                      ),
                      onChanged: (val) {
                        final digits = val.replaceAll(RegExp(r'[^0-9]'), '');
                        final parsed = int.tryParse(digits);
                        setModalState(() {
                          if (parsed != null && parsed > 0) {
                            blockMode = parsed == 30
                                ? ShieldApp.modeThirtyMinutes
                                : ShieldApp.modeCustom;
                          }
                        });
                      },
                    ),
                    const SizedBox(height: 14),
                    Text(
                      'Or choose a preset',
                      style: theme.bodyStrong,
                    ),
                    const SizedBox(height: 6),
                    RadioListTile<String>(
                      contentPadding: EdgeInsets.zero,
                      dense: true,
                      activeColor: theme.accent,
                      value: ShieldApp.modeThirtyMinutes,
                      groupValue: blockMode,
                      title: Text('Block for 30 min', style: theme.bodyStrong),
                      subtitle: Text(
                        'Strict half-hour block (no bypass)',
                        style: theme.caption,
                      ),
                      onChanged: (v) {
                        if (v != null) {
                          customMinutesCtrl.text = '30';
                          setModalState(() => blockMode = v);
                        }
                      },
                    ),
                    RadioListTile<String>(
                      contentPadding: EdgeInsets.zero,
                      dense: true,
                      activeColor: theme.danger,
                      value: ShieldApp.modeWholeDay,
                      groupValue: blockMode,
                      title: Text('Block for whole day', style: theme.bodyStrong),
                      subtitle: Text(
                        'Completely blocked all day · cannot unlock from block screen',
                        style: theme.caption,
                      ),
                      onChanged: (v) {
                        if (v != null) {
                          customMinutesCtrl.clear();
                          setModalState(() => blockMode = v);
                        }
                      },
                    ),
                    const SizedBox(height: 14),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: () async {
                          final digits = customMinutesCtrl.text
                              .replaceAll(RegExp(r'[^0-9]'), '');
                          final typedMins = int.tryParse(digits);
                          final isWholeDay =
                              blockMode == ShieldApp.modeWholeDay;
                          if (!isWholeDay &&
                              (typedMins == null || typedMins <= 0)) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text(
                                    'Enter minutes (1 or more) or choose a preset.'),
                              ),
                            );
                            return;
                          }
                          final effectiveMode = isWholeDay
                              ? ShieldApp.modeWholeDay
                              : typedMins == 30
                                  ? ShieldApp.modeThirtyMinutes
                                  : ShieldApp.modeCustom;
                          await ShieldService.instance.updateApp(
                            app.copyWith(
                              dailyLimitMinutes: isWholeDay
                                  ? app.dailyLimitMinutes
                                  : typedMins!,
                              delaySeconds: 0,
                              isHardLocked: isWholeDay,
                              blockMode: effectiveMode,
                              blockedUntilMs: ShieldApp.resolveBlockedUntilMs(
                                effectiveMode,
                                customMinutes: isWholeDay ? null : typedMins,
                              ),
                            ),
                          );
                          if (ctx.mounted) Navigator.pop(ctx);
                        },
                        child: Text(() {
                          if (blockMode == ShieldApp.modeWholeDay) {
                            return 'Block for whole day';
                          }
                          final digits = customMinutesCtrl.text
                              .replaceAll(RegExp(r'[^0-9]'), '');
                          final typedMins = int.tryParse(digits);
                          if (typedMins != null && typedMins > 0) {
                            return 'Block for $typedMins min';
                          }
                          return 'Block for 30 min';
                        }()),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: Listenable.merge([ThemeService.instance, ShieldService.instance]),
      builder: (context, _) {
        final theme = ThemeService.instance.current;
        final shield = ShieldService.instance;
        final controlledApps = shield.apps;

        return Scaffold(
          backgroundColor: theme.background,
          appBar: AppBar(
            title: const BrandHeaderTitle(),
            actions: [
              IconButton(
                tooltip: 'Breathwork Exercise',
                icon: Icon(Icons.air_outlined, color: theme.text, size: 22),
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const BreathingScreen()),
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
          body: _isLoading
              ? const AppLoadingState(label: 'Loading focus timer...')
              : CollapsingNavScrollListener(
                  child: RefreshIndicator(
                  color: theme.accent,
                  backgroundColor: theme.surface,
                  onRefresh: _loadFocusStats,
                  child: ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.pagePadding,
                      8,
                      AppSpacing.pagePadding,
                      104,
                    ),
                    children: [
                      Text(AppLocalizations.of(context).deepWorkMode,
                          style: theme.overline),
                      const SizedBox(height: 6),
                      GradientHeading(
                        prefix: 'Focus ',
                        highlighted: 'Session',
                        style: theme.display,
                        baseColor: theme.text,
                      ),
                      const SizedBox(height: 16),

                      // Timer Card with animated progress ring
                      Container(
                        padding: const EdgeInsets.all(AppSpacing.cardPadding),
                        decoration: theme.cardDecoration,
                        child: Column(
                          children: [
                            Text('Current session', style: theme.caption),
                            const SizedBox(height: 16),
                            SizedBox(
                              width: 176,
                              height: 176,
                              child: Stack(
                                alignment: Alignment.center,
                                children: [
                                  SizedBox(
                                    width: 176,
                                    height: 176,
                                    child: TweenAnimationBuilder<double>(
                                      tween: Tween<double>(
                                          begin: 0, end: _progress()),
                                      duration: AppSpacing.animDuration,
                                      curve: Curves.easeOutCubic,
                                      builder: (context, value, _) {
                                        return CircularProgressIndicator(
                                          value: value,
                                          strokeWidth: 8,
                                          backgroundColor: theme.surfaceHigh,
                                          valueColor:
                                              AlwaysStoppedAnimation<Color>(
                                                  theme.accent),
                                          strokeCap: StrokeCap.round,
                                        );
                                      },
                                    ),
                                  ),
                                  FittedBox(
                                    fit: BoxFit.scaleDown,
                                    child: Text(
                                      _formatTime(),
                                      style: theme.display.copyWith(
                                        fontSize: 36,
                                        color: _isRunning
                                            ? theme.accent
                                            : theme.text,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 14),
                            Text(
                              _isRunning ? 'Session in progress' : 'Ready to focus',
                              style: theme.caption,
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: AppSpacing.cardGap),

                      // Action Buttons: Play/Pause and Reset
                      Row(
                        children: [
                          Expanded(
                            child: SizedBox(
                              height: 48,
                              child: ElevatedButton(
                                onPressed: _toggleTimer,
                                child: Text(
                                  _isRunning
                                      ? AppLocalizations.of(context).pauseSession
                                      : AppLocalizations.of(context).startSession,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: AppSpacing.cardGap),
                          SizedBox(
                            height: 48,
                            width: 48,
                            child: IconButton.filled(
                              style: IconButton.styleFrom(
                                backgroundColor: theme.surface,
                                foregroundColor: theme.text,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              onPressed: _resetTimer,
                              icon: const Icon(Icons.replay_outlined, size: 22),
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 16),

                      // Duration Presets
                      Text(AppLocalizations.of(context).sessionLength,
                          style: theme.bodyStrong),
                      const SizedBox(height: 8),
                      Row(
                        children: _durations.map((d) {
                          final isSelected = d == _selectedMinutes;
                          return Expanded(
                            child: Padding(
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 4),
                              child: ChoiceChip(
                                label: Center(child: Text('${d}m')),
                                selected: isSelected,
                                showCheckmark: false,
                                side: BorderSide.none,
                                selectedColor:
                                    theme.accent.withOpacity(0.15),
                                backgroundColor: theme.surface,
                                labelStyle: theme.caption.copyWith(
                                  color: isSelected
                                      ? theme.accent
                                      : theme.textSecondary,
                                  fontWeight: FontWeight.w600,
                                ),
                                onSelected: (_) => _selectDuration(d),
                              ),
                            ),
                          );
                        }).toList(),
                      ),

                      const SizedBox(height: 16),

                      // Stats Grid
                      Row(
                        children: [
                          _buildStatTile(
                              '$_todaySessions',
                              AppLocalizations.of(context).sessions,
                              theme,
                              valueColor: theme.accent),
                          const SizedBox(width: AppSpacing.cardGap),
                          _buildStatTile(
                              '${_todayMinutes}m',
                              AppLocalizations.of(context).today,
                              theme,
                              valueColor: theme.accent),
                          const SizedBox(width: AppSpacing.cardGap),
                          _buildStatTile(
                              '${_weekMinutes}m',
                              AppLocalizations.of(context).thisWeek,
                              theme,
                              valueColor: theme.accent),
                        ],
                      ),

                      const SizedBox(height: 24),

                      // Shield Protection heading (matching HTML reference)
                      Row(
                        children: [
                          Icon(Icons.security_rounded,
                              color: theme.accent, size: 18),
                          const SizedBox(width: 6),
                          Text(
                            AppLocalizations.of(context).screenTimeControl,
                            style: theme.overline,
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      GradientHeading(
                        prefix: 'Shield ',
                        highlighted: 'Protection',
                        style: theme.title.copyWith(fontSize: 22),
                        baseColor: theme.text,
                      ),
                      const SizedBox(height: 12),

                      // Screen Time Summary Card (on-device)
                      ScreenTimeSectionCard(
                        theme: theme,
                        isSupported: shield.isSupported,
                        isLoading: _usageLoading,
                        hasUsageAccess: _hasUsageAccess,
                        todaySummary: _todayUsageSummary,
                        appIconsByPackage: _appIconsByPackage,
                        onShowAll: _openScreenTime,
                        onGrantAccess: () => shield.openUsageSettings(),
                        isShieldActive: shield.isShieldActive,
                        blockedAttempts: shield.blockedAttempts,
                        minutesSaved: shield.minutesSaved,
                      ),

                      const SizedBox(height: AppSpacing.cardGap),

                      // Controlled Apps Card
                      Container(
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
                                      prefix: 'Controlled ',
                                      highlighted: 'apps',
                                      style: theme.title,
                                      baseColor: theme.text,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    if (shield.isSupported) ...[
                                      Transform.scale(
                                        scale: 0.85,
                                        child: Switch.adaptive(
                                          value: shield.isShieldActive,
                                          activeColor: theme.accent,
                                          materialTapTargetSize:
                                              MaterialTapTargetSize.shrinkWrap,
                                          onChanged: _toggleShieldProtection,
                                        ),
                                      ),
                                      const SizedBox(width: 2),
                                      IconButton(
                                        onPressed: _openShieldPermissions,
                                        tooltip: 'Shield permissions',
                                        icon: Icon(
                                          (_shieldDiagnostics['hasUsageAccess'] == true &&
                                                  _shieldDiagnostics['hasOverlay'] == true &&
                                                  _shieldDiagnostics['hasAccessibility'] == true)
                                              ? Icons.verified_user_outlined
                                              : Icons.gpp_maybe_outlined,
                                          color: (_shieldDiagnostics['hasUsageAccess'] == true &&
                                                  _shieldDiagnostics['hasOverlay'] == true &&
                                                  _shieldDiagnostics['hasAccessibility'] == true)
                                              ? theme.accent
                                              : theme.danger,
                                          size: 19,
                                        ),
                                        style: IconButton.styleFrom(
                                          backgroundColor: theme.surfaceHigh,
                                          padding: const EdgeInsets.all(6),
                                          minimumSize: const Size(34, 34),
                                          tapTargetSize:
                                              MaterialTapTargetSize.shrinkWrap,
                                          shape: RoundedRectangleBorder(
                                            borderRadius:
                                                BorderRadius.circular(10),
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 4),
                                    ],
                                    IconButton(
                                      onPressed: _showInstalledAppsPicker,
                                      icon: Icon(Icons.add_outlined,
                                          color: theme.accent, size: 19),
                                      style: IconButton.styleFrom(
                                        backgroundColor: theme.surfaceHigh,
                                        padding: const EdgeInsets.all(6),
                                        minimumSize: const Size(34, 34),
                                        tapTargetSize:
                                            MaterialTapTargetSize.shrinkWrap,
                                        shape: RoundedRectangleBorder(
                                          borderRadius:
                                              BorderRadius.circular(10),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                            if (shield.isSupported && _shieldDiagnostics.isNotEmpty)
                              _buildShieldStatusBanner(shield, theme),
                            const SizedBox(height: 12),
                            if (!shield.isSupported)
                              Padding(
                                padding:
                                    const EdgeInsets.symmetric(vertical: 12),
                                child: Row(
                                  children: [
                                    Icon(Icons.phonelink_off_outlined,
                                        color: theme.textSecondary, size: 20),
                                    const SizedBox(width: 10),
                                    Text(
                                      'Not supported on this device',
                                      style: theme.caption.copyWith(
                                        fontSize: 13.5,
                                      ),
                                    ),
                                  ],
                                ),
                              )
                            else if (controlledApps.isEmpty)
                              AppEmptyState(
                                icon: Icons.shield_outlined,
                                message:
                                    'No apps added to your focus shield yet.',
                                actionLabel: 'Add app',
                                onAction: _showInstalledAppsPicker,
                              )
                            else
                              Column(
                                children: controlledApps
                                    .map((app) => _buildAppRow(app, theme))
                                    .toList(),
                              ),
                          ],
                        ),
                      ),

                      const SizedBox(height: AppSpacing.cardGap),

                      // Momentum Shield AI card (last on Focus page, based on real usage patterns)
                      MomentumShieldAiCard(
                        theme: theme,
                        insight: buildMomentumShieldInsight(
                          isSupported: shield.isSupported,
                          hasUsageAccess: _hasUsageAccess,
                          summary: _todayUsageSummary,
                          blockedAttempts: shield.blockedAttempts,
                        ),
                      ),
                    ],
                  ),
                ),
                ),
        );
      },
    );
  }

  Widget _buildShieldStatusBanner(ShieldService shield, AppTheme theme) {
    final hasUsage = _shieldDiagnostics['hasUsageAccess'] == true;
    final hasOverlay = _shieldDiagnostics['hasOverlay'] == true;
    final hasAccessibility = _shieldDiagnostics['hasAccessibility'] == true;
    final nativeActive = _shieldDiagnostics['nativeShieldActive'] == true;
    final limitsCount = (_shieldDiagnostics['limitsCount'] as num?)?.toInt() ?? 0;

    final missing = <String>[];
    if (!hasUsage) missing.add('Usage Access');
    if (!hasOverlay) missing.add('Overlay');
    if (!hasAccessibility) missing.add('Accessibility');

    if (missing.isNotEmpty) {
      return GestureDetector(
        onTap: _openShieldPermissions,
        child: Container(
          margin: const EdgeInsets.only(top: 10),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: theme.danger.withOpacity(0.10),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: theme.danger.withOpacity(0.35)),
          ),
          child: Row(
            children: [
              Icon(Icons.gpp_maybe_outlined, color: theme.danger, size: 18),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Turn on ${missing.join(', ')} so apps get blocked.',
                  style: theme.caption.copyWith(
                    color: theme.danger,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                'Fix',
                style: theme.caption.copyWith(
                  color: theme.danger,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ),
      );
    }

    if (!shield.isShieldActive || !nativeActive) {
      return Padding(
        padding: const EdgeInsets.only(top: 8),
        child: Text(
          'Shield paused — turn the switch ON to block apps.',
          style: theme.caption.copyWith(color: theme.textSecondary),
        ),
      );
    }

    final lastDebug = (_shieldDiagnostics['lastBlockDebug'] ?? '').toString().trim();
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Shield active · Accessibility ON · $limitsCount rule${limitsCount == 1 ? '' : 's'} synced',
            style: theme.caption.copyWith(
              color: theme.accent,
              fontWeight: FontWeight.w600,
            ),
          ),
          if (lastDebug.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Text(
                'Last event: $lastDebug',
                style: theme.caption.copyWith(
                  color: theme.textSecondary,
                  fontSize: 11,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildAppRow(ShieldApp app, AppTheme theme) {
    final iconBytes = ShieldService.instance
        .decodeIcon(app.iconBase64, packageKey: app.id);
    final usedMinutes =
        _todayUsageSummary?.minutesByPackage[app.id] ?? app.usageMinutes;
    final timedMins = app.remainingTimedBlockMinutes();
    final bool isStrictLocked = app.isHardLocked || timedMins > 0;
    final bool isOverLimit = app.isOverLimit ||
        (app.dailyLimitMinutes > 0 && usedMinutes >= app.dailyLimitMinutes);
    final bool isAlert = isStrictLocked || isOverLimit;
    final double pct = isStrictLocked
        ? 1.0
        : app.dailyLimitMinutes > 0
            ? (usedMinutes / app.dailyLimitMinutes).clamp(0.0, 1.0)
            : 0.0;
    final String statusText = app.isHardLocked
        ? 'Blocked for whole day'
        : timedMins > 0
            ? 'Blocked · ${timedMins}m left'
            : isOverLimit
                ? 'Over limit · ${formatScreenTimeMinutes(usedMinutes)} / ${formatScreenTimeMinutes(app.dailyLimitMinutes)}'
                : 'Today: ${formatScreenTimeMinutes(usedMinutes)} · Limit ${formatScreenTimeMinutes(app.dailyLimitMinutes)}';

    return GestureDetector(
      onTap: () => _showEditAppSheet(app),
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(AppSpacing.cardPadding),
        decoration: theme.highCardDecoration,
        child: Row(
          children: [
            _buildAppIconWidget(iconBytes, theme, size: 36),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    app.name,
                    style: theme.bodyStrong,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    statusText,
                    style: theme.caption.copyWith(
                      color: isAlert ? theme.danger : theme.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            SizedBox(
              width: 72,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: TweenAnimationBuilder<double>(
                  tween: Tween<double>(begin: 0, end: pct),
                  duration: AppSpacing.animDuration,
                  curve: Curves.easeOutCubic,
                  builder: (context, value, _) {
                    return LinearProgressIndicator(
                      value: value,
                      minHeight: 6,
                      backgroundColor: theme.surface,
                      valueColor: AlwaysStoppedAnimation<Color>(
                        isAlert ? theme.danger : theme.accent,
                      ),
                    );
                  },
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatTile(String val, String label, AppTheme theme,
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
                style: theme.title.copyWith(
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
