import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../models/habit.dart';
import '../services/theme_service.dart';

class HabitCard extends StatelessWidget {
  final Habit habit;
  final VoidCallback onToggle;
  final VoidCallback onIncrement;

  const HabitCard({
    super.key,
    required this.habit,
    required this.onToggle,
    required this.onIncrement,
  });

  @override
  Widget build(BuildContext context) {
    final theme = ThemeService.instance.current;
    final catColor = theme.primary;
    final pct = habit.completionPercentage;
    final isDone = habit.done;

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        color: theme.cardBg,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isDone ? theme.primary.withOpacity(0.35) : theme.border.withOpacity(0.3),
          width: 1,
        ),
        boxShadow: [
          if (isDone)
            BoxShadow(
              color: theme.primary.withOpacity(0.08),
              blurRadius: 16,
              spreadRadius: 2,
            ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: onToggle,
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Top Row: Category + Title + Action buttons
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Category & Emoji
                          Row(
                            children: [
                              Text(habit.emoji, style: const TextStyle(fontSize: 13)),
                              const SizedBox(width: 6),
                              Text(
                                habit.category.toUpperCase(),
                                style: GoogleFonts.manrope(
                                  color: catColor,
                                  fontSize: 10,
                                  fontWeight: FontWeight.w900,
                                  letterSpacing: 1.5,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          // Title in Epilogue (exact Web hf match)
                          Text(
                            habit.name,
                            style: GoogleFonts.epilogue(
                              fontSize: 22,
                              fontWeight: FontWeight.w900,
                              color: isDone ? theme.text.withOpacity(0.4) : theme.text,
                              decoration: isDone ? TextDecoration.lineThrough : null,
                              letterSpacing: -0.5,
                            ),
                          ),
                          if (habit.goal.isNotEmpty) ...[
                            const SizedBox(height: 4),
                            Text(
                              habit.goal,
                              style: GoogleFonts.manrope(
                                color: theme.textSub,
                                fontSize: 12,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),

                    // Action buttons (14px rounded rectangles)
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (!isDone && habit.target > 1) ...[
                          Material(
                            color: theme.surfaceVariant,
                            borderRadius: BorderRadius.circular(14),
                            child: InkWell(
                              borderRadius: BorderRadius.circular(14),
                              onTap: onIncrement,
                              child: SizedBox(
                                width: 46,
                                height: 46,
                                child: Icon(Icons.add, color: theme.primary, size: 22),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                        ],
                        Material(
                          color: isDone ? theme.primary : theme.surfaceVariant,
                          borderRadius: BorderRadius.circular(14),
                          child: InkWell(
                            borderRadius: BorderRadius.circular(14),
                            onTap: onToggle,
                            child: SizedBox(
                              width: 46,
                              height: 46,
                              child: Icon(
                                isDone ? Icons.check : Icons.play_arrow,
                                color: isDone ? theme.primaryDark : theme.primary,
                                size: 22,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),

                const SizedBox(height: 16),

                // Progress text: 45/60 MIN or 1/1 REPS
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      '${habit.progress.toInt()}/${habit.target.toInt()} ${habit.unit.toUpperCase()}',
                      style: GoogleFonts.manrope(
                        fontSize: 10,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 1.0,
                        color: isDone ? theme.primary : theme.textSub,
                      ),
                    ),
                    Text(
                      '${(pct * 100).toInt()}%',
                      style: GoogleFonts.manrope(
                        fontSize: 11,
                        fontWeight: FontWeight.w900,
                        color: isDone ? theme.primary : theme.textSub,
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 8),

                // Sleek blade progress bar
                ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: pct,
                    minHeight: 6,
                    backgroundColor: theme.surfaceVariant,
                    valueColor: AlwaysStoppedAnimation<Color>(theme.primary),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
