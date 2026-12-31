import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../services/coach_service.dart';
import '../services/habit_storage_service.dart';
import '../services/shield_service.dart';
import '../services/theme_service.dart';

class WeeklyReviewSheet extends StatefulWidget {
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
  State<WeeklyReviewSheet> createState() => _WeeklyReviewSheetState();
}

class _WeeklyReviewSheetState extends State<WeeklyReviewSheet> {
  WeeklyStats? _stats;
  bool _loadingStats = true;
  String? _analysis;
  bool _loadingAnalysis = false;
  String? _analysisError;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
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
    final theme = ThemeService.instance.current;
    final stats = _stats;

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
                    stats?.dateRangeLabel ?? 'WEEKLY PERFORMANCE',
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
            child: _loadingStats || stats == null
                ? const Center(child: CircularProgressIndicator())
                : !stats.hasData
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Text(
                            'No habit or focus data recorded yet for ${stats.dateRangeLabel}.',
                            textAlign: TextAlign.center,
                            style: GoogleFonts.manrope(color: theme.textSub, fontSize: 13.5),
                          ),
                        ),
                      )
                    : ListView(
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
                                          color: theme.cardBg,
                                          borderRadius: BorderRadius.circular(6),
                                        ),
                                      ),
                                      const SizedBox(height: 8),
                                      Container(
                                        height: 12,
                                        width: 200,
                                        decoration: BoxDecoration(
                                          color: theme.cardBg,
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
                                        style: GoogleFonts.manrope(
                                          color: const Color(0xFFFF716C),
                                          fontSize: 13,
                                        ),
                                      ),
                                      const SizedBox(height: 8),
                                      TextButton.icon(
                                        onPressed: () =>
                                            _loadOrFetchAnalysis(stats, forceRefresh: true),
                                        icon: Icon(Icons.refresh, size: 16, color: theme.primary),
                                        label: Text(
                                          'Retry',
                                          style: GoogleFonts.manrope(
                                            color: theme.primary,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ),
                                    ],
                                  )
                                else
                                  Text(
                                    _analysis ?? '',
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
                                  children: stats.days
                                      .map((d) => _buildDayBar(d.singleLabel, d.completion, theme))
                                      .toList(),
                                ),
                              ],
                            ),
                          ),

                          const SizedBox(height: 16),

                          // Stats breakdown
                          Row(
                            children: [
                              _buildStatBox('${stats.focusMinutes}m', 'Total Focus', theme.primary, theme),
                              const SizedBox(width: 10),
                              _buildStatBox(
                                '${stats.completedTargets}/${stats.totalTargets}',
                                'Habits Cleared',
                                theme.secondary,
                                theme,
                              ),
                              const SizedBox(width: 10),
                              _buildStatBox('${stats.blockedAttempts}', 'Blocked', theme.tertiary, theme),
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
    final clamped = pct.clamp(0.0, 1.0);
    return Column(
      children: [
        Container(
          width: 24,
          height: (90 * clamped).clamp(4.0, 90.0),
          decoration: BoxDecoration(
            color: clamped >= 1.0 ? theme.primary : theme.primary.withOpacity(clamped * 0.7 + 0.2),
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
