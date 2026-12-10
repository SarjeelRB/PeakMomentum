import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../models/shield_app.dart';
import '../services/shield_service.dart';
import '../services/theme_service.dart';
import '../widgets/breathing_shield_modal.dart';
import '../widgets/pause_shield_warning_modal.dart';
import 'focus_blocked_screen.dart';

class ShieldScreen extends StatefulWidget {
  const ShieldScreen({super.key});

  @override
  State<ShieldScreen> createState() => _ShieldScreenState();
}

class _ShieldScreenState extends State<ShieldScreen> {
  @override
  Widget build(BuildContext context) {
    final theme = ThemeService.instance.current;

    return AnimatedBuilder(
      animation: Listenable.merge([ThemeService.instance, ShieldService.instance]),
      builder: (context, _) {
        final shield = ShieldService.instance;

        return Scaffold(
          backgroundColor: theme.bg,
          appBar: AppBar(
            backgroundColor: Colors.transparent,
            elevation: 0,
            leading: IconButton(
              icon: Icon(Icons.arrow_back, color: theme.text),
              onPressed: () => Navigator.pop(context),
            ),
            title: Text(
              'MOMENTUM SHIELD',
              style: GoogleFonts.epilogue(
                fontSize: 16,
                fontWeight: FontWeight.w900,
                letterSpacing: 2.0,
                color: theme.text,
              ),
            ),
            actions: [
              // Shield Status Switch
              Padding(
                padding: const EdgeInsets.only(right: 16),
                child: Center(
                  child: Switch.adaptive(
                    value: shield.isShieldActive,
                    activeColor: theme.primary,
                    onChanged: (val) {
                      shield.toggleShield(val);
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(val ? '🛡️ Shield Protection Activated' : '⏸️ Shield Paused'),
                          duration: const Duration(seconds: 1),
                        ),
                      );
                    },
                  ),
                ),
              ),
            ],
          ),
          body: ListView(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
            children: [
              // Shield Status Hero Banner
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      theme.cardBg,
                      theme.cardHighBg,
                    ],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(
                    color: shield.isShieldActive ? theme.primary.withOpacity(0.35) : theme.border,
                  ),
                  boxShadow: shield.isShieldActive
                      ? [
                          BoxShadow(
                            color: theme.primary.withOpacity(0.12),
                            blurRadius: 18,
                            spreadRadius: 2,
                          ),
                        ]
                      : null,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: theme.primary.withOpacity(0.15),
                                shape: BoxShape.circle,
                              ),
                              child: Icon(
                                shield.isShieldActive ? Icons.shield : Icons.shield_outlined,
                                color: theme.primary,
                                size: 22,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  shield.isShieldActive ? 'SHIELD ACTIVE' : 'SHIELD PAUSED',
                                  style: GoogleFonts.manrope(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w900,
                                    letterSpacing: 1.2,
                                    color: theme.primary,
                                  ),
                                ),
                                Text(
                                  'Digital Wellbeing & Friction',
                                  style: GoogleFonts.manrope(
                                    fontSize: 12,
                                    color: theme.textSub,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: shield.isShieldActive
                                ? const Color(0xFF22C55E).withOpacity(0.15)
                                : Colors.white10,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            shield.isShieldActive ? 'PROTECTED' : 'DISABLED',
                            style: GoogleFonts.manrope(
                              fontSize: 10,
                              fontWeight: FontWeight.w900,
                              color: shield.isShieldActive ? const Color(0xFF22C55E) : Colors.white54,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),

                    // Metrics Strip
                    Row(
                      children: [
                        Expanded(
                          child: Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: theme.surfaceVariant,
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '${shield.minutesSaved}m',
                                  style: GoogleFonts.epilogue(
                                    fontSize: 22,
                                    fontWeight: FontWeight.w900,
                                    color: theme.text,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  'Time Saved Today',
                                  style: GoogleFonts.manrope(fontSize: 11, color: theme.textSub),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: theme.surfaceVariant,
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '${shield.blockedAttempts}',
                                  style: GoogleFonts.epilogue(
                                    fontSize: 22,
                                    fontWeight: FontWeight.w900,
                                    color: theme.primary,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  'Impulses Blocked 🔥',
                                  style: GoogleFonts.manrope(fontSize: 11, color: theme.textSub),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 24),

              // Controlled Apps Header
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'CONTROLLED APPS',
                    style: GoogleFonts.manrope(
                      fontSize: 11,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 1.5,
                      color: theme.textSub,
                    ),
                  ),
                  TextButton.icon(
                    onPressed: () => _showAddAppDialog(context),
                    icon: Icon(Icons.add, size: 16, color: theme.primary),
                    label: Text(
                      'Add App',
                      style: GoogleFonts.manrope(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: theme.primary,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),

              // Apps List
              ...shield.apps.map((app) => _buildAppRow(context, app, theme)),

              const SizedBox(height: 16),

              // Quick Protocol Overlays (Focus Time Active & Brain Rot Warning)
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: theme.primary,
                        side: BorderSide(color: theme.primary.withOpacity(0.4)),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      ),
                      onPressed: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(builder: (_) => const FocusBlockedScreen()),
                        );
                      },
                      icon: const Icon(Icons.lock_clock_rounded, size: 18),
                      label: Text(
                        'FOCUS LOCK',
                        style: GoogleFonts.manrope(fontWeight: FontWeight.w900, fontSize: 11.5, letterSpacing: 0.8),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: theme.secondary,
                        side: BorderSide(color: theme.secondary.withOpacity(0.4)),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      ),
                      onPressed: () => PauseShieldWarningModal.show(context),
                      icon: const Icon(Icons.warning_amber_rounded, size: 18),
                      label: Text(
                        'BRAIN ROT',
                        style: GoogleFonts.manrope(fontWeight: FontWeight.w900, fontSize: 11.5, letterSpacing: 0.8),
                      ),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 20),

              // Smart Friction Info Card
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: theme.cardBg,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: theme.border),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('🧠', style: TextStyle(fontSize: 24)),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'The "One Sec" Habit Psychology',
                            style: GoogleFonts.epilogue(
                              fontWeight: FontWeight.w900,
                              fontSize: 14,
                              color: theme.text,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Adding intentional 10-second breath delay breaks the subconscious dopamine loop. Test the barrier anytime using the button on each app.',
                            style: GoogleFonts.manrope(
                              fontSize: 12,
                              color: theme.textSub,
                              height: 1.45,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
            ],
          ),
        );
      },
    );
  }

  Widget _buildAppRow(BuildContext context, ShieldApp app, dynamic theme) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.cardBg,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: app.isOverLimit
              ? const Color(0xFFFF4D4D).withOpacity(0.5)
              : theme.border.withOpacity(0.5),
        ),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Text(app.icon, style: const TextStyle(fontSize: 26)),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          app.name,
                          style: GoogleFonts.manrope(
                            fontWeight: FontWeight.w900,
                            fontSize: 15,
                            color: theme.text,
                          ),
                        ),
                        if (app.isHardLocked) ...[
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: const Color(0xFFFF4D4D).withOpacity(0.2),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              'LOCKED',
                              style: GoogleFonts.manrope(
                                fontSize: 9,
                                fontWeight: FontWeight.w900,
                                color: const Color(0xFFFF4D4D),
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(
                      'Usage: ${app.usageMinutes}m / ${app.dailyLimitMinutes}m · ${app.openCount}/${app.maxOpens} opens',
                      style: GoogleFonts.manrope(
                        fontSize: 12,
                        color: app.isOverLimit ? const Color(0xFFFF4D4D) : theme.textSub,
                        fontWeight: app.isOverLimit ? FontWeight.bold : FontWeight.normal,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                icon: Icon(Icons.tune, size: 20, color: theme.textSub),
                onPressed: () => _showAppConfigSheet(context, app),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Progress Bar
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: app.usagePercent,
              minHeight: 6,
              backgroundColor: theme.surfaceVariant,
              valueColor: AlwaysStoppedAnimation<Color>(
                app.isOverLimit ? const Color(0xFFFF4D4D) : theme.primary,
              ),
            ),
          ),
          const SizedBox(height: 12),

          // Actions row
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '${app.delaySeconds}s delay · ${app.sessionLimitMinutes}m limit',
                style: GoogleFonts.manrope(
                  fontSize: 11,
                  color: theme.textSub,
                  fontWeight: FontWeight.w600,
                ),
              ),
              ElevatedButton.icon(
                onPressed: () => BreathingShieldModal.show(context, app),
                icon: const Icon(Icons.play_arrow, size: 14),
                label: const Text('Test Shield'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: theme.surfaceVariant,
                  foregroundColor: theme.primary,
                  elevation: 0,
                  textStyle: GoogleFonts.manrope(fontSize: 11, fontWeight: FontWeight.bold),
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _showAppConfigSheet(BuildContext context, ShieldApp app) {
    final theme = ThemeService.instance.current;
    int limit = app.dailyLimitMinutes;
    int opens = app.maxOpens;
    int delay = app.delaySeconds;
    int session = app.sessionLimitMinutes;
    bool hardLock = app.isHardLocked;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) {
          return Container(
            decoration: BoxDecoration(
              color: theme.cardBg,
              borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
              border: Border(top: BorderSide(color: theme.border)),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
            child: SafeArea(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 36,
                      height: 4,
                      decoration: BoxDecoration(
                        color: theme.textSub.withOpacity(0.3),
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Text(app.icon, style: const TextStyle(fontSize: 28)),
                      const SizedBox(width: 10),
                      Text(
                        '${app.name} Limits',
                        style: GoogleFonts.epilogue(
                          fontSize: 20,
                          fontWeight: FontWeight.w900,
                          color: theme.text,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),

                  // Daily Time Limit
                  _buildStepperRow(
                    title: 'Daily Screen Time Limit',
                    value: '$limit min',
                    onMinus: () => setModalState(() {
                      if (limit > 5) limit -= 5;
                    }),
                    onPlus: () => setModalState(() => limit += 5),
                    theme: theme,
                  ),
                  const SizedBox(height: 14),

                  // Open Limits
                  _buildStepperRow(
                    title: 'Max Opens Per Day',
                    value: '$opens times',
                    onMinus: () => setModalState(() {
                      if (opens > 1) opens -= 1;
                    }),
                    onPlus: () => setModalState(() => opens += 1),
                    theme: theme,
                  ),
                  const SizedBox(height: 14),

                  // Friction Breathing Delay
                  _buildStepperRow(
                    title: 'Breathing Pause Delay',
                    value: '$delay sec',
                    onMinus: () => setModalState(() {
                      if (delay > 5) delay -= 5;
                    }),
                    onPlus: () => setModalState(() => delay += 5),
                    theme: theme,
                  ),
                  const SizedBox(height: 14),

                  // Session Limit
                  _buildStepperRow(
                    title: 'Re-shield after session',
                    value: '$session min',
                    onMinus: () => setModalState(() {
                      if (session > 1) session -= 1;
                    }),
                    onPlus: () => setModalState(() => session += 1),
                    theme: theme,
                  ),
                  const SizedBox(height: 16),

                  // Hard Lock Toggle
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: theme.surfaceVariant,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '🔒 Complete Hard Lock',
                              style: GoogleFonts.manrope(
                                fontWeight: FontWeight.bold,
                                fontSize: 13,
                                color: theme.text,
                              ),
                            ),
                            Text(
                              'Cannot open app at all',
                              style: GoogleFonts.manrope(fontSize: 11, color: theme.textSub),
                            ),
                          ],
                        ),
                        Switch.adaptive(
                          value: hardLock,
                          activeColor: const Color(0xFFFF4D4D),
                          onChanged: (val) => setModalState(() => hardLock = val),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 24),

                  // Save button
                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: theme.primary,
                        foregroundColor: theme.primaryDark,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                      ),
                      onPressed: () {
                        final updated = app.copyWith(
                          dailyLimitMinutes: limit,
                          maxOpens: opens,
                          delaySeconds: delay,
                          sessionLimitMinutes: session,
                          isHardLocked: hardLock,
                        );
                        ShieldService.instance.updateApp(updated);
                        Navigator.pop(ctx);
                      },
                      child: Text(
                        'SAVE SHIELD SETTINGS',
                        style: GoogleFonts.manrope(fontWeight: FontWeight.w900, fontSize: 13),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildStepperRow({
    required String title,
    required String value,
    required VoidCallback onMinus,
    required VoidCallback onPlus,
    required dynamic theme,
  }) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          title,
          style: GoogleFonts.manrope(fontSize: 13, fontWeight: FontWeight.bold, color: theme.text),
        ),
        Row(
          children: [
            IconButton(
              icon: Icon(Icons.remove, size: 16, color: theme.text),
              onPressed: onMinus,
              style: IconButton.styleFrom(
                backgroundColor: theme.surfaceVariant,
                padding: EdgeInsets.zero,
                minimumSize: const Size(28, 28),
              ),
            ),
            Container(
              constraints: const BoxConstraints(minWidth: 64),
              alignment: Alignment.center,
              child: Text(
                value,
                style: GoogleFonts.manrope(
                  fontWeight: FontWeight.w900,
                  fontSize: 13,
                  color: theme.primary,
                ),
              ),
            ),
            IconButton(
              icon: Icon(Icons.add, size: 16, color: theme.primaryDark),
              onPressed: onPlus,
              style: IconButton.styleFrom(
                backgroundColor: theme.primary,
                padding: EdgeInsets.zero,
                minimumSize: const Size(28, 28),
              ),
            ),
          ],
        ),
      ],
    );
  }

  void _showAddAppDialog(BuildContext context) {
    final theme = ThemeService.instance.current;
    final nameController = TextEditingController();
    String icon = '📱';

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: theme.cardBg,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          'Add Controlled App',
          style: GoogleFonts.epilogue(fontWeight: FontWeight.w900, color: theme.text),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameController,
              decoration: InputDecoration(
                hintText: 'App name (e.g. Reddit, Discord)',
                hintStyle: TextStyle(color: theme.textSub),
                filled: true,
                fillColor: theme.surfaceVariant,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text('Cancel', style: TextStyle(color: theme.textSub)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: theme.primary,
              foregroundColor: theme.primaryDark,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            onPressed: () {
              final name = nameController.text.trim();
              if (name.isNotEmpty) {
                ShieldService.instance.addApp(
                  ShieldApp(
                    id: name.toLowerCase().replaceAll(' ', '_'),
                    name: name,
                    icon: icon,
                    dailyLimitMinutes: 30,
                  ),
                );
                Navigator.pop(ctx);
              }
            },
            child: const Text('Add App'),
          ),
        ],
      ),
    );
  }
}
