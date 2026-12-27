import 'dart:async';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../services/app_settings_service.dart';
import '../services/theme_service.dart';

class PauseShieldWarningModal extends StatefulWidget {
  final String appName;
  final int delaySeconds;

  const PauseShieldWarningModal({
    super.key,
    this.appName = 'Social Feed',
    this.delaySeconds = 10,
  });

  static Future<bool?> show(
    BuildContext context, {
    String appName = 'Social Feed',
    int? delaySeconds,
  }) {
    final effectiveDelay =
        delaySeconds ?? AppSettingsService.instance.defaultDelaySecs;
    return showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => PauseShieldWarningModal(
        appName: appName,
        delaySeconds: effectiveDelay,
      ),
    );
  }

  @override
  State<PauseShieldWarningModal> createState() => _PauseShieldWarningModalState();
}

class _PauseShieldWarningModalState extends State<PauseShieldWarningModal> {
  late int _secondsLeft;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _secondsLeft = widget.delaySeconds;
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) return;
      if (_secondsLeft > 1) {
        setState(() => _secondsLeft -= 1);
      } else {
        t.cancel();
        setState(() => _secondsLeft = 0);
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = ThemeService.instance.current;
    final canBypass = _secondsLeft == 0;

    return Dialog(
      backgroundColor: theme.cardBg,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(26),
        side: BorderSide(color: theme.secondary.withOpacity(0.45), width: 1.5),
      ),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: theme.secondary.withOpacity(0.15),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.shield_rounded, size: 15, color: theme.secondary),
                  const SizedBox(width: 6),
                  Text(
                    'MOMENTUM SHIELD ACTIVE',
                    style: GoogleFonts.manrope(
                      fontSize: 10,
                      fontWeight: FontWeight.w900,
                      color: theme.secondary,
                      letterSpacing: 1.2,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            Text(
              'BRAIN ROT WARNING!',
              textAlign: TextAlign.center,
              style: GoogleFonts.epilogue(
                fontSize: 24,
                fontWeight: FontWeight.w900,
                color: theme.text,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              "You're entering a high-stimulation loop (${widget.appName}). PeakMomentum recommends a ${widget.delaySeconds}-second pause to recalibrate your focus.",
              textAlign: TextAlign.center,
              style: GoogleFonts.manrope(
                fontSize: 13,
                color: theme.textSub,
                height: 1.45,
              ),
            ),
            const SizedBox(height: 22),

            // Countdown Circle
            Container(
              width: 96,
              height: 96,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: theme.surfaceVariant,
                border: Border.all(
                  color: canBypass ? theme.primary : theme.secondary,
                  width: 3,
                ),
              ),
              alignment: Alignment.center,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    '$_secondsLeft',
                    style: GoogleFonts.epilogue(
                      fontSize: 34,
                      fontWeight: FontWeight.w900,
                      color: canBypass ? theme.primary : theme.secondary,
                    ),
                  ),
                  Text(
                    'SEC LEFT',
                    style: GoogleFonts.manrope(
                      fontSize: 9,
                      fontWeight: FontWeight.w900,
                      color: theme.textSub,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),

            // Streak warning
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: theme.secondary.withOpacity(0.1),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: theme.secondary.withOpacity(0.25)),
              ),
              child: Row(
                children: [
                  Icon(Icons.warning_amber_rounded, color: theme.secondary, size: 18),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Bypassing focus protocols will reset your Momentum Streak for today.',
                      style: GoogleFonts.manrope(fontSize: 11, fontWeight: FontWeight.w700, color: theme.text),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            Row(
              children: [
                Expanded(
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: theme.primary,
                      foregroundColor: theme.primaryDark,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      elevation: 0,
                    ),
                    onPressed: () => Navigator.of(context).pop(false),
                    child: Text(
                      'CLOSE',
                      style: GoogleFonts.manrope(fontWeight: FontWeight.w900, letterSpacing: 1.2, fontSize: 13),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: canBypass ? theme.secondary : theme.textSub,
                      side: BorderSide(color: canBypass ? theme.secondary : theme.border),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    ),
                    onPressed: canBypass ? () => Navigator.of(context).pop(true) : null,
                    child: Text(
                      canBypass ? 'OPEN' : 'WAIT (${_secondsLeft}s)',
                      style: GoogleFonts.manrope(fontWeight: FontWeight.w900, letterSpacing: 1.0, fontSize: 12),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
