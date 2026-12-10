import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../services/theme_service.dart';

class WeeklyReportScreen extends StatelessWidget {
  const WeeklyReportScreen({super.key});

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
            title: Text(
              'WEEKLY REPORT',
              style: GoogleFonts.manrope(
                fontWeight: FontWeight.w900,
                letterSpacing: 1.8,
                fontSize: 15,
                color: theme.primary,
              ),
            ),
          ),
          body: ListView(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
            children: [
              Text(
                'NOVEMBER 26 — DECEMBER 2, 2026',
                style: GoogleFonts.manrope(
                  color: theme.textSub,
                  fontSize: 10.5,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1.4,
                ),
              ),
              const SizedBox(height: 4),
              RichText(
                text: TextSpan(
                  style: GoogleFonts.epilogue(
                    fontSize: 36,
                    fontWeight: FontWeight.w900,
                    height: 1.08,
                    letterSpacing: -1.0,
                  ),
                  children: [
                    TextSpan(text: 'Momentum is\n', style: TextStyle(color: theme.text)),
                    TextSpan(text: 'Building.', style: TextStyle(color: theme.primary)),
                  ],
                ),
              ),
              const SizedBox(height: 18),

              // 3 KPI Cards
              Row(
                children: [
                  _buildKpiCard('88', 'FOCUS SCORE', '+12% vs last wk', theme.primary, theme),
                  const SizedBox(width: 10),
                  _buildKpiCard('42.5h', 'ACTIVE HOURS', '-4% vs last wk', theme.tertiary, theme),
                  const SizedBox(width: 10),
                  _buildKpiCard('75%', 'COMPLETION', '21/28 targets', theme.secondary, theme),
                ],
              ),
              const SizedBox(height: 14),

              // Time Protected Card
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: theme.cardBg,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: theme.primary.withOpacity(0.28)),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        color: theme.primary.withOpacity(0.14),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Icon(Icons.shield_rounded, color: theme.primary, size: 26),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'TIME PROTECTED',
                            style: GoogleFonts.manrope(
                              fontSize: 10,
                              fontWeight: FontWeight.w900,
                              color: theme.textSub,
                              letterSpacing: 1.2,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '6h 48m saved',
                            style: GoogleFonts.epilogue(
                              fontSize: 22,
                              fontWeight: FontWeight.w900,
                              color: theme.text,
                            ),
                          ),
                          Text(
                            'Shield blocked 38 impulsive opens this week',
                            style: GoogleFonts.manrope(fontSize: 11.5, color: theme.textSub),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),

              // Momentum Volatility
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: theme.cardBg,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: theme.border.withOpacity(0.3)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Momentum Volatility',
                      style: GoogleFonts.epilogue(fontSize: 17, fontWeight: FontWeight.w900, color: theme.text),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'High focus maintained during mid-week sprints',
                      style: GoogleFonts.manrope(fontSize: 11.5, color: theme.textSub),
                    ),
                    const SizedBox(height: 18),
                    SizedBox(
                      height: 90,
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          _buildDayColumn('MON', 0.65, theme),
                          _buildDayColumn('TUE', 0.85, theme),
                          _buildDayColumn('WED', 0.95, theme),
                          _buildDayColumn('THU', 1.0, theme),
                          _buildDayColumn('FRI', 0.78, theme),
                          _buildDayColumn('SAT', 0.55, theme),
                          _buildDayColumn('SUN', 0.60, theme),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),

              // Focus Distribution
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: theme.cardBg,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: theme.border.withOpacity(0.3)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Focus Distribution',
                      style: GoogleFonts.epilogue(fontSize: 17, fontWeight: FontWeight.w900, color: theme.text),
                    ),
                    const SizedBox(height: 14),
                    _buildDistBar('Deep Work Tools', 0.64, theme.primary, theme),
                    const SizedBox(height: 12),
                    _buildDistBar('Creative Suite', 0.22, theme.tertiary, theme),
                    const SizedBox(height: 12),
                    _buildDistBar('Social & Distraction', 0.14, theme.secondary, theme),
                  ],
                ),
              ),
              const SizedBox(height: 14),

              // Habit Success Breakdown
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: theme.cardBg,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: theme.border.withOpacity(0.3)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Top Habits',
                      style: GoogleFonts.epilogue(fontSize: 17, fontWeight: FontWeight.w900, color: theme.text),
                    ),
                    const SizedBox(height: 14),
                    _buildHabitRow(Icons.fitness_center_rounded, 'Morning Training', '6/7 days completed', '85%', theme.primary, theme),
                    const SizedBox(height: 12),
                    _buildHabitRow(Icons.menu_book_rounded, 'Daily Reading', '5/7 days completed', '71%', theme.tertiary, theme),
                  ],
                ),
              ),

              const SizedBox(height: 40),
            ],
          ),
        );
      },
    );
  }

  Widget _buildKpiCard(String val, String label, String delta, Color color, AppTheme theme) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 10),
        decoration: BoxDecoration(
          color: theme.cardBg,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: theme.border.withOpacity(0.3)),
        ),
        child: Column(
          children: [
            Text(val, style: GoogleFonts.epilogue(fontSize: 24, fontWeight: FontWeight.w900, color: color)),
            const SizedBox(height: 4),
            Text(
              label,
              textAlign: TextAlign.center,
              style: GoogleFonts.manrope(fontSize: 9, fontWeight: FontWeight.w900, color: theme.textSub, letterSpacing: 0.8),
            ),
            const SizedBox(height: 4),
            Text(
              delta,
              textAlign: TextAlign.center,
              style: GoogleFonts.manrope(fontSize: 9.5, fontWeight: FontWeight.bold, color: theme.textSub),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDayColumn(String day, double pct, AppTheme theme) {
    return Expanded(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          Container(
            width: 22,
            height: 62 * pct,
            decoration: BoxDecoration(
              color: pct >= 0.85 ? theme.primary : theme.primary.withOpacity(0.35),
              borderRadius: BorderRadius.circular(6),
            ),
          ),
          const SizedBox(height: 6),
          Text(day, style: GoogleFonts.manrope(fontSize: 9.5, fontWeight: FontWeight.w900, color: theme.textSub)),
        ],
      ),
    );
  }

  Widget _buildDistBar(String label, double pct, Color color, AppTheme theme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(label, style: GoogleFonts.manrope(fontSize: 13, fontWeight: FontWeight.w700, color: theme.text)),
            Text('${(pct * 100).toInt()}%', style: GoogleFonts.manrope(fontSize: 13, fontWeight: FontWeight.w900, color: color)),
          ],
        ),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(6),
          child: LinearProgressIndicator(
            value: pct,
            minHeight: 8,
            backgroundColor: theme.surfaceVariant,
            valueColor: AlwaysStoppedAnimation<Color>(color),
          ),
        ),
      ],
    );
  }

  Widget _buildHabitRow(IconData icon, String title, String sub, String pct, Color color, AppTheme theme) {
    return Row(
      children: [
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: color.withOpacity(0.14),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, color: color, size: 20),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: GoogleFonts.manrope(fontWeight: FontWeight.w800, fontSize: 13.5, color: theme.text)),
              Text(sub, style: GoogleFonts.manrope(fontSize: 11, color: theme.textSub)),
            ],
          ),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          decoration: BoxDecoration(
            color: color.withOpacity(0.14),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Text(pct, style: GoogleFonts.manrope(fontSize: 11.5, fontWeight: FontWeight.w900, color: color)),
        ),
      ],
    );
  }
}
