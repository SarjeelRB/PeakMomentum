import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../services/theme_service.dart';

class OutlinedBoltIcon extends StatelessWidget {
  final double size;
  final Color? color;

  const OutlinedBoltIcon({
    super.key,
    this.size = 20,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    final effectiveColor = color ?? ThemeService.instance.current.primary;
    return CustomPaint(
      size: Size(size * 0.72, size),
      painter: _OutlinedBoltPainter(color: effectiveColor),
    );
  }
}

class _OutlinedBoltPainter extends CustomPainter {
  final Color color;
  _OutlinedBoltPainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    final path = Path();
    path.moveTo(w * 0.65, 0);
    path.lineTo(0, h * 0.54);
    path.lineTo(w * 0.44, h * 0.54);
    path.lineTo(w * 0.28, h);
    path.lineTo(w, h * 0.42);
    path.lineTo(w * 0.54, h * 0.42);
    path.close();

    final strokePaint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0
      ..strokeJoin = StrokeJoin.round
      ..strokeCap = StrokeCap.round;

    final fillPaint = Paint()
      ..color = color.withOpacity(0.12)
      ..style = PaintingStyle.fill;

    canvas.drawPath(path, fillPaint);
    canvas.drawPath(path, strokePaint);
  }

  @override
  bool shouldRepaint(covariant _OutlinedBoltPainter oldDelegate) => oldDelegate.color != color;
}

class BrandHeaderTitle extends StatelessWidget {
  const BrandHeaderTitle({super.key});

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: ThemeService.instance,
      builder: (context, _) {
        final theme = ThemeService.instance.current;

        return Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            OutlinedBoltIcon(size: 22, color: theme.primary),
            const SizedBox(width: 8),
            if (theme.id == 'dark')
              Text(
                'PEAKMOMENTUM',
                style: GoogleFonts.epilogue(
                  fontWeight: FontWeight.w900,
                  letterSpacing: 2.5,
                  color: const Color(0xFFFF906A),
                  fontSize: 17,
                ),
              )
            else
              RichText(
                text: TextSpan(
                  style: GoogleFonts.epilogue(
                    fontWeight: FontWeight.w900,
                    letterSpacing: 2.5,
                    fontSize: 17,
                  ),
                  children: [
                    TextSpan(
                      text: 'PEAK',
                      style: TextStyle(color: theme.primary),
                    ),
                    TextSpan(
                      text: 'MOMENTUM',
                      style: TextStyle(color: theme.text),
                    ),
                  ],
                ),
              ),
          ],
        );
      },
    );
  }
}

class BrandPmAvatarButton extends StatelessWidget {
  final VoidCallback onTap;

  const BrandPmAvatarButton({super.key, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: ThemeService.instance,
      builder: (context, _) {
        final theme = ThemeService.instance.current;

        return GestureDetector(
          onTap: onTap,
          child: Container(
            margin: const EdgeInsets.only(right: 16),
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: theme.cardBg,
              shape: BoxShape.circle,
              border: Border.all(color: theme.primary, width: 2),
              boxShadow: [
                BoxShadow(
                  color: theme.primary.withOpacity(0.35),
                  blurRadius: 10,
                  spreadRadius: 1,
                ),
              ],
            ),
            alignment: Alignment.center,
            child: Text(
              'PM',
              style: GoogleFonts.epilogue(
                color: theme.primary,
                fontSize: 11,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
        );
      },
    );
  }
}
