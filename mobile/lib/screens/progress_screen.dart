import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../services/theme_service.dart';
import '../widgets/brand_header.dart';
import 'weekly_report_screen.dart';
import 'settings_screen.dart';

class ProgressScreen extends StatefulWidget {
  const ProgressScreen({super.key});

  @override
  State<ProgressScreen> createState() => _ProgressScreenState();
}

class _ProgressScreenState extends State<ProgressScreen> {
  bool _isHeatmapTab = true;

  // 30 days of activity density
  final List<double> density = const [
    0.2, 0.5, 0.8, 1.0, 0.4, 0.9, 1.0, 0.7, 0.3, 0.6,
    1.0, 1.0, 0.8, 0.5, 0.9, 1.0, 0.6, 0.7, 0.4, 1.0,
    0.8, 0.9, 1.0, 0.7, 0.5, 0.8, 1.0, 0.9, 0.85, 0.75,
  ];

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: ThemeService.instance,
      builder: (context, _) {
        final theme = ThemeService.instance.current;

        return Scaffold(
          backgroundColor: theme.bg,
          appBar: AppBar(
            title: const BrandHeaderTitle(),
            backgroundColor: Colors.transparent,
            elevation: 0,
            actions: [
              BrandPmAvatarButton(
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const SettingsScreen()),
                  );
                },
              ),
            ],
          ),
          body: ListView(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
            children: [
              // Subhead label
              Text(
                'PROGRESS OVERVIEW · NOVEMBER 2026',
                style: GoogleFonts.manrope(
                  color: theme.textSub,
                  fontSize: 11,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1.5,
                ),
              ),
              const SizedBox(height: 4),

              // Big Title: Your Progress
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Your',
                    style: GoogleFonts.epilogue(
                      fontSize: 46,
                      fontWeight: FontWeight.w900,
                      height: 1.05,
                      letterSpacing: -1.5,
                      color: theme.text,
                    ),
                  ),
                  Text(
                    'Progress',
                    style: GoogleFonts.epilogue(
                      fontSize: 46,
                      fontWeight: FontWeight.w900,
                      height: 1.05,
                      letterSpacing: -1.5,
                      color: theme.primary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // Quote card with accent border
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                decoration: BoxDecoration(
                  color: theme.cardBg,
                  borderRadius: const BorderRadius.horizontal(right: Radius.circular(12)),
                  border: Border(
                    left: BorderSide(color: theme.primary, width: 3),
                  ),
                ),
                child: Text(
                  '"The scoreboard doesn\'t lie. Neither does your streak."',
                  style: GoogleFonts.manrope(
                    fontSize: 12,
                    fontStyle: FontStyle.italic,
                    fontWeight: FontWeight.w600,
                    color: theme.textSub,
                    height: 1.5,
                  ),
                ),
              ),
              const SizedBox(height: 18),

              // Heatmap / Stats tab pill buttons
              Row(
                children: [
                  GestureDetector(
                    onTap: () => setState(() => _isHeatmapTab = true),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 10),
                      decoration: BoxDecoration(
                        color: _isHeatmapTab ? theme.surfaceVariant : Colors.transparent,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        'Heatmap',
                        style: GoogleFonts.manrope(
                          fontWeight: FontWeight.w900,
                          fontSize: 13,
                          color: _isHeatmapTab ? theme.primary : theme.textSub,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  GestureDetector(
                    onTap: () => setState(() => _isHeatmapTab = false),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 10),
                      decoration: BoxDecoration(
                        color: !_isHeatmapTab ? theme.surfaceVariant : Colors.transparent,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        'Stats',
                        style: GoogleFonts.manrope(
                          fontWeight: FontWeight.w900,
                          fontSize: 13,
                          color: !_isHeatmapTab ? theme.primary : theme.textSub,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),

              // Weekly Review Card (Interactive Button)
              GestureDetector(
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const WeeklyReportScreen()),
                ),
                child: Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: theme.cardBg,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: theme.primary.withOpacity(0.3)),
                    boxShadow: [
                      BoxShadow(color: theme.primary.withOpacity(0.06), blurRadius: 16),
                    ],
                  ),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        child: Row(
                          children: [
                            _buildEqualizerBar(16, theme),
                            const SizedBox(width: 3),
                            _buildEqualizerBar(24, theme),
                            const SizedBox(width: 3),
                            _buildEqualizerBar(18, theme),
                            const SizedBox(width: 3),
                            _buildEqualizerBar(22, theme),
                          ],
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'WEEKLY REVIEW',
                              style: GoogleFonts.epilogue(
                                color: theme.text,
                                fontSize: 13,
                                fontWeight: FontWeight.w900,
                                letterSpacing: 0.8,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              'Explore your AI summary, achievements & weekly momentum',
                              style: GoogleFonts.manrope(
                                color: theme.textSub,
                                fontSize: 11,
                                height: 1.35,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Icon(Icons.chevron_right, color: theme.primary, size: 22),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 18),

              if (_isHeatmapTab) ...[
                // 30-Day Activity Heatmap Card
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
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Activity Density', style: GoogleFonts.epilogue(fontWeight: FontWeight.w900, fontSize: 16, color: theme.text)),
                              const SizedBox(height: 2),
                              Text('Last 30 Days', style: GoogleFonts.manrope(color: theme.textSub, fontSize: 11)),
                            ],
                          ),
                          Row(
                            children: [
                              Text('LESS ', style: GoogleFonts.manrope(color: theme.textSub, fontSize: 9, fontWeight: FontWeight.bold)),
                              _heatmapLegendBox(0.1, theme),
                              _heatmapLegendBox(0.35, theme),
                              _heatmapLegendBox(0.7, theme),
                              _heatmapLegendBox(1.0, theme),
                              Text(' MORE', style: GoogleFonts.manrope(color: theme.textSub, fontSize: 9, fontWeight: FontWeight.bold)),
                            ],
                          ),
                        ],
                      ),
                      const SizedBox(height: 18),

                      // Heatmap Grid (6 columns x 5 rows = 30 days)
                      GridView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 6,
                          crossAxisSpacing: 8,
                          mainAxisSpacing: 8,
                          childAspectRatio: 1.1,
                        ),
                        itemCount: density.length,
                        itemBuilder: (context, index) {
                          final val = density[index];
                          Color cellColor;
                          if (val <= 0.25) {
                            cellColor = theme.surfaceVariant;
                          } else if (val <= 0.5) {
                            cellColor = theme.primary.withOpacity(0.3);
                          } else if (val <= 0.75) {
                            cellColor = theme.primary.withOpacity(0.65);
                          } else {
                            cellColor = theme.primary;
                          }

                          return Tooltip(
                            message: 'Day ${index + 1}: ${(val * 100).toInt()}% completed',
                            child: Container(
                              decoration: BoxDecoration(
                                color: cellColor,
                                borderRadius: BorderRadius.circular(6),
                              ),
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 14),

                // Today Completion & Best Streak
                Row(
                  children: [
                    Expanded(
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 20),
                        decoration: BoxDecoration(
                          color: theme.cardBg,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: theme.border.withOpacity(0.3)),
                        ),
                        child: Column(
                          children: [
                            Text('TODAY', style: GoogleFonts.manrope(fontSize: 10, fontWeight: FontWeight.w900, color: theme.textSub, letterSpacing: 1.2)),
                            const SizedBox(height: 8),
                            Text('20%', style: GoogleFonts.epilogue(fontSize: 38, fontWeight: FontWeight.w900, color: theme.primary)),
                            const SizedBox(height: 4),
                            Text('Completion', style: GoogleFonts.manrope(fontSize: 11, color: theme.textSub)),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 20),
                        decoration: BoxDecoration(
                          color: theme.cardBg,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: theme.border.withOpacity(0.3)),
                        ),
                        child: Column(
                          children: [
                            Text('BEST STREAK', style: GoogleFonts.manrope(fontSize: 10, fontWeight: FontWeight.w900, color: theme.textSub, letterSpacing: 1.2)),
                            const SizedBox(height: 8),
                            Text('12d', style: GoogleFonts.epilogue(fontSize: 38, fontWeight: FontWeight.w900, color: theme.tertiary)),
                            const SizedBox(height: 4),
                            Text('Perfect days', style: GoogleFonts.manrope(fontSize: 11, color: theme.textSub)),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 14),

                // Total Focus Hours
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
                      Text('TOTAL FOCUS HOURS', style: GoogleFonts.manrope(fontSize: 10, fontWeight: FontWeight.w900, color: theme.textSub, letterSpacing: 1.2)),
                      const SizedBox(height: 8),
                      Text('4.2h', style: GoogleFonts.epilogue(fontSize: 48, fontWeight: FontWeight.w900, color: theme.text)),
                      const SizedBox(height: 12),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(6),
                        child: LinearProgressIndicator(
                          value: 0.42,
                          minHeight: 8,
                          backgroundColor: theme.surfaceVariant,
                          valueColor: AlwaysStoppedAnimation<Color>(theme.primary),
                        ),
                      ),
                      const SizedBox(height: 10),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text('Active Production', style: GoogleFonts.manrope(color: theme.primary, fontSize: 11, fontWeight: FontWeight.bold)),
                          Text('Goal: 10h', style: GoogleFonts.manrope(color: theme.textSub, fontSize: 11)),
                        ],
                      ),
                    ],
                  ),
                ),
              ] else ...[
                // Stats View (matching PeakMomentum_v5.html)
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
                      Text('Category Breakdown', style: GoogleFonts.epilogue(fontSize: 18, fontWeight: FontWeight.w900, color: theme.text)),
                      const SizedBox(height: 16),
                      _buildCategoryBar('Productivity', 0.92, theme.primary, theme.secondary, theme),
                      const SizedBox(height: 12),
                      _buildCategoryBar('Wellness', 0.78, theme.tertiary, theme.secondary, theme),
                      const SizedBox(height: 12),
                      _buildCategoryBar('Mindset', 0.65, theme.secondary, theme.primary, theme),
                      const SizedBox(height: 12),
                      _buildCategoryBar('Fitness', 0.88, theme.primary, theme.tertiary, theme),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 20),
                        decoration: BoxDecoration(
                          color: theme.cardBg,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: theme.border.withOpacity(0.3)),
                        ),
                        child: Column(
                          children: [
                            Icon(Icons.bolt_rounded, color: theme.primary, size: 32),
                            const SizedBox(height: 6),
                            Text('92%', style: GoogleFonts.epilogue(fontSize: 32, fontWeight: FontWeight.w900, color: theme.primary)),
                            const SizedBox(height: 4),
                            Text('FOCUS SCORE', style: GoogleFonts.manrope(fontSize: 10, fontWeight: FontWeight.w900, color: theme.textSub, letterSpacing: 1.0)),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 20),
                        decoration: BoxDecoration(
                          color: theme.cardBg,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: theme.border.withOpacity(0.3)),
                        ),
                        child: Column(
                          children: [
                            Icon(Icons.military_tech_rounded, color: theme.tertiary, size: 32),
                            const SizedBox(height: 6),
                            Text('4', style: GoogleFonts.epilogue(fontSize: 32, fontWeight: FontWeight.w900, color: theme.tertiary)),
                            const SizedBox(height: 4),
                            Text('BADGES EARNED', style: GoogleFonts.manrope(fontSize: 10, fontWeight: FontWeight.w900, color: theme.textSub, letterSpacing: 1.0)),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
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
                      Text('Consistency Score', style: GoogleFonts.epilogue(fontSize: 18, fontWeight: FontWeight.w900, color: theme.text)),
                      const SizedBox(height: 4),
                      Text('Based on the last 7 days · Keep going!', style: GoogleFonts.manrope(fontSize: 11, color: theme.textSub)),
                      const SizedBox(height: 16),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.baseline,
                        textBaseline: TextBaseline.alphabetic,
                        children: [
                          Text('88', style: GoogleFonts.epilogue(fontSize: 54, fontWeight: FontWeight.w900, color: theme.primary)),
                          Text('/100', style: GoogleFonts.epilogue(fontSize: 20, fontWeight: FontWeight.bold, color: theme.textSub)),
                          const SizedBox(width: 14),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: theme.primary.withOpacity(0.15),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              'RISING',
                              style: GoogleFonts.manrope(fontSize: 11, fontWeight: FontWeight.w900, color: theme.primary),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],

              const SizedBox(height: 26),

              // ── THIS WEEK: PROGRESS SNAPSHOT (from PeakMomentum_v5.html) ──
              Text(
                'THIS WEEK',
                style: GoogleFonts.manrope(
                  color: theme.textSub,
                  fontSize: 11,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1.5,
                ),
              ),
              const SizedBox(height: 4),
              RichText(
                text: TextSpan(
                  style: GoogleFonts.epilogue(fontSize: 30, fontWeight: FontWeight.w900, height: 1.08),
                  children: [
                    TextSpan(text: 'Progress\n', style: TextStyle(color: theme.text)),
                    TextSpan(text: 'Snapshot', style: TextStyle(color: theme.primary)),
                  ],
                ),
              ),
              const SizedBox(height: 14),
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
                      'TOTAL FOCUS TIME THIS WEEK',
                      style: GoogleFonts.manrope(fontSize: 10, fontWeight: FontWeight.w900, color: theme.textSub, letterSpacing: 1.2),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.baseline,
                      textBaseline: TextBaseline.alphabetic,
                      children: [
                        Text('4', style: GoogleFonts.epilogue(fontSize: 44, fontWeight: FontWeight.w900, color: theme.text)),
                        Text('h ', style: GoogleFonts.epilogue(fontSize: 20, fontWeight: FontWeight.bold, color: theme.textSub)),
                        Text('12', style: GoogleFonts.epilogue(fontSize: 44, fontWeight: FontWeight.w900, color: theme.text)),
                        Text('m', style: GoogleFonts.epilogue(fontSize: 20, fontWeight: FontWeight.bold, color: theme.textSub)),
                      ],
                    ),
                    const SizedBox(height: 16),
                    SizedBox(
                      height: 68,
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          _buildWeekBar('M', 0.45, theme),
                          _buildWeekBar('T', 0.80, theme),
                          _buildWeekBar('W', 0.60, theme),
                          _buildWeekBar('T', 0.95, theme),
                          _buildWeekBar('F', 0.70, theme),
                          _buildWeekBar('S', 0.50, theme),
                          _buildWeekBar('S', 0.35, theme),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: theme.cardBg,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: theme.primary.withOpacity(0.25)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.psychology_rounded, color: theme.primary, size: 20),
                        const SizedBox(width: 8),
                        Text(
                          'WEEKLY AI REPORT · GEMMA',
                          style: GoogleFonts.manrope(fontSize: 10, fontWeight: FontWeight.w900, color: theme.textSub, letterSpacing: 1.2),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Text(
                      'Strong mid-week momentum! Your peak focus window was Thursday (95% target). Keep your 7-day streak alive by completing your evening habits before 9 PM.',
                      style: GoogleFonts.manrope(fontSize: 13, color: theme.textSub, height: 1.5),
                    ),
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

  Widget _buildEqualizerBar(double height, AppTheme theme) {
    return Container(
      width: 4,
      height: height,
      decoration: BoxDecoration(
        color: theme.primary,
        borderRadius: BorderRadius.circular(2),
      ),
    );
  }

  Widget _buildCategoryBar(String name, double pct, Color c1, Color c2, AppTheme theme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(name, style: GoogleFonts.manrope(fontSize: 13, fontWeight: FontWeight.bold, color: c1)),
            Text('${(pct * 100).toInt()}%', style: GoogleFonts.manrope(fontSize: 13, fontWeight: FontWeight.w900, color: theme.text)),
          ],
        ),
        const SizedBox(height: 6),
        Container(
          height: 8,
          decoration: BoxDecoration(
            color: theme.surfaceVariant,
            borderRadius: BorderRadius.circular(6),
          ),
          child: FractionallySizedBox(
            alignment: Alignment.centerLeft,
            widthFactor: pct,
            child: Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(colors: [c1, c2]),
                borderRadius: BorderRadius.circular(6),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildWeekBar(String day, double heightFactor, AppTheme theme) {
    return Expanded(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          Container(
            width: 20,
            height: 44 * heightFactor,
            decoration: BoxDecoration(
              color: theme.primary.withOpacity(0.25 + (0.75 * heightFactor)),
              borderRadius: const BorderRadius.vertical(top: Radius.circular(6)),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            day,
            style: GoogleFonts.manrope(fontSize: 10, fontWeight: FontWeight.w900, color: theme.textSub),
          ),
        ],
      ),
    );
  }

  Widget _heatmapLegendBox(double opacity, AppTheme theme) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 2),
      width: 10,
      height: 10,
      decoration: BoxDecoration(
        color: opacity < 0.2 ? theme.surfaceVariant : theme.primary.withOpacity(opacity),
        borderRadius: BorderRadius.circular(2),
      ),
    );
  }
}
