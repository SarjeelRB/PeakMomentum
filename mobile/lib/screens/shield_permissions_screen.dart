import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../services/shield_service.dart';
import '../services/theme_service.dart';

class ShieldPermissionsScreen extends StatefulWidget {
  const ShieldPermissionsScreen({super.key});

  @override
  State<ShieldPermissionsScreen> createState() => _ShieldPermissionsScreenState();
}

class _ShieldPermissionsScreenState extends State<ShieldPermissionsScreen>
    with WidgetsBindingObserver {
  bool _usageAccess = false;
  bool _overlay = false;
  bool _notifications = false;
  bool _batteryExempt = false;
  bool _accessibility = false;
  bool _checking = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _checkAll();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _checkAll();
    }
  }

  Future<void> _checkAll() async {
    final shield = ShieldService.instance;
    if (!shield.isSupported) {
      if (mounted) setState(() => _checking = false);
      return;
    }

    final results = await Future.wait([
      shield.hasUsageAccess(),
      shield.hasOverlayPermission(),
      shield.hasNotificationPermission(),
      shield.isBatteryOptimizationIgnored(),
      shield.hasAccessibilityPermission(),
    ]);

    if (!mounted) return;
    setState(() {
      _usageAccess = results[0];
      _overlay = results[1];
      _notifications = results[2];
      _batteryExempt = results[3];
      _accessibility = results[4];
      _checking = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = ThemeService.instance.current;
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
          'SHIELD PERMISSIONS',
          style: GoogleFonts.epilogue(
            fontSize: 16,
            fontWeight: FontWeight.w900,
            letterSpacing: 1.8,
            color: theme.text,
          ),
        ),
      ),
      body: !shield.isSupported
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  'Not supported on this platform',
                  style: GoogleFonts.manrope(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    color: theme.textSub,
                  ),
                ),
              ),
            )
          : ListView(
              padding: const EdgeInsets.all(20),
              children: [
                Text(
                  'Required Setup',
                  style: GoogleFonts.epilogue(
                    fontSize: 24,
                    fontWeight: FontWeight.w900,
                    color: theme.text,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Grant these Android permissions so PeakMomentum Shield can monitor app usage and block distracting apps reliably.',
                  style: GoogleFonts.manrope(
                    fontSize: 13,
                    color: theme.textSub,
                    height: 1.45,
                  ),
                ),
                const SizedBox(height: 20),
                if (_checking)
                  const Center(child: CircularProgressIndicator())
                else ...[
                  _buildStepCard(
                    step: 1,
                    title: 'Usage Access',
                    description: 'Detects which app is currently in the foreground and tracks daily minutes.',
                    granted: _usageAccess,
                    onPressed: shield.openUsageSettings,
                    theme: theme,
                  ),
                  _buildStepCard(
                    step: 2,
                    title: 'Display Over Other Apps',
                    description: 'Allows the block screen to appear immediately when a restricted app is opened.',
                    granted: _overlay,
                    onPressed: shield.openOverlaySettings,
                    theme: theme,
                  ),
                  _buildStepCard(
                    step: 3,
                    title: 'Notifications',
                    description: 'Keeps the foreground Shield service active and reliable in the background.',
                    granted: _notifications,
                    onPressed: shield.openNotificationSettings,
                    theme: theme,
                  ),
                  _buildStepCard(
                    step: 4,
                    title: 'Battery Exemption',
                    description: 'Prevents Android from killing Shield monitoring when the screen is off.',
                    granted: _batteryExempt,
                    onPressed: shield.requestBatteryExemption,
                    theme: theme,
                  ),
                  _buildStepCard(
                    step: 5,
                    title: 'Accessibility Service',
                    description: 'PeakMomentum Shield blocks apps that passed their limit as soon as they open. On Android 13+, enable "Allow restricted settings" in App info if needed.',
                    granted: _accessibility,
                    onPressed: shield.openAccessibilitySettings,
                    buttonLabel: 'Open Settings',
                    theme: theme,
                  ),
                ],
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: theme.primary,
                      foregroundColor: theme.primaryDark,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                    ),
                    onPressed: () => Navigator.pop(context, _usageAccess && _overlay),
                    child: Text(
                      (_usageAccess && _overlay) ? 'DONE' : 'CONTINUE ANYWAY',
                      style: GoogleFonts.manrope(fontWeight: FontWeight.w900, fontSize: 13),
                    ),
                  ),
                ),
              ],
            ),
    );
  }

  Widget _buildStepCard({
    required int step,
    required String title,
    required String description,
    required bool granted,
    required VoidCallback onPressed,
    required dynamic theme,
    String buttonLabel = 'Grant',
  }) {
    const green = Color(0xFF22C55E);
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.cardBg,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: granted ? green.withOpacity(0.45) : theme.border.withOpacity(0.5),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 30,
            height: 30,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: granted ? green.withOpacity(0.18) : theme.surfaceVariant,
            ),
            child: granted
                ? const Icon(Icons.check, size: 16, color: green)
                : Text(
                    '$step',
                    style: GoogleFonts.manrope(
                      fontWeight: FontWeight.w900,
                      fontSize: 13,
                      color: theme.primary,
                    ),
                  ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: GoogleFonts.manrope(
                    fontWeight: FontWeight.w900,
                    fontSize: 14,
                    color: theme.text,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  description,
                  style: GoogleFonts.manrope(
                    fontSize: 12,
                    color: theme.textSub,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      granted ? 'Granted' : 'Not granted',
                      style: GoogleFonts.manrope(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        color: granted ? green : theme.secondary,
                      ),
                    ),
                    if (!granted)
                      ElevatedButton(
                        onPressed: onPressed,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: theme.surfaceVariant,
                          foregroundColor: theme.primary,
                          elevation: 0,
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                        ),
                        child: Text(
                          buttonLabel,
                          style: GoogleFonts.manrope(fontSize: 12, fontWeight: FontWeight.bold),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
