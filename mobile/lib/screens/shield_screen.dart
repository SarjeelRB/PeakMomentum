import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../models/shield_app.dart';
import '../services/shield_service.dart';
import '../services/theme_service.dart';
import '../widgets/pause_shield_warning_modal.dart';
import 'focus_blocked_screen.dart';
import 'shield_permissions_screen.dart';

class ShieldScreen extends StatefulWidget {
  const ShieldScreen({super.key});

  @override
  State<ShieldScreen> createState() => _ShieldScreenState();
}

class _ShieldScreenState extends State<ShieldScreen> with WidgetsBindingObserver {
  bool _hasPermissions = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _refreshState();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _refreshState();
    }
  }

  Future<void> _refreshState() async {
    final shield = ShieldService.instance;
    if (!shield.isSupported) return;
    await shield.refreshUsageToday();
    final ok = await shield.hasAllRequiredPermissions();
    if (mounted) {
      setState(() => _hasPermissions = ok);
    }
  }

  Future<void> _handleMasterToggle(bool val) async {
    final shield = ShieldService.instance;
    if (!shield.isSupported) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Not supported on this platform')),
      );
      return;
    }

    if (val) {
      final ok = await shield.hasAllRequiredPermissions();
      if (!ok && mounted) {
        final granted = await Navigator.of(context).push<bool>(
          MaterialPageRoute(builder: (_) => const ShieldPermissionsScreen()),
        );
        await _refreshState();
        if (granted != true && !(await shield.hasAllRequiredPermissions())) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Grant required permissions to activate Shield')),
            );
          }
          return;
        }
      }
    }

    await shield.toggleShield(val);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(val ? '🛡️ Shield Protection Activated' : '⏸️ Shield Paused'),
        duration: const Duration(seconds: 1),
      ),
    );
  }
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
            title: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                'MOMENTUM SHIELD',
                style: GoogleFonts.epilogue(
                  fontSize: 16,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1.4,
                  color: theme.text,
                ),
              ),
            ),
            actions: [
              if (shield.isSupported)
                IconButton(
                  icon: Icon(
                    _hasPermissions ? Icons.verified_user_outlined : Icons.gpp_maybe_outlined,
                    color: _hasPermissions ? theme.textSub : const Color(0xFFFF4D4D),
                  ),
                  tooltip: 'Shield Permissions',
                  onPressed: () async {
                    await Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => const ShieldPermissionsScreen()),
                    );
                    await _refreshState();
                  },
                ),
              // Shield Status Switch
              Padding(
                padding: const EdgeInsets.only(right: 16),
                child: Center(
                  child: Switch.adaptive(
                    value: shield.isShieldActive,
                    activeColor: theme.primary,
                    onChanged: _handleMasterToggle,
                  ),
                ),
              ),
            ],
          ),
          body: RefreshIndicator(
            onRefresh: _refreshState,
            child: ListView(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              children: [
                if (!shield.isSupported)
                  Container(
                    margin: const EdgeInsets.only(bottom: 14),
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: theme.surfaceVariant,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: theme.border),
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.info_outline, color: theme.primary, size: 20),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'Not supported on this device',
                            style: GoogleFonts.manrope(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: theme.textSub,
                            ),
                          ),
                        ),
                      ],
                    ),
                  )
                else if (!_hasPermissions)
                  GestureDetector(
                    onTap: () async {
                      await Navigator.of(context).push(
                        MaterialPageRoute(builder: (_) => const ShieldPermissionsScreen()),
                      );
                      await _refreshState();
                    },
                    child: Container(
                      margin: const EdgeInsets.only(bottom: 14),
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFF4D4D).withOpacity(0.12),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: const Color(0xFFFF4D4D).withOpacity(0.4)),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.warning_amber_rounded, color: Color(0xFFFF4D4D), size: 20),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              'Permissions required for app blocking. Tap to complete setup.',
                              style: GoogleFonts.manrope(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: theme.text,
                              ),
                            ),
                          ),
                          Icon(Icons.chevron_right, color: theme.textSub),
                        ],
                      ),
                    ),
                  ),
              // Shield Status Hero Banner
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
                          child: Row(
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
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      shield.isShieldActive ? 'SHIELD ACTIVE' : 'SHIELD PAUSED',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: GoogleFonts.manrope(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w900,
                                        letterSpacing: 1.2,
                                        color: theme.primary,
                                      ),
                                    ),
                                    Text(
                                      'Digital Wellbeing & Friction',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: GoogleFonts.manrope(
                                        fontSize: 12,
                                        color: theme.textSub,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: shield.isShieldActive
                                ? theme.success.withOpacity(0.15)
                                : theme.surfaceHigh,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            shield.isShieldActive ? 'PROTECTED' : 'DISABLED',
                            style: GoogleFonts.manrope(
                              fontSize: 10,
                              fontWeight: FontWeight.w900,
                              color: shield.isShieldActive
                                  ? theme.success
                                  : theme.textSecondary,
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
                  Expanded(
                    child: Text(
                      'CONTROLLED APPS',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.manrope(
                        fontSize: 11,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 1.5,
                        color: theme.textSub,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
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
              const SizedBox(height: 28),
            ],
            ),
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
              _buildAppIcon(app),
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
              Expanded(
                child: Text(
                  app.isHardLocked
                      ? 'Whole day hard lock'
                      : app.remainingTimedBlockMinutes() > 0
                          ? 'Strict block · ${app.remainingTimedBlockMinutes()}m left'
                          : 'Strict 30-min block mode',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.manrope(
                    fontSize: 11,
                    color: app.isStrictBlocked
                        ? const Color(0xFFFF4D4D)
                        : theme.textSub,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              ElevatedButton.icon(
                onPressed: () => _showAppConfigSheet(context, app),
                icon: const Icon(Icons.tune, size: 14),
                label: const Text('Block options'),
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
    String blockMode = app.isHardLocked
        ? ShieldApp.modeWholeDay
        : app.blockMode;
    final customMinutesCtrl = TextEditingController(
      text: app.remainingTimedBlockMinutes() > 0
          ? '${app.remainingTimedBlockMinutes()}'
          : '$limit',
    );

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) {
          final timedMins = app.remainingTimedBlockMinutes();
          return Container(
            decoration: BoxDecoration(
              color: theme.cardBg,
              borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
              border: Border(top: BorderSide(color: theme.border)),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
            child: SafeArea(
              child: SingleChildScrollView(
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
                        Text(app.icon, style: const TextStyle(fontSize: 26)),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            '${app.name} Limits',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.epilogue(
                              fontSize: 19,
                              fontWeight: FontWeight.w900,
                              color: theme.text,
                            ),
                          ),
                        ),
                      ],
                    ),
                    if (timedMins > 0 && !app.isHardLocked) ...[
                      const SizedBox(height: 8),
                      Text(
                        'Strict block active · ${timedMins}m remaining',
                        style: GoogleFonts.manrope(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: const Color(0xFFFF4D4D),
                        ),
                      ),
                    ],
                    const SizedBox(height: 18),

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
                    const SizedBox(height: 18),

                    TextField(
                      controller: customMinutesCtrl,
                      keyboardType: TextInputType.number,
                      style: GoogleFonts.manrope(
                        color: theme.text,
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                      ),
                      decoration: InputDecoration(
                        labelText: 'Custom limit (minutes)',
                        hintText: 'e.g. 20, 45, 60, 120',
                        labelStyle: GoogleFonts.manrope(color: theme.textSub),
                        filled: true,
                        fillColor: theme.surface,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide(color: theme.border),
                        ),
                      ),
                      onChanged: (val) {
                        final digits = val.replaceAll(RegExp(r'[^0-9]'), '');
                        final parsed = int.tryParse(digits);
                        setModalState(() {
                          if (parsed != null && parsed > 0) {
                            limit = parsed;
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
                      style: GoogleFonts.manrope(
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                        color: theme.text,
                      ),
                    ),
                    const SizedBox(height: 8),
                    _buildBlockModeOption(
                      title: 'Block for 30 min',
                      subtitle: 'Strict half-hour block (no bypass)',
                      selected: blockMode == ShieldApp.modeThirtyMinutes,
                      accentColor: theme.primary,
                      onTap: () => setModalState(() {
                        limit = 30;
                        customMinutesCtrl.text = '30';
                        blockMode = ShieldApp.modeThirtyMinutes;
                      }),
                      theme: theme,
                    ),
                    const SizedBox(height: 8),
                    _buildBlockModeOption(
                      title: 'Block for whole day',
                      subtitle: 'Completely locked all day · cannot unlock here',
                      selected: blockMode == ShieldApp.modeWholeDay,
                      accentColor: const Color(0xFFFF4D4D),
                      onTap: () => setModalState(() {
                        customMinutesCtrl.clear();
                        blockMode = ShieldApp.modeWholeDay;
                      }),
                      theme: theme,
                    ),

                    const SizedBox(height: 20),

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
                          final digits = customMinutesCtrl.text
                              .replaceAll(RegExp(r'[^0-9]'), '');
                          final typedMins = int.tryParse(digits);
                          final isWholeDay = blockMode == ShieldApp.modeWholeDay;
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
                          final updated = app.copyWith(
                            dailyLimitMinutes: isWholeDay ? limit : typedMins!,
                            maxOpens: opens,
                            delaySeconds: 0,
                            isHardLocked: isWholeDay,
                            blockMode: effectiveMode,
                            blockedUntilMs: ShieldApp.resolveBlockedUntilMs(
                              effectiveMode,
                              customMinutes: isWholeDay ? null : typedMins,
                            ),
                          );
                          ShieldService.instance.updateApp(updated);
                          Navigator.pop(ctx);
                        },
                        child: Text(
                          () {
                            if (blockMode == ShieldApp.modeWholeDay) {
                              return 'BLOCK FOR WHOLE DAY';
                            }
                            final digits = customMinutesCtrl.text
                                .replaceAll(RegExp(r'[^0-9]'), '');
                            final typedMins = int.tryParse(digits);
                            if (typedMins != null && typedMins > 0) {
                              return 'BLOCK FOR $typedMins MIN';
                            }
                            return 'BLOCK FOR 30 MIN';
                          }(),
                          style: GoogleFonts.manrope(fontWeight: FontWeight.w900, fontSize: 13),
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildBlockModeOption({
    required String title,
    required String subtitle,
    required bool selected,
    required Color accentColor,
    required VoidCallback onTap,
    required dynamic theme,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: selected ? accentColor.withOpacity(0.12) : theme.surfaceVariant,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: selected ? accentColor : theme.border,
            width: selected ? 1.5 : 1,
          ),
        ),
        child: Row(
          children: [
            Icon(
              selected ? Icons.radio_button_checked : Icons.radio_button_off,
              size: 20,
              color: selected ? accentColor : theme.textSub,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: GoogleFonts.manrope(
                      fontWeight: FontWeight.bold,
                      fontSize: 13,
                      color: theme.text,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: GoogleFonts.manrope(fontSize: 11, color: theme.textSub),
                  ),
                ],
              ),
            ),
          ],
        ),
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
      children: [
        Expanded(
          child: Text(
            title,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.manrope(fontSize: 13, fontWeight: FontWeight.bold, color: theme.text),
          ),
        ),
        const SizedBox(width: 8),
        Row(
          mainAxisSize: MainAxisSize.min,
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

  Widget _buildAppIcon(ShieldApp app) {
    if (app.iconBase64.isNotEmpty) {
      try {
        final bytes = base64Decode(app.iconBase64);
        return ClipRRect(
          borderRadius: BorderRadius.circular(10),
          child: Image.memory(bytes, width: 34, height: 34, fit: BoxFit.cover),
        );
      } catch (_) {}
    }
    return Text(app.icon, style: const TextStyle(fontSize: 26));
  }

  void _showAddAppDialog(BuildContext context) {
    if (ShieldService.instance.isSupported) {
      _showInstalledAppsPicker(context);
      return;
    }

    final theme = ThemeService.instance.current;
    final nameController = TextEditingController();
    const String icon = '📱';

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

  Future<void> _showInstalledAppsPicker(BuildContext context) async {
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
              color: theme.cardBg,
              borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
              border: Border(top: BorderSide(color: theme.border)),
            ),
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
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
                        color: theme.textSub.withOpacity(0.3),
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Select Apps to Block',
                          style: GoogleFonts.epilogue(
                            fontSize: 18,
                            fontWeight: FontWeight.w900,
                            color: theme.text,
                          ),
                        ),
                        Text(
                          '${selectedPackages.length} selected',
                          style: GoogleFonts.manrope(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: theme.primary,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      onChanged: (v) => setModalState(() => query = v.trim().toLowerCase()),
                      style: TextStyle(color: theme.text, fontSize: 13),
                      decoration: InputDecoration(
                        hintText: 'Search installed apps...',
                        hintStyle: TextStyle(color: theme.textSub),
                        prefixIcon: Icon(Icons.search, color: theme.textSub, size: 18),
                        filled: true,
                        fillColor: theme.surfaceVariant,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: BorderSide.none,
                        ),
                        contentPadding: const EdgeInsets.symmetric(vertical: 10),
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
                                    style: GoogleFonts.manrope(color: theme.textSub),
                                  ),
                                )
                              : ListView.builder(
                                  itemCount: filtered.length,
                                  itemBuilder: (_, idx) {
                                    final info = filtered[idx];
                                    final checked = selectedPackages.contains(info.package);
                                    return CheckboxListTile(
                                      value: checked,
                                      activeColor: theme.primary,
                                      onChanged: (val) {
                                        setModalState(() {
                                          if (val == true) {
                                            selectedPackages.add(info.package);
                                          } else {
                                            selectedPackages.remove(info.package);
                                          }
                                        });
                                      },
                                      secondary: () {
                                        final bytes = info.iconBytes ??
                                            shield.decodeIcon(info.iconBase64,
                                                packageKey: info.package);
                                        return bytes != null && bytes.isNotEmpty
                                            ? ClipRRect(
                                                borderRadius:
                                                    BorderRadius.circular(8),
                                                child: Image.memory(
                                                  bytes,
                                                  width: 32,
                                                  height: 32,
                                                  fit: BoxFit.cover,
                                                  gaplessPlayback: true,
                                                ),
                                              )
                                            : const Icon(Icons.apps);
                                      }(),
                                      title: Text(
                                        info.name,
                                        style: GoogleFonts.manrope(
                                          fontWeight: FontWeight.bold,
                                          fontSize: 13.5,
                                          color: theme.text,
                                        ),
                                      ),
                                      subtitle: Text(
                                        info.package,
                                        style: GoogleFonts.manrope(
                                          fontSize: 10.5,
                                          color: theme.textSub,
                                        ),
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
                            label: const Center(child: Text('30 min')),
                            selected:
                                selectedBlockMode == ShieldApp.modeThirtyMinutes,
                            selectedColor: theme.primary.withOpacity(0.22),
                            side: BorderSide(
                              color: selectedBlockMode ==
                                      ShieldApp.modeThirtyMinutes
                                  ? theme.primary
                                  : theme.border,
                            ),
                            labelStyle: GoogleFonts.manrope(
                              fontSize: 12.5,
                              fontWeight: FontWeight.bold,
                              color: selectedBlockMode ==
                                      ShieldApp.modeThirtyMinutes
                                  ? theme.primary
                                  : theme.textSub,
                            ),
                            onSelected: (_) => setModalState(() {
                              selectedBlockMode = ShieldApp.modeThirtyMinutes;
                            }),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: ChoiceChip(
                            label: const Center(child: Text('Whole day')),
                            selected:
                                selectedBlockMode == ShieldApp.modeWholeDay,
                            selectedColor:
                                const Color(0xFFFF4D4D).withOpacity(0.20),
                            side: BorderSide(
                              color: selectedBlockMode == ShieldApp.modeWholeDay
                                  ? const Color(0xFFFF4D4D)
                                  : theme.border,
                            ),
                            labelStyle: GoogleFonts.manrope(
                              fontSize: 12.5,
                              fontWeight: FontWeight.bold,
                              color: selectedBlockMode == ShieldApp.modeWholeDay
                                  ? const Color(0xFFFF4D4D)
                                  : theme.textSub,
                            ),
                            onSelected: (_) => setModalState(() {
                              selectedBlockMode = ShieldApp.modeWholeDay;
                            }),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: ChoiceChip(
                            label: const Center(child: Text('Custom')),
                            selected: selectedBlockMode == ShieldApp.modeCustom,
                            selectedColor: theme.primary.withOpacity(0.22),
                            side: BorderSide(
                              color: selectedBlockMode == ShieldApp.modeCustom
                                  ? theme.primary
                                  : theme.border,
                            ),
                            labelStyle: GoogleFonts.manrope(
                              fontSize: 12.5,
                              fontWeight: FontWeight.bold,
                              color: selectedBlockMode == ShieldApp.modeCustom
                                  ? theme.primary
                                  : theme.textSub,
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
                        style: GoogleFonts.manrope(
                          color: theme.text,
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                        ),
                        decoration: InputDecoration(
                          labelText: 'Custom limit (minutes)',
                          hintText: 'e.g. 20, 60, 120',
                          labelStyle: GoogleFonts.manrope(color: theme.textSub),
                          filled: true,
                          fillColor: theme.surface,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide(color: theme.border),
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(height: 10),
                    SizedBox(
                      width: double.infinity,
                      height: 48,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: theme.primary,
                          foregroundColor: theme.primaryDark,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                        ),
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
                              .where((a) => selectedPackages.contains(a.package))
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
                              ? 'BLOCK FOR WHOLE DAY'
                              : selectedBlockMode == ShieldApp.modeCustom
                                  ? 'BLOCK FOR CUSTOM LIMIT'
                                  : 'BLOCK FOR 30 MIN',
                          style: GoogleFonts.manrope(fontWeight: FontWeight.w900, fontSize: 13),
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
}
