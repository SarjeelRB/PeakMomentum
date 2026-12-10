import 'dart:async';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../services/theme_service.dart';
import '../widgets/brand_header.dart';
import '../widgets/breathing_shield_modal.dart';
import '../models/shield_app.dart';
import 'settings_screen.dart';
import 'breathing_screen.dart';

class ControlledApp {
  String name;
  String icon;
  IconData materialIcon;
  Color iconColor;
  int usageMins;
  int limitMins;
  bool isOverLimit;

  ControlledApp({
    required this.name,
    required this.icon,
    required this.materialIcon,
    required this.iconColor,
    required this.usageMins,
    required this.limitMins,
    this.isOverLimit = false,
  });
}

class FocusScreen extends StatefulWidget {
  const FocusScreen({super.key});

  @override
  State<FocusScreen> createState() => _FocusScreenState();
}

class _FocusScreenState extends State<FocusScreen> {
  int _selectedMinutes = 25;
  late int _remainingSeconds;
  bool _isRunning = false;
  Timer? _timer;

  int _todaySessions = 2;
  int _todayMinutes = 50;
  final int _weekSessions = 7;

  final List<int> _durations = [25, 45, 60, 90];

  final List<ControlledApp> _controlledApps = [
    ControlledApp(
      name: 'Instagram',
      icon: '📸',
      materialIcon: Icons.camera_alt_outlined,
      iconColor: const Color(0xFFF472B6),
      usageMins: 32,
      limitMins: 45,
    ),
    ControlledApp(
      name: 'YouTube',
      icon: '▶️',
      materialIcon: Icons.play_circle_outline,
      iconColor: const Color(0xFFF87171),
      usageMins: 54,
      limitMins: 60,
    ),
    ControlledApp(
      name: 'TikTok',
      icon: '🎵',
      materialIcon: Icons.music_note_outlined,
      iconColor: const Color(0xFFFF004F),
      usageMins: 36,
      limitMins: 20,
      isOverLimit: true,
    ),
  ];

  @override
  void initState() {
    super.initState();
    _remainingSeconds = _selectedMinutes * 60;
  }

  @override
  void dispose() {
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

  void _toggleTimer() {
    final theme = ThemeService.instance.current;

    if (_isRunning) {
      _timer?.cancel();
      setState(() => _isRunning = false);
    } else {
      setState(() => _isRunning = true);
      _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
        if (_remainingSeconds > 0) {
          setState(() {
            _remainingSeconds--;
          });
        } else {
          _timer?.cancel();
          setState(() {
            _isRunning = false;
            _todaySessions++;
            _todayMinutes += _selectedMinutes;
            _remainingSeconds = _selectedMinutes * 60;
          });
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: const Text('🎉 Focus session completed! Great job.'),
              backgroundColor: theme.primary,
            ),
          );
        }
      });
    }
  }

  void _resetTimer() {
    _timer?.cancel();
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

  void _showAddAppSheet() {
    final nameCtrl = TextEditingController();
    final limitCtrl = TextEditingController(text: '30');
    final theme = ThemeService.instance.current;

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(
          left: 20,
          right: 20,
          top: 20,
          bottom: MediaQuery.of(ctx).viewInsets.bottom + 20,
        ),
        child: Container(
          decoration: BoxDecoration(
            color: theme.cardBg,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: theme.border.withOpacity(0.4)),
          ),
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(Icons.shield, color: theme.primary, size: 22),
                  const SizedBox(width: 8),
                  Text(
                    'Add Controlled App',
                    style: GoogleFonts.epilogue(fontWeight: FontWeight.w900, fontSize: 18, color: theme.text),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              TextField(
                controller: nameCtrl,
                style: TextStyle(color: theme.text),
                decoration: InputDecoration(
                  hintText: 'App Name (e.g. Reddit, X, Netflix)',
                  hintStyle: TextStyle(color: theme.textSub.withOpacity(0.5)),
                  filled: true,
                  fillColor: theme.surfaceVariant,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: limitCtrl,
                keyboardType: TextInputType.number,
                style: TextStyle(color: theme.text),
                decoration: InputDecoration(
                  hintText: 'Daily Limit (minutes)',
                  hintStyle: TextStyle(color: theme.textSub.withOpacity(0.5)),
                  filled: true,
                  fillColor: theme.surfaceVariant,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
                ),
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: theme.primary,
                    foregroundColor: theme.primaryDark,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                  onPressed: () {
                    final name = nameCtrl.text.trim();
                    final limit = int.tryParse(limitCtrl.text.trim()) ?? 30;
                    if (name.isNotEmpty) {
                      setState(() {
                        _controlledApps.add(
                          ControlledApp(
                            name: name,
                            icon: '📱',
                            materialIcon: Icons.apps,
                            iconColor: theme.tertiary,
                            usageMins: 0,
                            limitMins: limit,
                          ),
                        );
                      });
                      Navigator.pop(ctx);
                    }
                  },
                  child: Text('PROTECT APP', style: GoogleFonts.manrope(fontWeight: FontWeight.w900, letterSpacing: 1.2)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showEditAppSheet(ControlledApp app, int index) {
    final limitCtrl = TextEditingController(text: '${app.limitMins}');
    final theme = ThemeService.instance.current;

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(
          left: 20,
          right: 20,
          top: 20,
          bottom: MediaQuery.of(ctx).viewInsets.bottom + 20,
        ),
        child: Container(
          decoration: BoxDecoration(
            color: theme.cardBg,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: theme.border.withOpacity(0.4)),
          ),
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(app.materialIcon, color: app.iconColor, size: 24),
                  const SizedBox(width: 10),
                  Text(
                    '${app.name} Limits',
                    style: GoogleFonts.epilogue(fontWeight: FontWeight.w900, fontSize: 18, color: theme.text),
                  ),
                  const Spacer(),
                  IconButton(
                    onPressed: () {
                      setState(() => _controlledApps.removeAt(index));
                      Navigator.pop(ctx);
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('Removed ${app.name} from shield.'), backgroundColor: theme.secondary),
                      );
                    },
                    icon: Icon(Icons.delete_outline, color: theme.secondary),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Text(
                'Current usage today: ${app.usageMins} minutes',
                style: GoogleFonts.manrope(color: theme.textSub, fontSize: 13),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: limitCtrl,
                keyboardType: TextInputType.number,
                style: TextStyle(color: theme.text),
                decoration: InputDecoration(
                  labelText: 'Daily Limit (minutes)',
                  labelStyle: TextStyle(color: theme.textSub),
                  filled: true,
                  fillColor: theme.surfaceVariant,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
                ),
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: theme.primary,
                    foregroundColor: theme.primaryDark,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                  onPressed: () {
                    final newLimit = int.tryParse(limitCtrl.text.trim()) ?? app.limitMins;
                    setState(() {
                      app.limitMins = newLimit;
                      app.isOverLimit = app.usageMins > newLimit;
                    });
                    Navigator.pop(ctx);
                  },
                  child: Text('UPDATE LIMIT', style: GoogleFonts.manrope(fontWeight: FontWeight.w900, letterSpacing: 1.2)),
                ),
              ),
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                height: 46,
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: theme.text,
                    side: BorderSide(color: theme.border),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                  onPressed: () {
                    Navigator.pop(ctx);
                    BreathingShieldModal.show(
                      context,
                      ShieldApp(
                        id: app.name.toLowerCase(),
                        name: app.name,
                        icon: app.icon,
                        usageMinutes: app.usageMins,
                        dailyLimitMinutes: app.limitMins,
                        delaySeconds: 10,
                      ),
                    );
                  },
                  icon: const Icon(Icons.shield_outlined, size: 18),
                  label: Text('TEST ONE-SEC BREATH SHIELD', style: GoogleFonts.manrope(fontWeight: FontWeight.w900, fontSize: 11)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: ThemeService.instance,
      builder: (context, _) {
        final theme = ThemeService.instance.current;

        return Scaffold(
          backgroundColor: theme.bg,
          appBar: AppBar(
            title: const BrandHeaderTitle(),
            backgroundColor: Colors.transparent,
            elevation: 0,
            actions: [
              IconButton(
                tooltip: 'Breathwork Exercise',
                icon: Icon(Icons.air_rounded, color: theme.text, size: 22),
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
          body: ListView(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
            children: [
              Row(
                children: [
                  Icon(Icons.lock_clock, size: 16, color: theme.primary),
                  const SizedBox(width: 6),
                  Text(
                    'DEEP WORK MODE',
                    style: GoogleFonts.manrope(
                      color: theme.textSub,
                      fontSize: 11,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 1.5,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Enter The',
                    style: GoogleFonts.epilogue(
                      fontSize: 44,
                      fontWeight: FontWeight.w900,
                      height: 1.05,
                      letterSpacing: -1.5,
                      color: theme.text,
                    ),
                  ),
                  Text(
                    'Flow State.',
                    style: GoogleFonts.epilogue(
                      fontSize: 44,
                      fontWeight: FontWeight.w900,
                      height: 1.05,
                      letterSpacing: -1.5,
                      color: theme.primary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),

              // Glowing Timer Card
              Container(
                padding: const EdgeInsets.symmetric(vertical: 32, horizontal: 20),
                decoration: BoxDecoration(
                  color: theme.cardBg,
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(
                    color: _isRunning ? theme.primary.withOpacity(0.4) : theme.border.withOpacity(0.4),
                  ),
                  boxShadow: [
                    if (_isRunning)
                      BoxShadow(
                        color: theme.primary.withOpacity(0.12),
                        blurRadius: 32,
                        spreadRadius: 4,
                      ),
                  ],
                ),
                child: Column(
                  children: [
                    Text(
                      'CURRENT SESSION',
                      style: GoogleFonts.manrope(
                        color: theme.textSub,
                        fontSize: 11,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 1.5,
                      ),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      _formatTime(),
                      style: GoogleFonts.spaceMono(
                        fontSize: 68,
                        fontWeight: FontWeight.w900,
                        letterSpacing: -2,
                        color: theme.text,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'PEAK FOCUS',
                      style: GoogleFonts.manrope(
                        color: theme.primary,
                        fontWeight: FontWeight.w900,
                        fontSize: 11,
                        letterSpacing: 2.0,
                      ),
                    ),
                    const SizedBox(height: 18),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(6),
                      child: LinearProgressIndicator(
                        value: _progress(),
                        minHeight: 8,
                        backgroundColor: theme.surfaceVariant,
                        valueColor: AlwaysStoppedAnimation<Color>(theme.primary),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 16),

              // Action Buttons: Play/Pause and Reset
              Row(
                children: [
                  Expanded(
                    child: SizedBox(
                      height: 54,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: theme.primary,
                          foregroundColor: theme.primaryDark,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                          elevation: 0,
                        ),
                        onPressed: _toggleTimer,
                        child: Text(
                          _isRunning ? 'PAUSE SESSION' : 'START SESSION',
                          style: GoogleFonts.manrope(fontWeight: FontWeight.w900, letterSpacing: 1.5, fontSize: 13),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  SizedBox(
                    height: 54,
                    width: 54,
                    child: IconButton.filled(
                      style: IconButton.styleFrom(
                        backgroundColor: theme.surfaceVariant,
                        foregroundColor: theme.text,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                      ),
                      onPressed: _resetTimer,
                      icon: const Icon(Icons.replay, size: 24),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 20),

              // Duration Presets
              Text(
                'SESSION LENGTH',
                style: GoogleFonts.manrope(color: theme.textSub, fontSize: 11, fontWeight: FontWeight.w900, letterSpacing: 1.2),
              ),
              const SizedBox(height: 10),
              Row(
                children: _durations.map((d) {
                  final isSelected = d == _selectedMinutes;
                  return Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: ChoiceChip(
                        label: Center(child: Text('$d m')),
                        selected: isSelected,
                        selectedColor: theme.primary,
                        backgroundColor: theme.cardBg,
                        labelStyle: GoogleFonts.manrope(
                          color: isSelected ? theme.primaryDark : theme.textSub,
                          fontWeight: FontWeight.w900,
                          fontSize: 12,
                        ),
                        onSelected: (_) => _selectDuration(d),
                      ),
                    ),
                  );
                }).toList(),
              ),

              const SizedBox(height: 20),

              // Stats Grid
              Row(
                children: [
                  _buildStatTile('$_todaySessions', 'Today', theme.primary, theme),
                  const SizedBox(width: 10),
                  _buildStatTile('${_todayMinutes}m', 'Focused', theme.secondary, theme),
                  const SizedBox(width: 10),
                  _buildStatTile('$_weekSessions', 'This Week', theme.tertiary, theme),
                ],
              ),

              const SizedBox(height: 36),

              // ── SHIELD PROTECTION SECTION (1:1 Web Match) ──
              Row(
                children: [
                  Icon(Icons.shield, size: 18, color: theme.primary),
                  const SizedBox(width: 8),
                  Text(
                    'SCREEN TIME CONTROL',
                    style: GoogleFonts.manrope(
                      color: theme.textSub,
                      fontSize: 11,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 1.5,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Shield',
                    style: GoogleFonts.epilogue(
                      fontSize: 38,
                      fontWeight: FontWeight.w900,
                      height: 1.05,
                      letterSpacing: -1.0,
                      color: theme.text,
                    ),
                  ),
                  Text(
                    'Protection',
                    style: GoogleFonts.epilogue(
                      fontSize: 38,
                      fontWeight: FontWeight.w900,
                      height: 1.05,
                      letterSpacing: -1.0,
                      color: theme.primary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // Card 1: Total Screen Time Today
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: theme.cardBg,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: theme.border.withOpacity(0.4)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'TOTAL SCREEN TIME TODAY',
                              style: GoogleFonts.manrope(
                                color: theme.textSub,
                                fontSize: 10,
                                fontWeight: FontWeight.w900,
                                letterSpacing: 1.2,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.baseline,
                              textBaseline: TextBaseline.alphabetic,
                              children: [
                                Text(
                                  '2',
                                  style: GoogleFonts.epilogue(fontSize: 38, fontWeight: FontWeight.w900, color: theme.text),
                                ),
                                Text(
                                  'h ',
                                  style: GoogleFonts.epilogue(fontSize: 22, fontWeight: FontWeight.bold, color: theme.textSub),
                                ),
                                Text(
                                  '14',
                                  style: GoogleFonts.epilogue(fontSize: 38, fontWeight: FontWeight.w900, color: theme.text),
                                ),
                                Text(
                                  'm',
                                  style: GoogleFonts.epilogue(fontSize: 22, fontWeight: FontWeight.bold, color: theme.textSub),
                                ),
                              ],
                            ),
                          ],
                        ),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(
                              '65%',
                              style: GoogleFonts.epilogue(fontSize: 30, fontWeight: FontWeight.w900, color: theme.primary),
                            ),
                            Text(
                              'of daily goal',
                              style: GoogleFonts.manrope(fontSize: 10, color: theme.textSub, fontWeight: FontWeight.bold),
                            ),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(6),
                      child: LinearProgressIndicator(
                        value: 0.65,
                        minHeight: 8,
                        backgroundColor: theme.surfaceVariant,
                        valueColor: AlwaysStoppedAnimation<Color>(theme.primary),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Icon(Icons.shield, color: theme.primary, size: 18),
                        const SizedBox(width: 8),
                        RichText(
                          text: TextSpan(
                            style: GoogleFonts.manrope(fontSize: 13, color: theme.textSub),
                            children: [
                              const TextSpan(text: 'Time protected: '),
                              TextSpan(
                                text: '45m',
                                style: TextStyle(color: theme.primary, fontWeight: FontWeight.bold),
                              ),
                              const TextSpan(text: ' · Shield active'),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 14),

              // Card 2: Controlled Apps
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: theme.cardBg,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: theme.border.withOpacity(0.4)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Controlled Apps',
                          style: GoogleFonts.epilogue(fontSize: 17, fontWeight: FontWeight.w900, color: theme.text),
                        ),
                        IconButton(
                          onPressed: _showAddAppSheet,
                          icon: Icon(Icons.add, color: theme.primary, size: 20),
                          style: IconButton.styleFrom(
                            backgroundColor: theme.surfaceVariant,
                            padding: const EdgeInsets.all(8),
                            minimumSize: const Size(36, 36),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Column(
                      children: _controlledApps.asMap().entries.map((entry) {
                        return _buildAppRow(entry.value, entry.key, theme);
                      }).toList(),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 14),

              // Card 3: Momentum Shield AI
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: theme.cardBg,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: theme.primary.withOpacity(0.2)),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.psychology, color: theme.primary, size: 28),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Momentum Shield AI',
                            style: GoogleFonts.epilogue(
                              color: theme.primary,
                              fontSize: 15,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Neural network predicts impulsive scroll patterns and proactively activates protection.',
                            style: GoogleFonts.manrope(
                              color: theme.textSub,
                              fontSize: 12,
                              height: 1.45,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 40),
            ],
          ),
        );
      },
    );
  }

  Widget _buildAppRow(ControlledApp app, int index, AppTheme theme) {
    final double pct = (app.usageMins / app.limitMins).clamp(0.0, 1.0);

    return GestureDetector(
      onTap: () => _showEditAppSheet(app, index),
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: theme.surfaceVariant,
          borderRadius: BorderRadius.circular(16),
          border: app.isOverLimit ? Border.all(color: const Color(0xFFFF004F).withOpacity(0.5), width: 1.5) : null,
        ),
        child: Row(
          children: [
            Icon(app.materialIcon, color: app.iconColor, size: 24),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    app.name,
                    style: GoogleFonts.manrope(fontWeight: FontWeight.w900, fontSize: 14, color: theme.text),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    app.isOverLimit
                        ? 'Over limit! ${app.usageMins}m / ${app.limitMins}m'
                        : 'Usage: ${app.usageMins}m · Limit: ${app.limitMins}m',
                    style: GoogleFonts.manrope(
                      fontSize: 11,
                      fontWeight: app.isOverLimit ? FontWeight.w900 : FontWeight.w600,
                      color: app.isOverLimit ? const Color(0xFFF87171) : theme.textSub,
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(
              width: 75,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: pct,
                  minHeight: 6,
                  backgroundColor: theme.cardBg,
                  valueColor: AlwaysStoppedAnimation<Color>(
                    app.isOverLimit ? const Color(0xFFFF004F) : theme.primary,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatTile(String val, String label, Color color, AppTheme theme) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 16),
        decoration: BoxDecoration(
          color: theme.cardBg,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: theme.border.withOpacity(0.3)),
        ),
        child: Column(
          children: [
            Text(val, style: GoogleFonts.epilogue(fontSize: 22, fontWeight: FontWeight.w900, color: color)),
            const SizedBox(height: 4),
            Text(label.toUpperCase(), style: GoogleFonts.manrope(fontSize: 9, fontWeight: FontWeight.w900, color: theme.textSub, letterSpacing: 1.0)),
          ],
        ),
      ),
    );
  }
}
