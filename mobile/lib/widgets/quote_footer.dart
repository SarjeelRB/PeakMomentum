import 'dart:math';
import 'package:flutter/material.dart';
import '../services/theme_service.dart';

class QuoteFooter extends StatefulWidget {
  final String dataLine;
  final double bottomPadding;

  const QuoteFooter({
    super.key,
    required this.dataLine,
    this.bottomPadding = 24,
  });

  @override
  State<QuoteFooter> createState() => _QuoteFooterState();
}

class _QuoteFooterState extends State<QuoteFooter> {
  static const List<String> _quotes = [
    'The journey is the reward.',
    'Small steps daily. Giant leaps yearly.',
    "Your future self is watching. Don't let him down.",
    'Discipline is choosing what you want most over what you want now.',
    'One focused hour beats five distracted ones.',
    'Consistency turns ordinary days into extraordinary results.',
    'Protect your attention like your life depends on it.',
    'Win the morning, win the day.',
    'Show up especially on the days you do not feel like it.',
    'Momentum is built one kept promise at a time.',
    'Less noise, more action.',
    'You do not rise to your goals; you fall to your habits.',
    'Start before you feel ready.',
    'Quiet progress is still progress.',
    'Every distraction skipped is a vote for your focus.',
    'Hard choices, easy life. Easy choices, hard life.',
    'Stay patient. Stay relentless.',
    'Make today count so tomorrow gets easier.',
    'Focus is a superpower in a noisy world.',
    'Action cures doubt faster than overthinking.',
    'Build systems that make winning automatic.',
    'Never miss twice.',
    'Clarity comes from doing, not waiting.',
    'Your habits are the blueprint of your future.',
    'Keep the streak alive, even if today is just the minimum.',
    'Energy flows where attention goes.',
    'Be stronger than your strongest excuse.',
    'Master the mundane and the milestones follow.',
    'Five minutes of focus can change the trajectory of your day.',
    'Finish what you started.',
  ];

  late int _quoteIndex;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    final dayOfYear = now.difference(DateTime(now.year, 1, 1)).inDays;
    _quoteIndex = dayOfYear % _quotes.length;
  }

  void _nextQuote() {
    final rng = Random();
    int next = (_quoteIndex + 1 + rng.nextInt(_quotes.length - 1)) %
        _quotes.length;
    setState(() => _quoteIndex = next);
  }

  @override
  Widget build(BuildContext context) {
    final theme = ThemeService.instance.current;

    return Padding(
      padding: EdgeInsets.fromLTRB(8, 20, 8, widget.bottomPadding),
      child: Column(
        children: [
          Text(
            widget.dataLine,
            textAlign: TextAlign.center,
            style: theme.caption.copyWith(
              color: theme.textSecondary,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Flexible(
                child: Text(
                  '"${_quotes[_quoteIndex]}"',
                  textAlign: TextAlign.center,
                  style: theme.body.copyWith(
                    color: AppStatsColors.coral,
                    fontStyle: FontStyle.italic,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const SizedBox(width: 4),
              IconButton(
                onPressed: _nextQuote,
                tooltip: 'Another quote',
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(minWidth: 28, minHeight: 28),
                icon: Icon(
                  Icons.refresh_rounded,
                  size: 16,
                  color: theme.textSecondary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 2),
          Text(
            'Daily PeakMomentum reminder',
            textAlign: TextAlign.center,
            style: theme.caption.copyWith(
              color: theme.textSecondary.withOpacity(0.75),
              fontSize: 11,
            ),
          ),
        ],
      ),
    );
  }
}
