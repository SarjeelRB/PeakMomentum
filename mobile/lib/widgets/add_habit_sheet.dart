import 'dart:async';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../models/habit.dart';
import '../services/habit_detector.dart';
import '../services/theme_service.dart';
import 'habit_card.dart';

class AddHabitSheet extends StatefulWidget {
  final Function(Habit) onHabitCreated;
  final String? initialName;
  final String? initialEmoji;
  final String? initialCategory;
  final String? initialGoal;

  const AddHabitSheet({
    super.key,
    required this.onHabitCreated,
    this.initialName,
    this.initialEmoji,
    this.initialCategory,
    this.initialGoal,
  });

  @override
  State<AddHabitSheet> createState() => _AddHabitSheetState();
}

class _AddHabitSheetState extends State<AddHabitSheet> {
  final _nameController = TextEditingController();
  final _goalController = TextEditingController();
  String? _nameError;
  Timer? _debounce;

  String _selectedCategory = 'Productivity';
  String _selectedEmoji = '🔥';
  String _selectedUnit = 'STEP';
  double _target = 1.0;
  final List<int> _stepChips = [1, 2, 3, 4];

  String _frequency = 'Everyday';
  List<int> _customDays = [0, 1, 2, 3, 4, 5, 6];
  TimeOfDay _reminderTime = const TimeOfDay(hour: 7, minute: 0);

  // Track manual overrides so auto-detect never overwrites user choices.
  bool _emojiEdited = false;
  bool _categoryEdited = false;
  bool _unitEdited = false;
  bool _targetEdited = false;
  bool _goalEdited = false;
  bool _suppressGoalListener = false;

  HabitDetectionResult _detection = const HabitDetectionResult();

  final List<String> _categories = [
    'Productivity',
    'Wellness',
    'Mindset',
    'Fitness',
    'Mindfulness',
  ];

  final List<String> _frequencies = ['Everyday', 'Weekdays', 'Custom'];
  final List<String> _dayLabels = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];

  final List<String> _emojis = [
    '🔥', '⚡', '🏃', '🏋️', '🚴', '🧘', '💧', '📖', '💻', '📝', '😴', '🎯', '🥗', '🧠'
  ];

  @override
  void initState() {
    super.initState();
    if (widget.initialName != null) {
      _nameController.text = widget.initialName!;
    }
    if (widget.initialGoal != null) {
      _goalController.text = widget.initialGoal!;
      _goalEdited = true;
    }
    if (widget.initialEmoji != null) {
      if (!_emojis.contains(widget.initialEmoji)) {
        _emojis.insert(0, widget.initialEmoji!);
      }
      _selectedEmoji = widget.initialEmoji!;
      _emojiEdited = true;
    }
    if (widget.initialCategory != null &&
        _categories.contains(widget.initialCategory)) {
      _selectedCategory = widget.initialCategory!;
      _categoryEdited = true;
    }
    if (_nameController.text.trim().length >= 3) {
      _runDetection();
    }
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _nameController.dispose();
    _goalController.dispose();
    super.dispose();
  }

  void _scheduleDetection() {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 400), () {
      if (!mounted) return;
      _runDetection();
    });
  }

  void _runDetection() {
    final name = _nameController.text.trim();
    final goal = _goalEdited ? _goalController.text.trim() : '';
    if (name.length < 3 && goal.length < 3) {
      if (_detection.detected) {
        setState(() => _detection = const HabitDetectionResult());
      }
      return;
    }

    final res = HabitDetector.detect(name, goal);
    setState(() {
      _detection = res;
      if (!res.detected) return;

      if (!_emojiEdited && res.emoji != null) {
        if (!_emojis.contains(res.emoji!)) {
          _emojis.insert(0, res.emoji!);
        }
        _selectedEmoji = res.emoji!;
      }
      if (!_categoryEdited && res.category != null) {
        if (_categories.contains(res.category!)) {
          _selectedCategory = res.category!;
        }
      }
      if (!_unitEdited && res.unit != null) {
        _selectedUnit = res.unit!;
      }
      if (!_targetEdited && res.target != null && res.target! > 0) {
        _target = res.target!;
        if (_selectedUnit == 'STEP') {
          final intVal = _target.round().clamp(1, 1000000);
          _target = intVal.toDouble();
          if (!_stepChips.contains(intVal)) {
            _stepChips.add(intVal);
            _stepChips.sort();
          }
        }
      }
      _syncAutoGoal();
    });
  }

  void _syncAutoGoal() {
    if (_goalEdited) return;
    final text = HabitDetector.formatGoal(_target, _selectedUnit);
    _suppressGoalListener = true;
    _goalController.text = text;
    _suppressGoalListener = false;
  }

  Future<void> _promptCustomTarget({required bool isStep}) async {
    final raw = await showDialog<String>(
      context: context,
      builder: (_) => _CustomTargetDialog(
        title: isStep ? 'Custom Checkpoints (1–100)' : 'Custom Target ($_selectedUnit)',
        initialText: HabitDetector.formatNumber(_target),
        isStep: isStep,
      ),
    );

    if (raw == null || raw.isEmpty || !mounted) return;
    final parsed = double.tryParse(raw);
    if (parsed == null || parsed <= 0) return;

    setState(() {
      _targetEdited = true;
      if (isStep) {
        final v = parsed.round().clamp(1, 100);
        _target = v.toDouble();
        if (!_stepChips.contains(v)) {
          _stepChips.add(v);
          _stepChips.sort();
        }
      } else {
        _target = (parsed * 100).round() / 100.0;
      }
      _syncAutoGoal();
    });
  }

  void _submit() {
    final name = _nameController.text.trim();
    if (name.isEmpty) {
      setState(() => _nameError = 'Please enter a habit name');
      return;
    }

    final formattedTime = _reminderTime.format(context);
    final goalText = _goalController.text.trim().isEmpty
        ? HabitDetector.formatGoal(_target, _selectedUnit)
        : _goalController.text.trim();

    final newHabit = Habit(
      id: DateTime.now().millisecondsSinceEpoch,
      name: name,
      category: _selectedCategory,
      emoji: _selectedEmoji,
      goal: goalText,
      unit: _selectedUnit,
      target: _target,
      progress: 0.0,
      done: false,
      frequency: _frequency,
      customDays: List<int>.from(_customDays),
      reminderTime: formattedTime,
    );

    widget.onHabitCreated(newHabit);
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final theme = ThemeService.instance.current;
    final detectedParts = <String>[];
    if (_detection.emoji != null) detectedParts.add(_detection.emoji!);
    if (_detection.category != null) detectedParts.add(_detection.category!);
    if (_detection.target != null && _detection.unit != null) {
      detectedParts.add(
        '${HabitDetector.formatNumber(_detection.target!)} ${_detection.unit!}',
      );
    } else if (_detection.unit != null) {
      detectedParts.add(_detection.unit!);
    }

    return ConstrainedBox(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.9,
      ),
      child: Container(
        decoration: BoxDecoration(
          color: theme.cardBg,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
          border: Border(top: BorderSide(color: theme.border.withOpacity(0.4))),
        ),
        padding: EdgeInsets.only(
          top: 24,
          left: 24,
          right: 24,
          bottom: MediaQuery.of(context).viewInsets.bottom + 24,
        ),
        child: SafeArea(
          top: false,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Handle bar
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    margin: const EdgeInsets.only(bottom: 20),
                    decoration: BoxDecoration(
                      color: theme.textSub.withOpacity(0.3),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),

                Text(
                  'NEW HABIT',
                  style: GoogleFonts.manrope(
                    color: theme.primary,
                    fontSize: 11,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 2.0,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Design Your Habit',
                  style: GoogleFonts.epilogue(
                    fontSize: 26,
                    fontWeight: FontWeight.w900,
                    color: theme.text,
                  ),
                ),
                const SizedBox(height: 20),

                // Emoji Selection
                Text(
                  'ICON',
                  style: GoogleFonts.manrope(
                    color: theme.textSub,
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 1.2,
                  ),
                ),
                const SizedBox(height: 8),
                SizedBox(
                  height: 48,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: _emojis.length,
                    separatorBuilder: (_, __) => const SizedBox(width: 8),
                    itemBuilder: (context, idx) {
                      final emoji = _emojis[idx];
                      final isSelected = emoji == _selectedEmoji;
                      return GestureDetector(
                        onTap: () => setState(() {
                          _selectedEmoji = emoji;
                          _emojiEdited = true;
                        }),
                        child: Container(
                          width: 44,
                          decoration: BoxDecoration(
                            color: isSelected
                                ? theme.primary.withOpacity(0.2)
                                : theme.surfaceVariant,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: isSelected ? theme.primary : Colors.transparent,
                              width: 1.5,
                            ),
                          ),
                          alignment: Alignment.center,
                          child: Text(emoji, style: const TextStyle(fontSize: 20)),
                        ),
                      );
                    },
                  ),
                ),

                const SizedBox(height: 18),

                // Name Field
                Text(
                  'HABIT NAME',
                  style: GoogleFonts.manrope(
                    color: theme.textSub,
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 1.2,
                  ),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: _nameController,
                  onChanged: (_) {
                    if (_nameError != null) setState(() => _nameError = null);
                    _scheduleDetection();
                  },
                  style: GoogleFonts.manrope(
                    color: theme.text,
                    fontWeight: FontWeight.bold,
                  ),
                  decoration: InputDecoration(
                    hintText: 'e.g. Run 5 km or Read 20 pages',
                    hintStyle: TextStyle(color: theme.textSub.withOpacity(0.5)),
                    errorText: _nameError,
                    filled: true,
                    fillColor: theme.surfaceVariant,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide.none,
                    ),
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 14,
                    ),
                  ),
                ),

                if (_detection.detected && detectedParts.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Icon(Icons.auto_awesome_rounded,
                          size: 14, color: theme.primary),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          'Detected: ${detectedParts.join(' · ')}',
                          style: GoogleFonts.manrope(
                            color: theme.primary,
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                  if (_detection.altEmojis.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 6,
                      children: _detection.altEmojis.take(5).map((e) {
                        final selected = e == _selectedEmoji;
                        return GestureDetector(
                          onTap: () => setState(() {
                            if (!_emojis.contains(e)) _emojis.insert(0, e);
                            _selectedEmoji = e;
                            _emojiEdited = true;
                          }),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 10, vertical: 5),
                            decoration: BoxDecoration(
                              color: selected
                                  ? theme.primary.withOpacity(0.2)
                                  : theme.surfaceVariant,
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                color: selected
                                    ? theme.primary
                                    : Colors.transparent,
                              ),
                            ),
                            child: Text(e, style: const TextStyle(fontSize: 15)),
                          ),
                        );
                      }).toList(),
                    ),
                  ],
                ],

                const SizedBox(height: 18),

                // Goal Field
                Text(
                  'GOAL / TARGET DESCRIPTION',
                  style: GoogleFonts.manrope(
                    color: theme.textSub,
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 1.2,
                  ),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: _goalController,
                  onChanged: (_) {
                    if (_suppressGoalListener) return;
                    _goalEdited = true;
                    _scheduleDetection();
                  },
                  style: GoogleFonts.manrope(
                    color: theme.text,
                    fontWeight: FontWeight.bold,
                  ),
                  decoration: InputDecoration(
                    hintText: 'e.g. 60 mins / 5 km / 20 pages',
                    hintStyle: TextStyle(color: theme.textSub.withOpacity(0.5)),
                    filled: true,
                    fillColor: theme.surfaceVariant,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide.none,
                    ),
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 14,
                    ),
                  ),
                ),

                const SizedBox(height: 18),

                // Category Chips
                Text(
                  'CATEGORY',
                  style: GoogleFonts.manrope(
                    color: theme.textSub,
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 1.2,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: _categories.map((cat) {
                    final isSelected = cat == _selectedCategory;
                    return ChoiceChip(
                      label: Text(cat),
                      selected: isSelected,
                      selectedColor: theme.primary,
                      backgroundColor: theme.surfaceVariant,
                      labelStyle: GoogleFonts.manrope(
                        color: isSelected ? theme.primaryDark : theme.text,
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                      ),
                      onSelected: (selected) {
                        if (selected) {
                          setState(() {
                            _selectedCategory = cat;
                            _categoryEdited = true;
                          });
                        }
                      },
                    );
                  }).toList(),
                ),

                const SizedBox(height: 18),

                // Unit Chip Row
                Text(
                  'UNIT',
                  style: GoogleFonts.manrope(
                    color: theme.textSub,
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 1.2,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: HabitDetector.supportedUnits.map((unit) {
                    final isSelected = unit == _selectedUnit;
                    return ChoiceChip(
                      label: Text(unit),
                      selected: isSelected,
                      selectedColor: theme.primary,
                      backgroundColor: theme.surfaceVariant,
                      labelStyle: GoogleFonts.manrope(
                        color: isSelected ? theme.primaryDark : theme.text,
                        fontWeight: FontWeight.w800,
                        fontSize: 12,
                      ),
                      onSelected: (selected) {
                        if (!selected) return;
                        setState(() {
                          _selectedUnit = unit;
                          _unitEdited = true;
                          if (unit == 'STEP') {
                            _target = _target.round().clamp(1, 100).toDouble();
                          } else if (_target <= 0) {
                            _target = HabitDetector.stepForUnit(unit);
                          }
                          _syncAutoGoal();
                        });
                      },
                    );
                  }).toList(),
                ),

                const SizedBox(height: 18),

                // Target / Checkpoints UI
                Text(
                  _selectedUnit == 'STEP' ? 'CHECKPOINTS' : 'TARGET',
                  style: GoogleFonts.manrope(
                    color: theme.textSub,
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 1.2,
                  ),
                ),
                const SizedBox(height: 8),
                if (_selectedUnit == 'STEP')
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      ..._stepChips.map((n) {
                        final isSelected = _target.round() == n;
                        return GestureDetector(
                          onTap: () {
                            if (isSelected) {
                              _promptCustomTarget(isStep: true);
                            } else {
                              setState(() {
                                _target = n.toDouble();
                                _targetEdited = true;
                                _syncAutoGoal();
                              });
                            }
                          },
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 16, vertical: 10),
                            decoration: BoxDecoration(
                              color: isSelected
                                  ? theme.primary
                                  : theme.surfaceVariant,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              '$n',
                              style: GoogleFonts.manrope(
                                color: isSelected
                                    ? theme.primaryDark
                                    : theme.text,
                                fontWeight: FontWeight.w800,
                                fontSize: 13,
                              ),
                            ),
                          ),
                        );
                      }),
                      GestureDetector(
                        onTap: () {
                          final next = (_stepChips.isEmpty ? 4 : _stepChips.last) + 1;
                          if (next <= 100) {
                            setState(() {
                              _stepChips.add(next);
                              _target = next.toDouble();
                              _targetEdited = true;
                              _syncAutoGoal();
                            });
                          }
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 14, vertical: 10),
                          decoration: BoxDecoration(
                            color: theme.surfaceVariant,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Icon(Icons.add_rounded,
                              size: 18, color: theme.primary),
                        ),
                      ),
                    ],
                  )
                else
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    decoration: BoxDecoration(
                      color: theme.surfaceVariant,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        IconButton(
                          onPressed: () {
                            final step =
                                HabitDetector.stepForUnit(_selectedUnit);
                            final next = (_target - step).clamp(step, 10000.0);
                            setState(() {
                              _target = (next * 100).round() / 100.0;
                              _targetEdited = true;
                              _syncAutoGoal();
                            });
                          },
                          icon: Icon(Icons.remove_rounded, color: theme.text),
                        ),
                        InkWell(
                          onTap: () => _promptCustomTarget(isStep: false),
                          borderRadius: BorderRadius.circular(8),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 12, vertical: 6),
                            child: Text(
                              '${HabitDetector.formatNumber(_target)} $_selectedUnit',
                              style: GoogleFonts.epilogue(
                                color: theme.text,
                                fontSize: 18,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ),
                        IconButton(
                          onPressed: () {
                            final step =
                                HabitDetector.stepForUnit(_selectedUnit);
                            final next = _target + step;
                            setState(() {
                              _target = (next * 100).round() / 100.0;
                              _targetEdited = true;
                              _syncAutoGoal();
                            });
                          },
                          icon: Icon(Icons.add_rounded, color: theme.primary),
                        ),
                      ],
                    ),
                  ),

                const SizedBox(height: 14),

                // Live Preview of Progress Style
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: theme.surfaceVariant.withOpacity(0.6),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: theme.border.withOpacity(0.35)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'PROGRESS PREVIEW',
                        style: GoogleFonts.manrope(
                          color: theme.textSub,
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1.1,
                        ),
                      ),
                      const SizedBox(height: 10),
                      IgnorePointer(
                        child: HabitBottomProgress(
                          habit: Habit(
                            id: 0,
                            name: 'Preview',
                            unit: _selectedUnit,
                            target: _target,
                            progress: _selectedUnit == 'STEP' && _target <= 5
                                ? 1.0
                                : (_target * 0.4 * 100).round() / 100.0,
                            done: false,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 18),

                // Frequency Presets + Custom Day Chips
                Text(
                  'FREQUENCY',
                  style: GoogleFonts.manrope(
                    color: theme.textSub,
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 1.2,
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: _frequencies.map((freq) {
                    final isSelected = _frequency == freq;
                    return Expanded(
                      child: GestureDetector(
                        onTap: () {
                          setState(() {
                            _frequency = freq;
                            if (freq == 'Everyday') {
                              _customDays = [0, 1, 2, 3, 4, 5, 6];
                            } else if (freq == 'Weekdays') {
                              _customDays = [0, 1, 2, 3, 4];
                            }
                          });
                        },
                        child: Container(
                          margin: EdgeInsets.only(
                              right: freq != _frequencies.last ? 8 : 0),
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          decoration: BoxDecoration(
                            color: isSelected
                                ? theme.primary
                                : theme.surfaceVariant,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          alignment: Alignment.center,
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              freq.toUpperCase(),
                              style: GoogleFonts.manrope(
                                fontSize: 11,
                                fontWeight: FontWeight.w900,
                                color: isSelected
                                    ? theme.primaryDark
                                    : theme.text,
                              ),
                            ),
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 10),
                Row(
                  children: List.generate(7, (idx) {
                    final isSelected = _customDays.contains(idx);
                    return Expanded(
                      child: GestureDetector(
                        onTap: () {
                          setState(() {
                            _frequency = 'Custom';
                            if (isSelected && _customDays.length > 1) {
                              _customDays.remove(idx);
                            } else if (!isSelected) {
                              _customDays.add(idx);
                            }
                          });
                        },
                        child: Container(
                          height: 38,
                          margin: EdgeInsets.only(right: idx < 6 ? 6 : 0),
                          decoration: BoxDecoration(
                            color: isSelected
                                ? theme.primary.withOpacity(0.2)
                                : theme.surfaceVariant,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: isSelected
                                  ? theme.primary
                                  : Colors.transparent,
                              width: 1.5,
                            ),
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            _dayLabels[idx],
                            style: GoogleFonts.manrope(
                              fontSize: 12,
                              fontWeight: FontWeight.w900,
                              color: isSelected ? theme.primary : theme.textSub,
                            ),
                          ),
                        ),
                      ),
                    );
                  }),
                ),

                const SizedBox(height: 18),

                // Reminder Time (Full Width)
                Text(
                  'REMINDER TIME',
                  style: GoogleFonts.manrope(
                    color: theme.textSub,
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 1.2,
                  ),
                ),
                const SizedBox(height: 8),
                InkWell(
                  onTap: () async {
                    final picked = await showTimePicker(
                      context: context,
                      initialTime: _reminderTime,
                    );
                    if (picked != null) {
                      setState(() => _reminderTime = picked);
                    }
                  },
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 14),
                    decoration: BoxDecoration(
                      color: theme.surfaceVariant,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          _reminderTime.format(context),
                          style: GoogleFonts.manrope(
                            color: theme.text,
                            fontWeight: FontWeight.w800,
                            fontSize: 14,
                          ),
                        ),
                        Icon(Icons.schedule, size: 18, color: theme.primary),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 24),

                // Save Button
                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: theme.primary,
                      foregroundColor: theme.primaryDark,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                      elevation: 0,
                    ),
                    onPressed: _submit,
                    child: Text(
                      'CREATE HABIT',
                      style: GoogleFonts.manrope(
                        fontWeight: FontWeight.w900,
                        letterSpacing: 1.5,
                        fontSize: 14,
                      ),
                    ),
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

class _CustomTargetDialog extends StatefulWidget {
  final String title;
  final String initialText;
  final bool isStep;

  const _CustomTargetDialog({
    required this.title,
    required this.initialText,
    required this.isStep,
  });

  @override
  State<_CustomTargetDialog> createState() => _CustomTargetDialogState();
}

class _CustomTargetDialogState extends State<_CustomTargetDialog> {
  late final TextEditingController _ctrl =
      TextEditingController(text: widget.initialText);

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = ThemeService.instance.current;
    return AlertDialog(
      backgroundColor: theme.cardBg,
      title: Text(
        widget.title,
        style: GoogleFonts.epilogue(
          color: theme.text,
          fontWeight: FontWeight.w800,
          fontSize: 18,
        ),
      ),
      content: TextField(
        controller: _ctrl,
        autofocus: true,
        keyboardType: TextInputType.numberWithOptions(decimal: !widget.isStep),
        style: GoogleFonts.manrope(color: theme.text, fontWeight: FontWeight.w700),
        decoration: InputDecoration(
          filled: true,
          fillColor: theme.surfaceVariant,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide.none,
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text('Cancel', style: GoogleFonts.manrope(color: theme.textSub)),
        ),
        ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: theme.primary,
            foregroundColor: theme.primaryDark,
          ),
          onPressed: () => Navigator.of(context).pop(_ctrl.text.trim()),
          child: Text('Set', style: GoogleFonts.manrope(fontWeight: FontWeight.w800)),
        ),
      ],
    );
  }
}
