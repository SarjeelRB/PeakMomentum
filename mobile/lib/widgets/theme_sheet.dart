import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../services/theme_service.dart';

class ThemeSheet extends StatefulWidget {
  const ThemeSheet({super.key});

  static Future<void> show(BuildContext context) {
    return showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) => const ThemeSheet(),
    );
  }

  @override
  State<ThemeSheet> createState() => _ThemeSheetState();
}

class _ThemeSheetState extends State<ThemeSheet> {
  late String _selectedId;

  @override
  void initState() {
    super.initState();
    _selectedId = ThemeService.instance.current.id;
  }

  Gradient _swatchGradient(AppTheme t) {
    switch (t.id) {
      case 'white':
        return const LinearGradient(
          colors: [Color(0xFFF6F6F8), Color(0xFFD95B32)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        );
      case 'green':
        return const LinearGradient(
          colors: [Color(0xFF060D08), Color(0xFF3FE06D)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        );
      case 'orange':
      default:
        return const LinearGradient(
          colors: [Color(0xFF0E0E10), Color(0xFFFF906A)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final preview = AppTheme.fromId(_selectedId);

    return AnimatedContainer(
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOut,
      decoration: BoxDecoration(
        color: preview.cardBg,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        border: Border(top: BorderSide(color: preview.border, width: 1)),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: preview.textSub.withOpacity(0.35),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 18),
            Text(
              'Choose Theme',
              style: GoogleFonts.epilogue(
                fontSize: 22,
                fontWeight: FontWeight.w900,
                color: preview.text,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Orange is default. Pick any style and tap Apply.',
              style: GoogleFonts.manrope(
                fontSize: 12,
                color: preview.textSub,
              ),
            ),
            const SizedBox(height: 24),

            // 3 Theme Swatches
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: AppTheme.all.map((t) {
                final isSelected = t.id == _selectedId;
                final checkColor = t.id == 'white'
                    ? const Color(0xFF111114)
                    : (t.id == 'green' ? const Color(0xFF04210E) : Colors.white);

                return GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => setState(() => _selectedId = t.id),
                  child: Column(
                    children: [
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 180),
                        width: 58,
                        height: 58,
                        decoration: BoxDecoration(
                          gradient: _swatchGradient(t),
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: isSelected ? t.accent : preview.hairline,
                            width: isSelected ? 3 : 1,
                          ),
                        ),
                        alignment: Alignment.center,
                        child: isSelected
                            ? Icon(Icons.check_rounded, size: 24, color: checkColor)
                            : null,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        t.name,
                        style: GoogleFonts.manrope(
                          fontSize: 12,
                          fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
                          color: isSelected ? preview.text : preview.textSub,
                        ),
                      ),
                    ],
                  ),
                );
              }).toList(),
            ),

            const SizedBox(height: 28),

            SizedBox(
              width: double.infinity,
              height: 52,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: preview.primary,
                  foregroundColor: preview.onAccent,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  elevation: 0,
                ),
                onPressed: () {
                  ThemeService.instance.setTheme(_selectedId);
                  Navigator.pop(context);
                },
                child: Text(
                  'APPLY ${preview.name.toUpperCase()}',
                  style: GoogleFonts.manrope(
                    fontWeight: FontWeight.w900,
                    letterSpacing: 1.4,
                    fontSize: 13,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 10),
          ],
        ),
      ),
    );
  }
}
