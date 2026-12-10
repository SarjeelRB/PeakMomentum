import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../services/theme_service.dart';

class FocusBlockedScreen extends StatelessWidget {
  final String appName;
  final String windowLabel;
  final String endsIn;
  final int todayUsageMins;
  final int attempts;

  const FocusBlockedScreen({
    super.key,
    this.appName = 'Instagram',
    this.windowLabel = '5:00 PM to 8:00 PM',
    this.endsIn = '2h 15m',
    this.todayUsageMins = 0,
    this.attempts = 1,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: ThemeService.instance,
      builder: (context, _) {
        final theme = ThemeService.instance.current;

        return Scaffold(
          backgroundColor: theme.bg,
          appBar: AppBar(
            backgroundColor: Colors.transparent,
            elevation: 0,
            iconTheme: IconThemeData(color: theme.text),
            title: Row(
              children: [
                Icon(Icons.bolt_rounded, color: theme.primary, size: 20),
                const SizedBox(width: 6),
                Text(
                  'PEAKMOMENTUM',
                  style: GoogleFonts.manrope(
                    fontWeight: FontWeight.w900,
                    letterSpacing: 1.5,
                    fontSize: 13,
                    color: theme.text,
                  ),
                ),
              ],
            ),
          ),
          body: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Spacer(),
                Container(
                  width: 96,
                  height: 96,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: theme.primary.withOpacity(0.14),
                    border: Border.all(color: theme.primary.withOpacity(0.5), width: 2),
                    boxShadow: [
                      BoxShadow(
                        color: theme.primary.withOpacity(0.22),
                        blurRadius: 32,
                        spreadRadius: 4,
                      ),
                    ],
                  ),
                  child: Icon(Icons.lock_rounded, size: 42, color: theme.primary),
                ),
                const SizedBox(height: 28),
                Text(
                  'FOCUS TIME\nACTIVE',
                  textAlign: TextAlign.center,
                  style: GoogleFonts.epilogue(
                    fontSize: 38,
                    fontWeight: FontWeight.w900,
                    height: 1.05,
                    letterSpacing: -1.0,
                    color: theme.text,
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  'Focus window set from $windowLabel.\n$appName access is currently restricted.',
                  textAlign: TextAlign.center,
                  style: GoogleFonts.manrope(
                    fontSize: 14,
                    color: theme.textSub,
                    height: 1.5,
                  ),
                ),
                const SizedBox(height: 28),

                // Stats row
                Row(
                  children: [
                    Expanded(
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 18),
                        decoration: BoxDecoration(
                          color: theme.cardBg,
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(color: theme.border.withOpacity(0.3)),
                        ),
                        child: Column(
                          children: [
                            Text(
                              "TODAY'S USAGE",
                              style: GoogleFonts.manrope(fontSize: 10, fontWeight: FontWeight.w900, color: theme.textSub, letterSpacing: 1.1),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              '${todayUsageMins}m',
                              style: GoogleFonts.epilogue(fontSize: 28, fontWeight: FontWeight.w900, color: theme.primary),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 18),
                        decoration: BoxDecoration(
                          color: theme.cardBg,
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(color: theme.border.withOpacity(0.3)),
                        ),
                        child: Column(
                          children: [
                            Text(
                              'ATTEMPTS',
                              style: GoogleFonts.manrope(fontSize: 10, fontWeight: FontWeight.w900, color: theme.textSub, letterSpacing: 1.1),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              '$attempts',
                              style: GoogleFonts.epilogue(fontSize: 28, fontWeight: FontWeight.w900, color: theme.secondary),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // Countdown pill
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                  decoration: BoxDecoration(
                    color: theme.surfaceVariant,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.schedule_rounded, size: 16, color: theme.primary),
                      const SizedBox(width: 8),
                      Text(
                        'Focus ends in $endsIn',
                        style: GoogleFonts.manrope(fontSize: 12.5, fontWeight: FontWeight.w800, color: theme.text),
                      ),
                    ],
                  ),
                ),

                const Spacer(),

                SizedBox(
                  width: double.infinity,
                  height: 54,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: theme.primary,
                      foregroundColor: theme.primaryDark,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                      elevation: 0,
                    ),
                    onPressed: () => Navigator.of(context).pop(),
                    child: Text(
                      'GO TO HABITS',
                      style: GoogleFonts.manrope(fontWeight: FontWeight.w900, letterSpacing: 1.5, fontSize: 14),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
              ],
            ),
          ),
        );
      },
    );
  }
}
