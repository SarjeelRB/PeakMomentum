import 'package:flutter/material.dart';
import '../models/habit.dart';
import '../services/habit_detector.dart';
import '../services/theme_service.dart';

class HabitCard extends StatelessWidget {
  final Habit habit;
  final VoidCallback onToggle;
  final VoidCallback onIncrement;
  final VoidCallback? onDelete;

  const HabitCard({
    super.key,
    required this.habit,
    required this.onToggle,
    required this.onIncrement,
    this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final theme = ThemeService.instance.current;
    final isDone = habit.done;
    final rawUnit = habit.unit.trim().isEmpty ? 'STEP' : habit.unit.trim();
    final isStep = rawUnit.toUpperCase() == 'STEP';
    final canIncrement = !isDone &&
        (isStep
            ? habit.target > 1
            : habit.target > HabitDetector.stepForUnit(rawUnit));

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
                        if (canIncrement) ...[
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
                HabitBottomProgress(
                  habit: habit,
                  onDelete: onDelete,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class HabitBottomProgress extends StatelessWidget {
  final Habit habit;
  final VoidCallback? onDelete;
  final bool showDeleteIcon;

  const HabitBottomProgress({
    super.key,
    required this.habit,
    this.onDelete,
    this.showDeleteIcon = true,
  });

  @override
  Widget build(BuildContext context) {
    final theme = ThemeService.instance.current;
    final pct = habit.completionPercentage;
    final isDone = habit.done;
    final rawUnit = habit.unit.trim().isEmpty ? 'STEP' : habit.unit.trim().toUpperCase();
    final isStep = rawUnit == 'STEP';
    final int circleCount =
        (isStep && habit.target <= 5) ? habit.target.round().clamp(1, 5) : 5;
    final unitSuffix = isStep ? '' : ' $rawUnit';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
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
        const SizedBox(height: 10),
        Row(
          children: [
            Row(
              mainAxisSize: MainAxisSize.min,
              children: List.generate(circleCount, (i) {
                final bool filled = isDone ||
                    (isStep && habit.target <= 5
                        ? i < habit.progress.floor()
                        : pct >= ((i + 1) / circleCount) - 1e-6);
                return Padding(
                  padding: EdgeInsets.only(right: i < circleCount - 1 ? 5 : 0),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 220),
                    curve: Curves.easeOut,
                    width: 24,
                    height: 24,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: filled ? theme.accent : theme.surfaceVariant,
                    ),
                    alignment: Alignment.center,
                    child: filled
                        ? Icon(
                            Icons.check_rounded,
                            size: 14,
                            color: theme.onAccent,
                          )
                        : null,
                  ),
                );
              }),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: isDone
                  ? Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.check_circle_rounded,
                          size: 15,
                          color: theme.accent,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          'DONE',
                          style: theme.caption.copyWith(
                            color: theme.accent,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.6,
                          ),
                        ),
                      ],
                    )
                  : Text(
                      '${HabitDetector.formatNumber(habit.progress)}/${HabitDetector.formatNumber(habit.target)}$unitSuffix',
                      textAlign: TextAlign.center,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.caption.copyWith(
                        color: theme.textSecondary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
            ),
            if (showDeleteIcon) ...[
              const SizedBox(width: 6),
              InkWell(
                onTap: onDelete,
                borderRadius: BorderRadius.circular(8),
                child: Padding(
                  padding: const EdgeInsets.all(4),
                  child: Icon(
                    Icons.delete_outline_rounded,
                    size: 20,
                    color: theme.danger.withOpacity(0.72),
                  ),
                ),
              ),
            ],
          ],
        ),
      ],
    );
  }
}
