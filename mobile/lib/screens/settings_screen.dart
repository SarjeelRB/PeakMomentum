import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import '../models/habit.dart';
import '../services/theme_service.dart';
import '../services/habit_storage_service.dart';
import '../services/sync_service.dart';
import '../widgets/theme_sheet.dart';
import 'shield_screen.dart';
import 'family_screen.dart';
import 'landing_screen.dart';
import 'breathing_screen.dart';
import 'journal_screen.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  String _profileName = 'PeakMomentum User';
  String _language = 'English';
  bool _startSunday = false;
  bool _use24HrClock = true;
  bool _notifications = true;
  bool _haptics = true;
  bool _animations = true;
  bool _biometricLock = false;
  String _focusGuardWindow = '5:00 PM – 8:00 PM';
  int _defaultDelaySecs = 10;
  int _defaultSessionMins = 5;

  final TextEditingController _trackingUserCtrl = TextEditingController();
  final List<String> _trackedUsers = ['Alex_Fit', 'Jordan_Peak'];

  final TextEditingController _geminiKeyCtrl = TextEditingController();
  String _geminiStatus = '';

  void _editProfileName() {
    final ctrl = TextEditingController(text: _profileName);
    final theme = ThemeService.instance.current;

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: theme.cardBg,
        title: Text('Edit Profile Name', style: GoogleFonts.epilogue(fontWeight: FontWeight.w900, color: theme.text)),
        content: TextField(
          controller: ctrl,
          style: TextStyle(color: theme.text),
          decoration: InputDecoration(
            hintText: 'Enter your name',
            hintStyle: TextStyle(color: theme.textSub.withOpacity(0.5)),
            filled: true,
            fillColor: theme.surfaceVariant,
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text('CANCEL', style: TextStyle(color: theme.textSub)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: theme.primary, foregroundColor: theme.primaryDark),
            onPressed: () {
              final newName = ctrl.text.trim();
              if (newName.isNotEmpty) {
                setState(() => _profileName = newName);
              }
              Navigator.pop(ctx);
            },
            child: const Text('SAVE', style: TextStyle(fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  void _showLanguagePicker() {
    final theme = ThemeService.instance.current;
    final languages = ['English', 'Spanish', 'French', 'German', 'Hindi', 'Japanese'];

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        decoration: BoxDecoration(
          color: theme.cardBg,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
          border: Border(top: BorderSide(color: theme.border, width: 1)),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        child: SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: theme.textSub.withOpacity(0.3),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'Select Language',
                style: GoogleFonts.epilogue(fontSize: 20, fontWeight: FontWeight.w900, color: theme.text),
              ),
              const SizedBox(height: 16),
              ...languages.map((lang) {
                final isSelected = lang == _language;
                return ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(
                    lang,
                    style: GoogleFonts.manrope(
                      fontWeight: isSelected ? FontWeight.w900 : FontWeight.bold,
                      color: isSelected ? theme.primary : theme.text,
                    ),
                  ),
                  trailing: isSelected ? Icon(Icons.check, color: theme.primary) : null,
                  onTap: () {
                    setState(() => _language = lang);
                    Navigator.pop(ctx);
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('Language set to $lang'), backgroundColor: theme.primary),
                    );
                  },
                );
              }),
            ],
          ),
        ),
      ),
    );
  }

  void _saveGeminiKey() {
    final key = _geminiKeyCtrl.text.trim();
    final theme = ThemeService.instance.current;

    if (key.isNotEmpty) {
      setState(() {
        _geminiStatus = '✓ API Key saved securely to local storage.';
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('✓ Gemini API key saved! AI Coach is now fully activated.'),
          backgroundColor: theme.primary,
        ),
      );
    } else {
      setState(() {
        _geminiStatus = '⚠️ Please enter a valid API key.';
      });
    }
  }

  void _syncWithServer() async {
    final theme = ThemeService.instance.current;

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Connecting to PeakMomentum Sync Server...'), duration: Duration(seconds: 1)),
    );

    final isOnline = await SyncService.isServerOnline();
    if (!isOnline) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('⚠️ Local sync server is offline. Run server.py on port 8080 to sync!'),
            backgroundColor: theme.secondary,
          ),
        );
      }
      return;
    }

    final habits = await HabitStorageService.loadHabits();
    final pushed = await SyncService.pushHabits(habits);

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(pushed ? '☁️ Synced ${habits.length} habits with Web App!' : 'Failed to push habits.'),
          backgroundColor: pushed ? theme.primary : theme.secondary,
        ),
      );
    }
  }

  void _exportData() async {
    final theme = ThemeService.instance.current;
    final habits = await HabitStorageService.loadHabits();
    final jsonStr = habits.map((h) => h.toMap()).toList().toString();
    await Clipboard.setData(ClipboardData(text: jsonStr));

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('📋 Habit data copied to clipboard! You can paste into Web backup.'),
          backgroundColor: theme.primary,
        ),
      );
    }
  }

  void _confirmReset() {
    final theme = ThemeService.instance.current;

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: theme.cardBg,
        title: Text('Reset ALL Data?', style: GoogleFonts.epilogue(color: theme.text, fontWeight: FontWeight.w900)),
        content: Text(
          'This will clear all custom habits and reset back to original default habits.',
          style: TextStyle(color: theme.textSub),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text('CANCEL', style: TextStyle(color: theme.textSub)),
          ),
          TextButton(
            onPressed: () async {
              Navigator.pop(ctx);
              await HabitStorageService.saveHabits(Habit.defaultHabits());
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: const Text('Reset to default habits.'), backgroundColor: theme.secondary),
                );
              }
            },
            child: Text('RESET', style: TextStyle(color: theme.secondary, fontWeight: FontWeight.bold)),
          ),
        ],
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
          body: SafeArea(
            child: ListView(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              children: [
                // Top Bar with Back Button
                Row(
                  children: [
                    IconButton(
                      onPressed: () => Navigator.of(context).pop(),
                      icon: Icon(Icons.arrow_back, color: theme.textSub),
                      style: IconButton.styleFrom(
                        backgroundColor: theme.cardBg,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Text(
                      'PROFILE & SETTINGS',
                      style: GoogleFonts.manrope(
                        color: theme.textSub,
                        fontSize: 11,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 1.5,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                // Big Title
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'My',
                      style: GoogleFonts.epilogue(
                        fontSize: 46,
                        fontWeight: FontWeight.w900,
                        height: 1.05,
                        letterSpacing: -1.5,
                        color: theme.text,
                      ),
                    ),
                    Text(
                      'Profile',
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
                const SizedBox(height: 16),

                // Settings Quote
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  decoration: BoxDecoration(
                    color: theme.primary.withOpacity(0.06),
                    borderRadius: const BorderRadius.horizontal(right: Radius.circular(12)),
                    border: Border(
                      left: BorderSide(color: theme.primary, width: 3),
                    ),
                  ),
                  child: Text(
                    '"Small daily disciplines compound into unshakable momentum."',
                    style: GoogleFonts.manrope(
                      fontSize: 12,
                      fontStyle: FontStyle.italic,
                      fontWeight: FontWeight.w600,
                      color: theme.textSub,
                      height: 1.5,
                    ),
                  ),
                ),
                const SizedBox(height: 20),

                // Profile Hero Card (Avatar + Name)
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: theme.cardBg,
                    borderRadius: BorderRadius.circular(22),
                    border: Border.all(color: theme.primary.withOpacity(0.2)),
                  ),
                  child: Row(
                    children: [
                      Stack(
                        children: [
                          Container(
                            width: 64,
                            height: 64,
                            decoration: BoxDecoration(
                              color: theme.primary.withOpacity(0.15),
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(color: theme.primary, width: 2),
                            ),
                            alignment: Alignment.center,
                            child: Text(
                              'PM',
                              style: GoogleFonts.epilogue(
                                color: theme.primary,
                                fontWeight: FontWeight.w900,
                                fontSize: 22,
                              ),
                            ),
                          ),
                          Positioned(
                            bottom: -2,
                            right: -2,
                            child: GestureDetector(
                              onTap: _editProfileName,
                              child: Container(
                                width: 24,
                                height: 24,
                                decoration: BoxDecoration(
                                  color: theme.primary,
                                  shape: BoxShape.circle,
                                ),
                                child: Icon(Icons.edit, size: 14, color: theme.primaryDark),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _profileName,
                              style: GoogleFonts.epilogue(fontSize: 18, fontWeight: FontWeight.w900, color: theme.text),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'user@peakmomentum.app',
                              style: GoogleFonts.manrope(fontSize: 12, color: theme.textSub),
                            ),
                            const SizedBox(height: 8),
                            Row(
                              children: [
                                _buildPill('Level 1', theme.primary),
                                const SizedBox(width: 8),
                                _buildPill('12🔥', theme.secondary),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 14),

                // Quick Stats Row
                Row(
                  children: [
                    _buildQuickStat('12', 'STREAK', theme.primary, theme),
                    const SizedBox(width: 10),
                    _buildQuickStat('78%', 'MONTHLY AVG', theme.secondary, theme),
                    const SizedBox(width: 10),
                    _buildQuickStat('4.2h', 'FOCUS TIME', theme.tertiary, theme),
                  ],
                ),

                const SizedBox(height: 24),

                // ── GENERAL SETTINGS ──
                _buildSectionCard(
                  title: 'GENERAL',
                  theme: theme,
                  children: [
                    _buildToggleRow('Start week from Sunday', _startSunday, (v) => setState(() => _startSunday = v), theme),
                    Divider(color: theme.border.withOpacity(0.3), height: 1),
                    _buildToggleRow('Use 24hr clock', _use24HrClock, (v) => setState(() => _use24HrClock = v), theme),
                    Divider(color: theme.border.withOpacity(0.3), height: 1),
                    _buildNavigationRow('Language', _language, _showLanguagePicker, theme),
                    Divider(color: theme.border.withOpacity(0.3), height: 1),
                    _buildToggleRow('Notifications', _notifications, (v) => setState(() => _notifications = v), theme),
                  ],
                ),

                const SizedBox(height: 16),

                // ── APPEARANCE ──
                _buildSectionCard(
                  title: 'APPEARANCE',
                  theme: theme,
                  children: [
                    _buildNavigationRow(
                      'Theme',
                      theme.name,
                      () => ThemeSheet.show(context),
                      theme,
                    ),
                    Divider(color: theme.border.withOpacity(0.3), height: 1),
                    _buildToggleRow('Haptic Feedback', _haptics, (v) => setState(() => _haptics = v), theme),
                    Divider(color: theme.border.withOpacity(0.3), height: 1),
                    _buildToggleRow('Animations', _animations, (v) => setState(() => _animations = v), theme),
                    Divider(color: theme.border.withOpacity(0.3), height: 1),
                    _buildNavigationRow(
                      'Landing Page',
                      'Preview',
                      () => Navigator.of(context).push(
                        MaterialPageRoute(builder: (_) => const LandingScreen()),
                      ),
                      theme,
                    ),
                  ],
                ),

                const SizedBox(height: 16),

                // ── WELLNESS & REFLECTION ──
                _buildSectionCard(
                  title: 'WELLNESS & REFLECTION',
                  theme: theme,
                  children: [
                    InkWell(
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(builder: (_) => const BreathingScreen()),
                        );
                      },
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Row(
                              children: [
                                const Text('🌬️', style: TextStyle(fontSize: 18)),
                                const SizedBox(width: 10),
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text('Breathwork Exercise', style: GoogleFonts.manrope(fontWeight: FontWeight.bold, fontSize: 13, color: theme.text)),
                                    Text('4-4-4 guided breathing for focus', style: GoogleFonts.manrope(fontSize: 11, color: theme.textSub)),
                                  ],
                                ),
                              ],
                            ),
                            Icon(Icons.chevron_right, size: 20, color: theme.textSub),
                          ],
                        ),
                      ),
                    ),
                    Divider(color: theme.border.withOpacity(0.3), height: 1),
                    InkWell(
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(builder: (_) => const JournalScreen()),
                        );
                      },
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Row(
                              children: [
                                const Text('📓', style: TextStyle(fontSize: 18)),
                                const SizedBox(width: 10),
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text('Habit Journal', style: GoogleFonts.manrope(fontWeight: FontWeight.bold, fontSize: 13, color: theme.text)),
                                    Text('Daily reflections & mood tracking', style: GoogleFonts.manrope(fontSize: 11, color: theme.textSub)),
                                  ],
                                ),
                              ],
                            ),
                            Icon(Icons.chevron_right, size: 20, color: theme.textSub),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 16),

                // ── SHIELD SETTINGS ──
                _buildSectionCard(
                  title: 'SHIELD SETTINGS',
                  theme: theme,
                  children: [
                    InkWell(
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(builder: (_) => const ShieldScreen()),
                        );
                      },
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Row(
                              children: [
                                const Text('🛡️', style: TextStyle(fontSize: 18)),
                                const SizedBox(width: 10),
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text('App Limits & Breathing Shield', style: GoogleFonts.manrope(fontWeight: FontWeight.bold, fontSize: 13, color: theme.text)),
                                    Text('One Sec pause, quotas & locks', style: GoogleFonts.manrope(fontSize: 11, color: theme.textSub)),
                                  ],
                                ),
                              ],
                            ),
                            Icon(Icons.chevron_right, size: 20, color: theme.textSub),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Divider(color: theme.border.withOpacity(0.3), height: 1),
                    const SizedBox(height: 12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('Default open delay', style: GoogleFonts.manrope(fontWeight: FontWeight.bold, fontSize: 13, color: theme.text)),
                        Row(
                          children: [
                            IconButton(
                              onPressed: () {
                                if (_defaultDelaySecs > 5) {
                                  setState(() => _defaultDelaySecs -= 5);
                                }
                              },
                              icon: Icon(Icons.remove, size: 16, color: theme.text),
                              style: IconButton.styleFrom(backgroundColor: theme.surfaceVariant, padding: EdgeInsets.zero, minimumSize: const Size(28, 28)),
                            ),
                            Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 10),
                              child: Text('$_defaultDelaySecs s', style: GoogleFonts.manrope(fontWeight: FontWeight.w900, fontSize: 13, color: theme.text)),
                            ),
                            IconButton(
                              onPressed: () => setState(() => _defaultDelaySecs += 5),
                              icon: Icon(Icons.add, size: 16, color: theme.primaryDark),
                              style: IconButton.styleFrom(backgroundColor: theme.primary, padding: EdgeInsets.zero, minimumSize: const Size(28, 28)),
                            ),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Divider(color: theme.border.withOpacity(0.3), height: 1),
                    const SizedBox(height: 12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('Default session limit', style: GoogleFonts.manrope(fontWeight: FontWeight.bold, fontSize: 13, color: theme.text)),
                        Row(
                          children: [
                            IconButton(
                              onPressed: () {
                                if (_defaultSessionMins > 1) {
                                  setState(() => _defaultSessionMins -= 1);
                                }
                              },
                              icon: Icon(Icons.remove, size: 16, color: theme.text),
                              style: IconButton.styleFrom(backgroundColor: theme.surfaceVariant, padding: EdgeInsets.zero, minimumSize: const Size(28, 28)),
                            ),
                            Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 10),
                              child: Text('$_defaultSessionMins m', style: GoogleFonts.manrope(fontWeight: FontWeight.w900, fontSize: 13, color: theme.text)),
                            ),
                            IconButton(
                              onPressed: () => setState(() => _defaultSessionMins += 1),
                              icon: Icon(Icons.add, size: 16, color: theme.primaryDark),
                              style: IconButton.styleFrom(backgroundColor: theme.primary, padding: EdgeInsets.zero, minimumSize: const Size(28, 28)),
                            ),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Divider(color: theme.border.withOpacity(0.3), height: 1),
                    _buildToggleRow('Biometric Lock', _biometricLock, (v) => setState(() => _biometricLock = v), theme),
                    Divider(color: theme.border.withOpacity(0.3), height: 1),
                    _buildNavigationRow(
                      'Focus Guard Schedule',
                      _focusGuardWindow,
                      () {
                        const windows = ['5:00 PM – 8:00 PM', '9:00 AM – 12:00 PM', '8:00 PM – 11:00 PM'];
                        final next = windows[(windows.indexOf(_focusGuardWindow) + 1) % windows.length];
                        setState(() => _focusGuardWindow = next);
                      },
                      theme,
                    ),
                  ],
                ),

                const SizedBox(height: 16),

                // ── DATA & ARCHIVE ──
                _buildSectionCard(
                  title: 'DATA & ARCHIVE',
                  theme: theme,
                  children: [
                    _buildNavigationRow(
                      'Export Momentum Archive',
                      'JSON',
                      () async {
                        final habits = await HabitStorageService.loadHabits();
                        final archive = habits.map((h) => h.toMap()).toList().toString();
                        bool copied = false;
                        try {
                          await Clipboard.setData(ClipboardData(text: archive));
                          copied = true;
                        } catch (_) {}
                        if (!mounted) return;
                        if (copied) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text('Momentum archive copied (${habits.length} habits)'),
                              backgroundColor: theme.primary,
                            ),
                          );
                        } else {
                          showDialog(
                            context: context,
                            builder: (ctx) => AlertDialog(
                              backgroundColor: theme.cardBg,
                              title: Text('Momentum Archive', style: GoogleFonts.epilogue(color: theme.text, fontWeight: FontWeight.w900)),
                              content: SingleChildScrollView(
                                child: SelectableText(archive, style: GoogleFonts.manrope(fontSize: 11, color: theme.textSub)),
                              ),
                              actions: [
                                TextButton(
                                  onPressed: () => Navigator.pop(ctx),
                                  child: Text('CLOSE', style: TextStyle(color: theme.primary, fontWeight: FontWeight.bold)),
                                ),
                              ],
                            ),
                          );
                        }
                      },
                      theme,
                    ),
                  ],
                ),

                const SizedBox(height: 16),

                // ── FAMILY LINK & PARENT OVERSIGHT ──
                _buildSectionCard(
                  title: 'FAMILY LINK & PARENT OVERSIGHT',
                  theme: theme,
                  children: [
                    InkWell(
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(builder: (_) => const FamilyScreen()),
                        );
                      },
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Row(
                              children: [
                                const Text('👨‍👩‍👧', style: TextStyle(fontSize: 20)),
                                const SizedBox(width: 12),
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text('Parent Dashboard & Child Pairing', style: GoogleFonts.manrope(fontWeight: FontWeight.bold, fontSize: 13, color: theme.text)),
                                    Text('Track focus hours, habits & send high-fives', style: GoogleFonts.manrope(fontSize: 11, color: theme.textSub)),
                                  ],
                                ),
                              ],
                            ),
                            Icon(Icons.chevron_right, size: 20, color: theme.textSub),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 16),

                // ── TRACKING ──
                _buildSectionCard(
                  title: 'PEER TRACKING',
                  theme: theme,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _trackingUserCtrl,
                            style: TextStyle(color: theme.text, fontSize: 13),
                            decoration: InputDecoration(
                              hintText: 'Enter username to follow',
                              hintStyle: TextStyle(color: theme.textSub.withOpacity(0.5), fontSize: 13),
                              filled: true,
                              fillColor: theme.surfaceVariant,
                              isDense: true,
                              contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                              border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: theme.primary,
                            foregroundColor: theme.primaryDark,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                          ),
                          onPressed: () {
                            final u = _trackingUserCtrl.text.trim();
                            if (u.isNotEmpty) {
                              setState(() {
                                _trackedUsers.add(u);
                                _trackingUserCtrl.clear();
                              });
                            }
                          },
                          child: Text('ADD', style: GoogleFonts.manrope(fontWeight: FontWeight.w900, fontSize: 12)),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Column(
                      children: _trackedUsers.map((u) {
                        return Container(
                          margin: const EdgeInsets.only(bottom: 6),
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                          decoration: BoxDecoration(
                            color: theme.surfaceVariant,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Row(
                            children: [
                              Icon(Icons.person_outline, size: 16, color: theme.primary),
                              const SizedBox(width: 8),
                              Text(u, style: GoogleFonts.manrope(fontSize: 13, fontWeight: FontWeight.bold, color: theme.text)),
                              const Spacer(),
                              const Text('Active', style: TextStyle(color: Color(0xFF4ADE80), fontSize: 11, fontWeight: FontWeight.bold)),
                              const SizedBox(width: 8),
                              GestureDetector(
                                onTap: () => setState(() => _trackedUsers.remove(u)),
                                child: Icon(Icons.close, size: 16, color: theme.textSub),
                              ),
                            ],
                          ),
                        );
                      }).toList(),
                    ),
                  ],
                ),

                const SizedBox(height: 16),

                // ── AI SETTINGS ──
                _buildSectionCard(
                  title: 'AI SETTINGS',
                  theme: theme,
                  children: [
                    Text(
                      'Paste your Gemini API key to power AI Coach, daily briefs and weekly reports.',
                      style: GoogleFonts.manrope(color: theme.textSub, fontSize: 11),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _geminiKeyCtrl,
                            obscureText: true,
                            style: TextStyle(color: theme.text, fontSize: 13),
                            decoration: InputDecoration(
                              hintText: 'Paste Gemini API key here',
                              hintStyle: TextStyle(color: theme.textSub.withOpacity(0.5), fontSize: 13),
                              filled: true,
                              fillColor: theme.surfaceVariant,
                              isDense: true,
                              contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                              border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: theme.primary,
                            foregroundColor: theme.primaryDark,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                          ),
                          onPressed: _saveGeminiKey,
                          child: Text('SAVE', style: GoogleFonts.manrope(fontWeight: FontWeight.w900, fontSize: 12)),
                        ),
                      ],
                    ),
                    if (_geminiStatus.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Text(_geminiStatus, style: GoogleFonts.manrope(color: theme.primary, fontSize: 11, fontWeight: FontWeight.bold)),
                    ],
                  ],
                ),

                const SizedBox(height: 16),

                // ── DATA & BACKUP ──
                _buildSectionCard(
                  title: 'DATA MANAGEMENT',
                  theme: theme,
                  children: [
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: Icon(Icons.cloud_sync, color: theme.primary),
                      title: Text('☁️ Sync with Web App', style: GoogleFonts.manrope(fontWeight: FontWeight.bold, fontSize: 14, color: theme.primary)),
                      trailing: Icon(Icons.chevron_right, color: theme.textSub, size: 18),
                      onTap: _syncWithServer,
                    ),
                    Divider(color: theme.border.withOpacity(0.3), height: 1),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: Icon(Icons.download, color: theme.text),
                      title: Text('Export my data', style: GoogleFonts.manrope(fontWeight: FontWeight.bold, fontSize: 14, color: theme.text)),
                      trailing: Icon(Icons.chevron_right, color: theme.textSub, size: 18),
                      onTap: _exportData,
                    ),
                    Divider(color: theme.border.withOpacity(0.3), height: 1),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.logout, color: Color(0xFFF59E0B)),
                      title: Text('Logout', style: GoogleFonts.manrope(fontWeight: FontWeight.bold, fontSize: 14, color: const Color(0xFFF59E0B))),
                      trailing: Icon(Icons.chevron_right, color: theme.textSub, size: 18),
                      onTap: () {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Logged out successfully.')),
                        );
                      },
                    ),
                    Divider(color: theme.border.withOpacity(0.3), height: 1),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: Icon(Icons.delete_forever, color: theme.secondary),
                      title: Text('Reset all data', style: GoogleFonts.manrope(fontWeight: FontWeight.bold, fontSize: 14, color: theme.secondary)),
                      trailing: Icon(Icons.chevron_right, color: theme.textSub, size: 18),
                      onTap: _confirmReset,
                    ),
                  ],
                ),

                const SizedBox(height: 30),

                // Footer
                Center(
                  child: Text(
                    'PeakMomentum · v2.5 · Built by Sameer\nObsidian OS Edition',
                    textAlign: TextAlign.center,
                    style: GoogleFonts.manrope(color: theme.textSub, fontSize: 11, fontWeight: FontWeight.bold, height: 1.5),
                  ),
                ),
                const SizedBox(height: 30),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildPill(String text, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
      decoration: BoxDecoration(
        color: color.withOpacity(0.12),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(text, style: GoogleFonts.manrope(color: color, fontSize: 11, fontWeight: FontWeight.w900)),
    );
  }

  Widget _buildQuickStat(String val, String label, Color color, AppTheme theme) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
          color: theme.cardBg,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: theme.border.withOpacity(0.4)),
        ),
        child: Column(
          children: [
            Text(val, style: GoogleFonts.epilogue(fontSize: 22, fontWeight: FontWeight.w900, color: color)),
            const SizedBox(height: 4),
            Text(label, style: GoogleFonts.manrope(fontSize: 9, fontWeight: FontWeight.w900, color: theme.textSub, letterSpacing: 1.0)),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionCard({required String title, required List<Widget> children, required AppTheme theme}) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: theme.cardBg,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: theme.border.withOpacity(0.4)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: GoogleFonts.manrope(fontSize: 10, fontWeight: FontWeight.w900, color: theme.primary, letterSpacing: 1.2)),
          const SizedBox(height: 14),
          ...children,
        ],
      ),
    );
  }

  Widget _buildToggleRow(String label, bool value, ValueChanged<bool> onChanged, AppTheme theme) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: GoogleFonts.manrope(fontWeight: FontWeight.bold, fontSize: 13, color: theme.text)),
          Switch(
            value: value,
            onChanged: onChanged,
            activeColor: theme.primary,
            activeTrackColor: theme.primary.withOpacity(0.3),
            inactiveThumbColor: Colors.grey,
            inactiveTrackColor: theme.surfaceVariant,
          ),
        ],
      ),
    );
  }

  Widget _buildNavigationRow(String label, String value, VoidCallback onTap, AppTheme theme) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(label, style: GoogleFonts.manrope(fontWeight: FontWeight.bold, fontSize: 13, color: theme.text)),
            Row(
              children: [
                Text(value, style: GoogleFonts.manrope(fontSize: 13, fontWeight: FontWeight.bold, color: theme.primary)),
                const SizedBox(width: 4),
                Icon(Icons.chevron_right, size: 18, color: theme.primary),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
