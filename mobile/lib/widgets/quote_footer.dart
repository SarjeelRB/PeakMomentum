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
    'Small steps daily.',
    'Less noise, more action.',
    'Start before you feel ready.',
    'Win the morning, win the day.',
    'Quiet progress is still progress.',
    'Never miss twice.',
    'Stay patient. Stay relentless.',
    'Protect your attention.',
    'One focused hour beats five.',
    'Finish what you started.',
    'Action cures doubt.',
    'Keep the streak alive.',
    'Consistency builds momentum.',
    'Focus is your superpower.',
    'Show up every single day.',
    'Clarity comes from doing.',
    'Be stronger than your excuse.',
    'Energy flows to focus.',
    'Make today count.',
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
      padding: EdgeInsets.fromLTRB(8, 16, 8, widget.bottomPadding),
      child: Column(
        children: [
          Text(
            widget.dataLine,
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.caption.copyWith(
              color: theme.textSecondary,
              fontWeight: FontWeight.w600,
              fontSize: 11.5,
            ),
          ),
          const SizedBox(height: 4),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Flexible(
                child: Text(
                  '"${_quotes[_quoteIndex]}"',
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: theme.body.copyWith(
                    color: theme.accent,
                    fontStyle: FontStyle.italic,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    height: 1.25,
                  ),
                ),
              ),
              const SizedBox(width: 4),
              IconButton(
                onPressed: _nextQuote,
                tooltip: 'Another quote',
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(minWidth: 26, minHeight: 26),
                icon: Icon(
                  Icons.refresh_rounded,
                  size: 15,
                  color: theme.textSecondary,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
