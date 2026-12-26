import 'dart:async';
import 'package:flutter/material.dart';
import '../services/theme_service.dart';

enum BreathPhase { inhale, hold, exhale }

class BreathingScreen extends StatefulWidget {
  const BreathingScreen({super.key});

  @override
  State<BreathingScreen> createState() => _BreathingScreenState();
}

class _BreathingScreenState extends State<BreathingScreen>
    with SingleTickerProviderStateMixin {
  bool _isActive = false;
  int _currentCycle = 1;
  final int _totalCycles = 3;
  int _phaseSeconds = 4;
  BreathPhase _currentPhase = BreathPhase.inhale;

  Timer? _timer;
  late AnimationController _animController;
  late Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 4),
    );

    _scaleAnimation = Tween<double>(begin: 1.0, end: 1.5).animate(
      CurvedAnimation(parent: _animController, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _timer?.cancel();
    _animController.dispose();
    super.dispose();
  }

  void _toggleBreath() {
    if (_isActive) {
      _stopBreath();
    } else {
      _startBreath();
    }
  }

  void _startBreath() {
    setState(() {
      _isActive = true;
      _currentPhase = BreathPhase.inhale;
      _phaseSeconds = 4;
    });

    _animController.forward(from: 0.0);

    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) return;

      if (_phaseSeconds > 1) {
        setState(() => _phaseSeconds--);
      } else {
        _advancePhase();
      }
    });
  }

  void _advancePhase() {
    setState(() {
      _phaseSeconds = 4;
      if (_currentPhase == BreathPhase.inhale) {
        _currentPhase = BreathPhase.hold;
        // Hold size
      } else if (_currentPhase == BreathPhase.hold) {
        _currentPhase = BreathPhase.exhale;
        _animController.reverse(from: 1.0);
      } else {
        // Exhale finished -> new cycle
        if (_currentCycle < _totalCycles) {
          _currentCycle++;
          _currentPhase = BreathPhase.inhale;
          _animController.forward(from: 0.0);
        } else {
          // Completed
          _stopBreath();
          final theme = ThemeService.instance.current;
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                '✨ Breathwork complete. Your mind is reset.',
                style: TextStyle(color: theme.onAccent, fontWeight: FontWeight.w600),
              ),
              backgroundColor: theme.accent,
            ),
          );
        }
      }
    });
  }

  void _stopBreath() {
    _timer?.cancel();
    _animController.stop();
    setState(() {
      _isActive = false;
      _currentCycle = 1;
      _phaseSeconds = 4;
      _currentPhase = BreathPhase.inhale;
    });
  }

  String get _phaseLabel {
    switch (_currentPhase) {
      case BreathPhase.inhale:
        return 'INHALE';
      case BreathPhase.hold:
        return 'HOLD';
      case BreathPhase.exhale:
        return 'EXHALE';
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: ThemeService.instance,
      builder: (context, _) {
        final theme = ThemeService.instance.current;
        return Scaffold(
          backgroundColor: theme.background,
          appBar: AppBar(
            title: Text(
              'BREATHWORK',
              style: TextStyle(
                fontWeight: FontWeight.w900,
                letterSpacing: 2.0,
                color: theme.accent,
                fontSize: 18,
              ),
            ),
            backgroundColor: Colors.transparent,
            elevation: 0,
          ),
          body: ListView(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
            children: [
              Text(
                'CYCLE $_currentCycle OF $_totalCycles',
                style: TextStyle(
                  color: theme.textSecondary,
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 1.5,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Breathe\nExercise.',
                style: TextStyle(
                  fontSize: 34,
                  fontWeight: FontWeight.w900,
                  height: 1.15,
                  letterSpacing: -0.5,
                  color: theme.text,
                ),
              ),
              const SizedBox(height: 16),

              // Phase Chips
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  _buildPhaseChip(theme, 'Inhale', _currentPhase == BreathPhase.inhale),
                  const SizedBox(width: 8),
                  _buildPhaseChip(theme, 'Hold', _currentPhase == BreathPhase.hold),
                  const SizedBox(width: 8),
                  _buildPhaseChip(theme, 'Exhale', _currentPhase == BreathPhase.exhale),
                ],
              ),

              const SizedBox(height: 40),

              // Animated Pulse Breathing Ring
              Center(
                child: SizedBox(
                  width: 260,
                  height: 260,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      // Outer glowing ambient ring
                      ScaleTransition(
                        scale: _scaleAnimation,
                        child: Container(
                          width: 200,
                          height: 200,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: theme.accent.withOpacity(0.12),
                          ),
                        ),
                      ),

                      // Inner counter ring
                      Container(
                        width: 130,
                        height: 130,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: theme.surface,
                          border: Border.all(color: theme.accent, width: 2),
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          '$_phaseSeconds',
                          style: TextStyle(
                            fontSize: 52,
                            fontWeight: FontWeight.w900,
                            color: theme.accent,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 24),

              // Phase Prompt Text
              Center(
                child: Text(
                  _phaseLabel,
                  style: TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.w900,
                    color: theme.accent,
                    letterSpacing: 2.0,
                  ),
                ),
              ),
              const SizedBox(height: 6),
              Center(
                child: Text(
                  'Breathe before you scroll.\nYour focus will thank you.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: theme.textSecondary, fontSize: 13, height: 1.4),
                ),
              ),

              const SizedBox(height: 32),

              // Controls
              SizedBox(
                height: 56,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: theme.accent,
                    foregroundColor: theme.onAccent,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                    elevation: 0,
                  ),
                  onPressed: _toggleBreath,
                  child: Text(
                    _isActive ? 'PAUSE' : 'START BREATHING',
                    style: const TextStyle(fontWeight: FontWeight.w900, letterSpacing: 1.5, fontSize: 14),
                  ),
                ),
              ),

              const SizedBox(height: 24),

              // Pattern specs
              Row(
                children: [
                  _buildSpecCard(theme, '3', 'Cycles', theme.accent),
                  const SizedBox(width: 10),
                  _buildSpecCard(theme, '4-4-4', 'Pattern', theme.danger),
                  const SizedBox(width: 10),
                  _buildSpecCard(theme, '2m', 'Duration', theme.warning),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildPhaseChip(AppTheme theme, String label, bool isCurrent) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: isCurrent ? theme.accent : theme.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: isCurrent ? Colors.transparent : theme.hairline),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: isCurrent ? theme.onAccent : theme.textSecondary,
          fontWeight: FontWeight.w900,
          fontSize: 12,
        ),
      ),
    );
  }

  Widget _buildSpecCard(AppTheme theme, String val, String label, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
          color: theme.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: theme.hairline),
        ),
        child: Column(
          children: [
            Text(val, style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: color)),
            const SizedBox(height: 4),
            Text(label.toUpperCase(), style: TextStyle(fontSize: 9, fontWeight: FontWeight.bold, color: theme.textSecondary, letterSpacing: 1.0)),
          ],
        ),
      ),
    );
  }
}
