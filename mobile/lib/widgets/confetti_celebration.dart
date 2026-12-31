import 'dart:math';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../services/theme_service.dart';

class ConfettiParticle {
  double x;
  double y;
  double vx;
  double vy;
  double size;
  Color color;
  double rotation;
  double rotationSpeed;

  ConfettiParticle({
    required this.x,
    required this.y,
    required this.vx,
    required this.vy,
    required this.size,
    required this.color,
    required this.rotation,
    required this.rotationSpeed,
  });
}

class ConfettiCelebrationDialog extends StatefulWidget {
  final int streakDays;

  const ConfettiCelebrationDialog({super.key, required this.streakDays});

  static void show(BuildContext context, int streak) {
    showDialog(
      context: context,
      barrierDismissible: true,
      builder: (_) => ConfettiCelebrationDialog(streakDays: streak),
    );
  }

  @override
  State<ConfettiCelebrationDialog> createState() => _ConfettiCelebrationDialogState();
}

class _ConfettiCelebrationDialogState extends State<ConfettiCelebrationDialog>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  final List<ConfettiParticle> _particles = [];
  final Random _rng = Random();

  final List<Color> _colors = const [
    Color(0xFFFF906A),
    Color(0xFFFC7D75),
    Color(0xFFF5B2FF),
    Color(0xFFFFD166),
    Color(0xFF06D6A0),
    Color(0xFF118AB2),
  ];

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: const Duration(seconds: 3))
      ..addListener(_updateParticles)
      ..forward();

    for (int i = 0; i < 70; i++) {
      _particles.add(
        ConfettiParticle(
          x: 0.5 + (_rng.nextDouble() - 0.5) * 0.2,
          y: 0.35,
          vx: (_rng.nextDouble() - 0.5) * 1.8,
          vy: -_rng.nextDouble() * 2.2 - 0.8,
          size: _rng.nextDouble() * 8 + 4,
          color: _colors[_rng.nextInt(_colors.length)],
          rotation: _rng.nextDouble() * 2 * pi,
          rotationSpeed: (_rng.nextDouble() - 0.5) * 0.2,
        ),
      );
    }
  }

  void _updateParticles() {
    for (var p in _particles) {
      p.x += p.vx * 0.016;
      p.y += p.vy * 0.016;
      p.vy += 3.5 * 0.016; // gravity
      p.rotation += p.rotationSpeed;
    }
    setState(() {});
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = ThemeService.instance.current;
    return Dialog(
      backgroundColor: Colors.transparent,
      elevation: 0,
      insetPadding: const EdgeInsets.symmetric(horizontal: 24),
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Particle canvas
          Positioned.fill(
            child: CustomPaint(
              painter: _ConfettiPainter(_particles),
            ),
          ),

          // Celebration Card
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 28),
            decoration: BoxDecoration(
              color: theme.surface,
              borderRadius: BorderRadius.circular(28),
              border: Border.all(color: theme.accent.withOpacity(0.45), width: 1.5),
              boxShadow: [
                BoxShadow(
                  color: theme.accent.withOpacity(0.2),
                  blurRadius: 30,
                  spreadRadius: 2,
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text('🎉', style: TextStyle(fontSize: 48)),
                const SizedBox(height: 12),
                Text(
                  '100% MOMENTUM WON!',
                  textAlign: TextAlign.center,
                  style: GoogleFonts.epilogue(
                    fontSize: 22,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 1.2,
                    color: theme.text,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'All habits completed today. Your discipline is compounding into unstoppable momentum.',
                  textAlign: TextAlign.center,
                  style: GoogleFonts.manrope(
                    fontSize: 13,
                    color: theme.textSecondary,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 18),

                // Streak Banner
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                  decoration: BoxDecoration(
                    color: theme.accent.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text('🔥', style: TextStyle(fontSize: 20)),
                      const SizedBox(width: 8),
                      Text(
                        '${widget.streakDays}-DAY STREAK EXTENDED',
                        style: GoogleFonts.epilogue(
                          fontWeight: FontWeight.w900,
                          fontSize: 13,
                          color: theme.accent,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),

                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: theme.accent,
                      foregroundColor: theme.onAccent,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      elevation: 0,
                    ),
                    onPressed: () => Navigator.pop(context),
                    child: Text(
                      'CONTINUE CRUSHING IT ⚡',
                      style: GoogleFonts.manrope(fontWeight: FontWeight.w900, fontSize: 13),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ConfettiPainter extends CustomPainter {
  final List<ConfettiParticle> particles;
  _ConfettiPainter(this.particles);

  @override
  void paint(Canvas canvas, Size size) {
    for (var p in particles) {
      final cx = p.x * size.width;
      final cy = p.y * size.height;

      canvas.save();
      canvas.translate(cx, cy);
      canvas.rotate(p.rotation);

      final paint = Paint()..color = p.color;
      canvas.drawRect(
        Rect.fromCenter(center: Offset.zero, width: p.size, height: p.size * 0.6),
        paint,
      );
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant _ConfettiPainter oldDelegate) => true;
}
