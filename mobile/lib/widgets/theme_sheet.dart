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

  @override
  Widget build(BuildContext context) {
    final theme = ThemeService.instance.current;

    return Container(
      decoration: BoxDecoration(
        color: theme.cardBg,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        border: Border(top: BorderSide(color: theme.border, width: 1)),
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
                  color: theme.textSub.withOpacity(0.3),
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
                color: theme.text,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Pick your mood. Change anytime.',
              style: GoogleFonts.manrope(
                fontSize: 12,
                color: theme.textSub,
              ),
            ),
            const SizedBox(height: 24),

            // 4 Swatches Grid
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: AppTheme.all.map((t) {
                final isSelected = t.id == _selectedId;

                Gradient gradient;
                if (t.id == 'dark') {
                  gradient = const LinearGradient(
                    colors: [Color(0xFF0e0e0e), Color(0xFF262626)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  );
                } else if (t.id == 'light') {
                  gradient = const LinearGradient(
                    colors: [Color(0xFFf5f4f4), Color(0xFFffffff)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  );
                } else if (t.id == 'midnight') {
                  gradient = const LinearGradient(
                    colors: [Color(0xFF000000), Color(0xFF7c6aff)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  );
                } else {
                  gradient = const LinearGradient(
                    colors: [Color(0xFF0f0a1e), Color(0xFFd946ef)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  );
                }

                return GestureDetector(
                  onTap: () {
                    setState(() => _selectedId = t.id);
                    ThemeService.instance.setTheme(t.id);
                  },
                  child: Column(
                    children: [
                      Container(
                        width: 58,
                        height: 58,
                        decoration: BoxDecoration(
                          gradient: gradient,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: isSelected ? t.primary : (t.id == 'light' ? Colors.grey.shade400 : theme.border),
                            width: isSelected ? 3 : 1.5,
                          ),
                          boxShadow: isSelected
                              ? [
                                  BoxShadow(
                                    color: t.primary.withOpacity(0.5),
                                    blurRadius: 14,
                                    spreadRadius: 2,
                                  ),
                                ]
                              : null,
                        ),
                        alignment: Alignment.center,
                        child: isSelected
                            ? Icon(Icons.check, size: 22, color: t.id == 'light' ? const Color(0xFFc94f20) : Colors.white)
                            : null,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        t.name,
                        style: GoogleFonts.manrope(
                          fontSize: 12,
                          fontWeight: isSelected ? FontWeight.w900 : FontWeight.bold,
                          color: isSelected ? t.primary : theme.textSub,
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
                  backgroundColor: theme.primary,
                  foregroundColor: theme.primaryDark,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  elevation: 0,
                ),
                onPressed: () {
                  ThemeService.instance.setTheme(_selectedId);
                  Navigator.pop(context);
                },
                child: Text(
                  'APPLY',
                  style: GoogleFonts.manrope(
                    fontWeight: FontWeight.w900,
                    letterSpacing: 1.5,
                    fontSize: 14,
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
