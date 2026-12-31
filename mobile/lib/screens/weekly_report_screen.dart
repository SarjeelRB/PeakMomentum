import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../services/coach_service.dart';
import '../services/habit_storage_service.dart';
import '../services/shield_service.dart';
import '../services/theme_service.dart';
import '../widgets/quote_footer.dart';

class WeeklyReportScreen extends StatefulWidget {
  const WeeklyReportScreen({super.key});

  @override
  State<WeeklyReportScreen> createState() => _WeeklyReportScreenState();
}

class _WeeklyReportScreenState extends State<WeeklyReportScreen> {
  WeeklyStats? _stats;
  bool _loadingStats = true;
  String? _analysis;
  bool _loadingAnalysis = false;
  String? _analysisError;

  @override
  void initState() {
    super.initState();
    _loadReport();
  }

  Future<void> _loadReport() async {
    final shield = ShieldService.instance;
    final stats = await WeeklyStats.load(
      blockedAttempts: shield.blockedAttempts,
      minutesSaved: shield.minutesSaved,
    );
    if (!mounted) return;
    setState(() {
      _stats = stats;
      _loadingStats = false;
    });

    if (stats.hasData) {
      await _loadOrFetchAnalysis(stats);
    }
  }

  Future<void> _loadOrFetchAnalysis(WeeklyStats stats, {bool forceRefresh = false}) async {
    final cacheKey = 'pm_weekly_analysis_${stats.weekCacheKey}';
    final prefs = await SharedPreferences.getInstance();
    if (!forceRefresh) {
      final cached = prefs.getString(cacheKey);
      if (cached != null && cached.isNotEmpty) {
        if (mounted) {
          setState(() {
            _analysis = cached;
            _analysisError = null;
          });
        }
        return;
      }
    }

    if (mounted) {
      setState(() {
        _loadingAnalysis = true;
        _analysisError = null;
      });
    }

    try {
      final ctx = await CoachContext.fromStorage();
      final prompt =
          'Give a 3-sentence weekly review for ${stats.dateRangeLabel}. '
          'Stats: streak=${stats.streak}d, avgCompletion=${stats.avgCompletionPct}%, '
          'targets=${stats.completedTargets}/${stats.totalTargets}, '
          'focusMinutes=${stats.focusMinutes}m, blockedAttempts=${stats.blockedAttempts}.';
      final reply = await CoachService.sendMessage(prompt, const [], ctx);
      await prefs.setString(cacheKey, reply);
      if (!mounted) return;
      setState(() {
        _analysis = reply;
        _loadingAnalysis = false;
      });
    } catch (_) {
      final fallback = CoachService.buildLocalWeeklyReview(
        dateRangeLabel: stats.dateRangeLabel,
        streak: stats.streak,
        avgCompletionPct: stats.avgCompletionPct,
        completedTargets: stats.completedTargets,
        totalTargets: stats.totalTargets,
        focusMinutes: stats.focusMinutes,
        blockedAttempts: stats.blockedAttempts,
      );
      if (!mounted) return;
      setState(() {
        _analysis = fallback;
        _loadingAnalysis = false;
        _analysisError = null;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: ThemeService.instance,
      builder: (context, _) {
        final theme = ThemeService.instance.current;
        final stats = _stats;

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
          body: _loadingStats || stats == null
              ? const Center(child: CircularProgressIndicator())
              : !stats.hasData
                  ? _buildEmptyState(stats, theme)
                  : ListView(
                      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                      children: [
                        Text(
                          stats.dateRangeLabel,
                          style: GoogleFonts.manrope(
                            color: theme.textSub,
                            fontSize: 10.5,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 1.4,
                          ),
                        ),
                        const SizedBox(height: 4),
                        GradientHeading(
                          prefix: 'Momentum is\n',
                          highlighted: 'Building.',
                          style: GoogleFonts.epilogue(
                            fontSize: 36,
                            fontWeight: FontWeight.w900,
                            height: 1.08,
                            letterSpacing: -1.0,
                          ),
                          baseColor: theme.text,
                        ),
                        const SizedBox(height: 18),

                        // 3 KPI Cards
                        Row(
                          children: [
                            _buildKpiCard('${stats.streak}d', 'STREAK', 'Current run', theme.accent, theme),
                            const SizedBox(width: 10),
                            _buildKpiCard('${stats.focusMinutes}m', 'FOCUS TIME', 'Last 7 days', theme.accent, theme),
                            const SizedBox(width: 10),
                            _buildKpiCard(
                              '${stats.avgCompletionPct}%',
                              'COMPLETION',
                              '${stats.completedTargets}/${stats.totalTargets} targets',
                              theme.accent,
                              theme,
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),

                        // Gemini Coach Analysis
                        _buildAnalysisCard(stats, theme),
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
                                      '${stats.minutesSaved}m saved',
                                      style: GoogleFonts.epilogue(
                                        fontSize: 22,
                                        fontWeight: FontWeight.w900,
                                        color: theme.text,
                                      ),
                                    ),
                                    Text(
                                      'Shield blocked ${stats.blockedAttempts} impulsive opens',
                                      style: GoogleFonts.manrope(fontSize: 11.5, color: theme.textSub),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 14),

                        // 7-Day Completion Bar Chart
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
                                '7-Day Completion',
                                style: GoogleFonts.epilogue(fontSize: 17, fontWeight: FontWeight.w900, color: theme.text),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'Daily habit completion across the past 7 days',
                                style: GoogleFonts.manrope(fontSize: 11.5, color: theme.textSub),
                              ),
                              const SizedBox(height: 18),
                              SizedBox(
                                height: 90,
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: stats.days
                                      .map((d) => _buildDayColumn(d.shortLabel, d.completion, theme))
                                      .toList(),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 14),

                        if (stats.topHabits.isNotEmpty)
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
                                ...stats.topHabits.map(
                                  (h) => Padding(
                                    padding: const EdgeInsets.only(bottom: 12),
                                    child: _buildHabitRow(
                                      Icons.check_circle_outline,
                                      h.name,
                                      '${h.category} · ${h.goal}',
                                      h.done ? 'DONE' : 'ACTIVE',
                                      h.done ? theme.primary : theme.tertiary,
                                      theme,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),

                        QuoteFooter(
                          dataLine: stats.streak > 0
                              ? '${stats.streak}-day streak. Keep it going.'
                              : 'Start today. First habit, first win.',
                          bottomPadding: 28,
                        ),
                      ],
                    ),
        );
      },
    );
  }

  Widget _buildEmptyState(WeeklyStats stats, AppTheme theme) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.bar_chart_rounded, size: 52, color: theme.primary.withOpacity(0.6)),
            const SizedBox(height: 14),
            Text(
              'No Weekly Data Yet',
              style: GoogleFonts.epilogue(fontSize: 20, fontWeight: FontWeight.w900, color: theme.text),
            ),
            const SizedBox(height: 8),
            Text(
              'Complete habits or focus sessions during ${stats.dateRangeLabel} to unlock your weekly report.',
              textAlign: TextAlign.center,
              style: GoogleFonts.manrope(fontSize: 13, color: theme.textSub, height: 1.5),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAnalysisCard(WeeklyStats stats, AppTheme theme) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: theme.cardBg,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: theme.primary.withOpacity(0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.psychology_rounded, color: theme.primary, size: 22),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'WEEKLY AI REPORT · PEAK AI',
                  style: GoogleFonts.manrope(
                    color: theme.primary,
                    fontSize: 11,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 1.2,
                  ),
                ),
              ),
              IconButton(
                tooltip: 'Refresh report',
                onPressed: _loadingAnalysis
                    ? null
                    : () => _loadOrFetchAnalysis(stats, forceRefresh: true),
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                icon: Icon(
                  Icons.refresh_rounded,
                  size: 18,
                  color: _loadingAnalysis
                      ? theme.textSub.withOpacity(0.4)
                      : theme.textSub,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          if (_loadingAnalysis)
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  height: 12,
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: theme.surfaceVariant,
                    borderRadius: BorderRadius.circular(6),
                  ),
                ),
                const SizedBox(height: 8),
                Container(
                  height: 12,
                  width: 220,
                  decoration: BoxDecoration(
                    color: theme.surfaceVariant,
                    borderRadius: BorderRadius.circular(6),
                  ),
                ),
              ],
            )
          else if (_analysisError != null)
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _analysisError!,
                  style: GoogleFonts.manrope(color: const Color(0xFFFF716C), fontSize: 13),
                ),
                const SizedBox(height: 8),
                TextButton.icon(
                  onPressed: () => _loadOrFetchAnalysis(stats, forceRefresh: true),
                  icon: Icon(Icons.refresh, size: 16, color: theme.primary),
                  label: Text('Retry', style: GoogleFonts.manrope(color: theme.primary, fontWeight: FontWeight.bold)),
                ),
              ],
            )
          else
            Text(
              _analysis ?? '',
              style: GoogleFonts.manrope(color: theme.text, fontSize: 13, height: 1.5),
            ),
        ],
      ),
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
    final clamped = pct.clamp(0.0, 1.0);
    return Expanded(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          Container(
            width: 22,
            height: (62 * clamped).clamp(4.0, 62.0),
            decoration: BoxDecoration(
              color: clamped >= 0.85 ? theme.primary : theme.primary.withOpacity(0.35),
              borderRadius: BorderRadius.circular(6),
            ),
          ),
          const SizedBox(height: 6),
          Text(day, style: GoogleFonts.manrope(fontSize: 9.5, fontWeight: FontWeight.w900, color: theme.textSub)),
        ],
      ),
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
