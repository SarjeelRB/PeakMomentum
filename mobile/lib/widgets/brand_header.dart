import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import '../services/auth_service.dart';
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
    final effectiveColor = color ?? ThemeService.instance.current.accent;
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
  bool shouldRepaint(covariant _OutlinedBoltPainter oldDelegate) =>
      oldDelegate.color != color;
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
            OutlinedBoltIcon(size: 20, color: theme.accent),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                'PeakMomentum',
                overflow: TextOverflow.ellipsis,
                style: theme.title.copyWith(color: const Color(0xFFFF8F6B)),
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

  String _initialsFromUser(User? user) {
    final name = user?.displayName?.trim() ?? '';
    if (name.isNotEmpty) {
      final parts = name.split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
      if (parts.length >= 2) {
        return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
      }
      return parts.first.substring(0, parts.first.length >= 2 ? 2 : 1).toUpperCase();
    }
    final email = user?.email?.trim() ?? '';
    if (email.isNotEmpty) {
      final local = email.split('@').first;
      if (local.isNotEmpty) {
        return local.substring(0, local.length >= 2 ? 2 : 1).toUpperCase();
      }
    }
    return '?';
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: Listenable.merge([ThemeService.instance, AuthService.instance]),
      builder: (context, _) {
        final theme = ThemeService.instance.current;
        final initials = _initialsFromUser(FirebaseAuth.instance.currentUser);

        return Padding(
          padding: const EdgeInsets.only(right: 12),
          child: Material(
            color: theme.surfaceHigh,
            shape: const CircleBorder(),
            child: InkWell(
              customBorder: const CircleBorder(),
              onTap: onTap,
              child: SizedBox(
                width: 36,
                height: 36,
                child: Center(
                  child: Text(
                    initials,
                    style: theme.caption.copyWith(
                      color: theme.text,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
