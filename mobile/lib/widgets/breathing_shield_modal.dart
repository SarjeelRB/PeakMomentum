import 'dart:async';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../models/shield_app.dart';
import '../services/shield_service.dart';
import '../services/theme_service.dart';

class BreathingShieldModal extends StatefulWidget {
  final ShieldApp app;
  final VoidCallback? onBypass;

  const BreathingShieldModal({
    super.key,
    required this.app,
    this.onBypass,
  });

  static Future<bool?> show(BuildContext context, ShieldApp app) {
    return showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => BreathingShieldModal(app: app),
    );
  }

  @override
  State<BreathingShieldModal> createState() => _BreathingShieldModalState();
}

class _BreathingShieldModalState extends State<BreathingShieldModal>
    with SingleTickerProviderStateMixin {
  late AnimationController _animController;
  late Animation<double> _scaleAnimation;
  late int _remainingSeconds;
  Timer? _countdownTimer;
  bool _canProceed = false;

  @override
  void initState() {
    super.initState();
    _remainingSeconds = widget.app.delaySeconds > 0 ? widget.app.delaySeconds : 10;

    _animController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 4),
    )..repeat(reverse: true);

    _scaleAnimation = Tween<double>(begin: 0.85, end: 1.25).animate(
      CurvedAnimation(parent: _animController, curve: Curves.easeInOutSine),
    );

    _startCountdown();
  }

  void _startCountdown() {
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) return;
      if (_remainingSeconds > 1) {
        setState(() => _remainingSeconds -= 1);
      } else {
        timer.cancel();
        setState(() {
          _remainingSeconds = 0;
          _canProceed = true;
        });
      }
    });
  }

  @override
  void dispose() {
    _animController.dispose();
    _countdownTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: ThemeService.instance,
      builder: (context, _) {
        final theme = ThemeService.instance.current;

        return Scaffold(
          backgroundColor: theme.background.withOpacity(0.96),
          body: SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 24),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  // Shield badge
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                    decoration: BoxDecoration(
                      color: theme.accent.withOpacity(0.15),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: theme.accent.withOpacity(0.4)),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.shield_outlined, size: 16, color: theme.accent),
                        const SizedBox(width: 6),
                        Text(
                          'MOMENTUM SHIELD ACTIVE',
                          style: GoogleFonts.manrope(
                            fontSize: 11,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 1.2,
                            color: theme.text,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 28),

                  // App Icon & Name
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(widget.app.icon, style: const TextStyle(fontSize: 32)),
                      const SizedBox(width: 10),
                      Text(
                        widget.app.name,
                        style: GoogleFonts.epilogue(
                          fontSize: 28,
                          fontWeight: FontWeight.w900,
                          color: theme.text,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),

                  // Subtitle
                  Text(
                    'Pause before opening. Break the impulse loop.',
                    textAlign: TextAlign.center,
                    style: GoogleFonts.manrope(
                      fontSize: 13,
                      color: theme.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 40),

                  // Animated Breathing Ring
                  AnimatedBuilder(
                    animation: _animController,
                    builder: (context, _) {
                      return Transform.scale(
                        scale: _scaleAnimation.value,
                        child: Container(
                          width: 170,
                          height: 170,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: RadialGradient(
                              colors: [
                                theme.accent.withOpacity(0.35),
                                theme.accent.withOpacity(0.08),
                              ],
                            ),
                            border: Border.all(
                              color: theme.accent.withOpacity(0.7),
                              width: 2.5,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: theme.accent.withOpacity(0.28),
                                blurRadius: 24,
                                spreadRadius: 4,
                              ),
                            ],
                          ),
                          alignment: Alignment.center,
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                _canProceed ? 'READY' : '$_remainingSeconds',
                                style: GoogleFonts.epilogue(
                                  fontSize: _canProceed ? 22 : 38,
                                  fontWeight: FontWeight.w900,
                                  color: theme.text,
                                ),
                              ),
                              Text(
                                _canProceed
                                    ? 'Reflect'
                                    : (_animController.value > 0.5 ? 'Breathe In' : 'Breathe Out'),
                                style: GoogleFonts.manrope(
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                  color: theme.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),

                  const SizedBox(height: 48),

                  // Reflection Question Card
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                    decoration: BoxDecoration(
                      color: theme.surface,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: theme.hairline),
                    ),
                    child: Column(
                      children: [
                        Text(
                          '💭 "Is this opening intentional, or just automatic boredom?"',
                          textAlign: TextAlign.center,
                          style: GoogleFonts.manrope(
                            fontSize: 13,
                            fontStyle: FontStyle.italic,
                            color: theme.text,
                            height: 1.4,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Today: ${widget.app.usageMinutes}m / ${widget.app.dailyLimitMinutes}m used · ${widget.app.openCount} opens',
                          style: GoogleFonts.manrope(
                            fontSize: 11,
                            color: theme.textSecondary,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 36),

                  // Primary button: Close App & Keep Momentum
                  SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: ElevatedButton.icon(
                      onPressed: () {
                        ShieldService.instance.recordBlockEvent();
                        Navigator.of(context).pop(false);
                      },
                      icon: Icon(Icons.arrow_back, color: theme.onAccent),
                      label: Text(
                        'CLOSE & STAY FOCUSED ⚡',
                        style: GoogleFonts.manrope(
                          fontWeight: FontWeight.w900,
                          letterSpacing: 1.2,
                          fontSize: 13,
                          color: theme.onAccent,
                        ),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: theme.accent,
                        foregroundColor: theme.onAccent,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                        elevation: 0,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),

                  // Secondary button: Continue anyway (only enabled after countdown)
                  SizedBox(
                    width: double.infinity,
                    height: 46,
                    child: TextButton(
                      onPressed: _canProceed
                          ? () {
                              Navigator.of(context).pop(true);
                              widget.onBypass?.call();
                            }
                          : null,
                      child: Text(
                        _canProceed
                            ? 'I NEED TO USE THIS (FOR ${widget.app.sessionLimitMinutes} MINS)'
                            : 'WAIT $_remainingSeconds SECONDS TO BYPASS',
                        style: GoogleFonts.manrope(
                          fontSize: 11,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 0.8,
                          color: _canProceed
                              ? theme.textSecondary
                              : theme.textSecondary.withOpacity(0.4),
                        ),
                      ),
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
}
