import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../services/theme_service.dart';

class WeeklyReviewSheet extends StatelessWidget {
  const WeeklyReviewSheet({super.key});

  static void show(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) => const WeeklyReviewSheet(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = ThemeService.instance.current;

    return Container(
      height: MediaQuery.of(context).size.height * 0.85,
      decoration: BoxDecoration(
        color: theme.cardBg,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        border: Border(top: BorderSide(color: theme.border, width: 1)),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      child: Column(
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
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'WEEKLY PERFORMANCE',
                    style: GoogleFonts.manrope(
                      fontSize: 10,
                      fontWeight: FontWeight.w900,
                      color: theme.primary,
                      letterSpacing: 1.5,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Weekly Review',
                    style: GoogleFonts.epilogue(
                      fontSize: 24,
                      fontWeight: FontWeight.w900,
                      color: theme.text,
                    ),
                  ),
                ],
              ),
              IconButton(
                onPressed: () => Navigator.pop(context),
                icon: Icon(Icons.close, color: theme.textSub),
              ),
            ],
          ),
          const SizedBox(height: 16),

          Expanded(
            child: ListView(
              children: [
                // AI Summary Card
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: theme.surfaceVariant,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: theme.primary.withOpacity(0.3)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(Icons.psychology, color: theme.primary, size: 22),
                          const SizedBox(width: 8),
                          Text(
                            'GEMINI COACH ANALYSIS',
                            style: GoogleFonts.manrope(
                              color: theme.primary,
                              fontSize: 11,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 1.2,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Text(
                        "Outstanding consistency this week! You maintained your 12-day streak and achieved an 84% average completion rate across Deep Work and Fitness. Your digital shield protected 45 minutes of potential doomscrolling. Next week, prioritize evening wind-down to elevate your recovery momentum.",
                        style: GoogleFonts.manrope(
                          color: theme.text,
                          fontSize: 13,
                          height: 1.5,
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 16),

                // 7-Day Completion Bar Chart
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: theme.surfaceVariant,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'DAILY COMPLETIONS',
                        style: GoogleFonts.manrope(
                          fontSize: 10,
                          fontWeight: FontWeight.w900,
                          color: theme.textSub,
                          letterSpacing: 1.2,
                        ),
                      ),
                      const SizedBox(height: 16),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceAround,
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          _buildDayBar('M', 0.8, theme),
                          _buildDayBar('T', 1.0, theme),
                          _buildDayBar('W', 0.6, theme),
                          _buildDayBar('T', 1.0, theme),
                          _buildDayBar('F', 0.9, theme),
                          _buildDayBar('S', 0.7, theme),
                          _buildDayBar('S', 0.85, theme),
                        ],
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 16),

                // Stats breakdown
                Row(
                  children: [
                    _buildStatBox('5.4h', 'Total Focus', theme.primary, theme),
                    const SizedBox(width: 10),
                    _buildStatBox('28/35', 'Habits Cleared', theme.secondary, theme),
                    const SizedBox(width: 10),
                    _buildStatBox('+12', 'League Pts', theme.tertiary, theme),
                  ],
                ),

                const SizedBox(height: 24),
              ],
            ),
          ),

          SizedBox(
            width: double.infinity,
            height: 50,
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: theme.primary,
                foregroundColor: theme.primaryDark,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              ),
              onPressed: () => Navigator.pop(context),
              child: Text(
                'DONE',
                style: GoogleFonts.manrope(fontWeight: FontWeight.w900, letterSpacing: 1.2),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDayBar(String day, double pct, AppTheme theme) {
    return Column(
      children: [
        Container(
          width: 24,
          height: 90 * pct,
          decoration: BoxDecoration(
            color: pct >= 1.0 ? theme.primary : theme.primary.withOpacity(pct * 0.7 + 0.2),
            borderRadius: BorderRadius.circular(6),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          day,
          style: GoogleFonts.manrope(
            fontSize: 11,
            fontWeight: FontWeight.bold,
            color: theme.textSub,
          ),
        ),
      ],
    );
  }

  Widget _buildStatBox(String val, String label, Color color, AppTheme theme) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
          color: theme.surfaceVariant,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          children: [
            Text(val, style: GoogleFonts.epilogue(fontSize: 18, fontWeight: FontWeight.w900, color: color)),
            const SizedBox(height: 4),
            Text(label, style: GoogleFonts.manrope(fontSize: 9, fontWeight: FontWeight.bold, color: theme.textSub)),
          ],
        ),
      ),
    );
  }
}
