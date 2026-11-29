import 'dart:async';
import 'package:flutter/material.dart';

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
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('✨ Breathwork complete. Your mind is reset.'),
              backgroundColor: Color(0xFFff906a),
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
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'BREATHWORK',
          style: TextStyle(
            fontWeight: FontWeight.w900,
            letterSpacing: 2.0,
            color: Color(0xFFff906a),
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
            style: const TextStyle(
              color: Colors.grey,
              fontSize: 11,
              fontWeight: FontWeight.bold,
              letterSpacing: 1.5,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Breathe\nExercise.',
            style: TextStyle(
              fontSize: 34,
              fontWeight: FontWeight.w900,
              height: 1.15,
              letterSpacing: -0.5,
            ),
          ),
          const SizedBox(height: 16),

          // Phase Chips
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _buildPhaseChip('Inhale', _currentPhase == BreathPhase.inhale),
              const SizedBox(width: 8),
              _buildPhaseChip('Hold', _currentPhase == BreathPhase.hold),
              const SizedBox(width: 8),
              _buildPhaseChip('Exhale', _currentPhase == BreathPhase.exhale),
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
                        color: const Color(0xFFff906a).withOpacity(0.08),
                        border: Border.all(color: const Color(0xFFff906a).withOpacity(0.25), width: 1.5),
                        boxShadow: [
                          BoxShadow(
                            color: const Color(0xFFff906a).withOpacity(0.15),
                            blurRadius: 40,
                            spreadRadius: 8,
                          ),
                        ],
                      ),
                    ),
                  ),

                  // Inner counter ring
                  Container(
                    width: 130,
                    height: 130,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: const Color(0xFF1a1a1a),
                      border: Border.all(color: const Color(0xFFff906a), width: 2),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      '$_phaseSeconds',
                      style: const TextStyle(
                        fontSize: 52,
                        fontWeight: FontWeight.w900,
                        color: Color(0xFFff906a),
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
              style: const TextStyle(
                fontSize: 26,
                fontWeight: FontWeight.w900,
                color: Color(0xFFff906a),
                letterSpacing: 2.0,
              ),
            ),
          ),
          const SizedBox(height: 6),
          const Center(
            child: Text(
              'Breathe before you scroll.\nYour focus will thank you.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.grey, fontSize: 13, height: 1.4),
            ),
          ),

          const SizedBox(height: 32),

          // Controls
          SizedBox(
            height: 56,
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFff906a),
                foregroundColor: const Color(0xFF591700),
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
              _buildSpecCard('3', 'Cycles', const Color(0xFFff906a)),
              const SizedBox(width: 10),
              _buildSpecCard('4-4-4', 'Pattern', const Color(0xFFfc7d75)),
              const SizedBox(width: 10),
              _buildSpecCard('2m', 'Duration', const Color(0xFFf5b2ff)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildPhaseChip(String label, bool isCurrent) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: isCurrent ? const Color(0xFFff906a) : const Color(0xFF1a1a1a),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: isCurrent ? Colors.transparent : Colors.white12),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: isCurrent ? const Color(0xFF591700) : Colors.white70,
          fontWeight: FontWeight.w900,
          fontSize: 12,
        ),
      ),
    );
  }

  Widget _buildSpecCard(String val, String label, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
          color: const Color(0xFF1a1a1a),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.white10),
        ),
        child: Column(
          children: [
            Text(val, style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: color)),
            const SizedBox(height: 4),
            Text(label.toUpperCase(), style: const TextStyle(fontSize: 9, fontWeight: FontWeight.bold, color: Colors.grey, letterSpacing: 1.0)),
          ],
        ),
      ),
    );
  }
}
