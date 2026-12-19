import 'package:flutter/material.dart';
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
    final pct = habit.completionPercentage;
    final isDone = habit.done;
    final unitText = habit.unit.trim().isEmpty ? '' : ' ${habit.unit.trim()}';

    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.cardGap),
      child: Material(
        color: theme.surface,
        borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
        child: InkWell(
          borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
          onTap: onToggle,
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.cardPadding),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            habit.category,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.caption,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            habit.name,
                            style: theme.title.copyWith(
                              color: isDone
                                  ? theme.textSecondary
                                  : theme.text,
                              decoration: isDone
                                  ? TextDecoration.lineThrough
                                  : null,
                            ),
                          ),
                          if (habit.goal.isNotEmpty) ...[
                            const SizedBox(height: 4),
                            Text(
                              habit.goal,
                              style: theme.caption,
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (!isDone && habit.target > 1) ...[
                          Material(
                            color: theme.surfaceHigh,
                            borderRadius: BorderRadius.circular(12),
                            child: InkWell(
                              borderRadius: BorderRadius.circular(12),
                              onTap: onIncrement,
                              child: SizedBox(
                                width: 42,
                                height: 42,
                                child: Icon(
                                  Icons.add_outlined,
                                  color: theme.text,
                                  size: 20,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                        ],
                        Material(
                          color: isDone ? theme.accent : theme.surfaceHigh,
                          borderRadius: BorderRadius.circular(12),
                          child: InkWell(
                            borderRadius: BorderRadius.circular(12),
                            onTap: onToggle,
                            child: SizedBox(
                              width: 42,
                              height: 42,
                              child: AnimatedSwitcher(
                                duration: const Duration(milliseconds: 220),
                                transitionBuilder: (child, anim) =>
                                    ScaleTransition(scale: anim, child: child),
                                child: Icon(
                                  isDone
                                      ? Icons.check_rounded
                                      : Icons.play_arrow_outlined,
                                  key: ValueKey<bool>(isDone),
                                  color: isDone
                                      ? theme.onAccent
                                      : theme.textSecondary,
                                  size: 20,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Flexible(
                      child: Text(
                        '${habit.progress.toInt()}/${habit.target.toInt()}$unitText',
                        overflow: TextOverflow.ellipsis,
                        style: theme.caption.copyWith(
                          color: isDone ? theme.accent : theme.textSecondary,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      '${(pct * 100).toInt()}%',
                      style: theme.caption.copyWith(
                        color: isDone ? theme.accent : theme.textSecondary,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: TweenAnimationBuilder<double>(
                    tween: Tween<double>(begin: 0, end: pct),
                    duration: AppSpacing.animDuration,
                    curve: Curves.easeOutCubic,
                    builder: (context, value, _) {
                      return LinearProgressIndicator(
                        value: value,
                        minHeight: 6,
                        backgroundColor: theme.surfaceHigh,
                        valueColor: AlwaysStoppedAnimation<Color>(theme.accent),
                      );
                    },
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
