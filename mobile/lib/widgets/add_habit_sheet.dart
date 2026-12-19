import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../models/habit.dart';
import '../services/theme_service.dart';

class AddHabitSheet extends StatefulWidget {
  final Function(Habit) onHabitCreated;

  const AddHabitSheet({super.key, required this.onHabitCreated});

  @override
  State<AddHabitSheet> createState() => _AddHabitSheetState();
}

class _AddHabitSheetState extends State<AddHabitSheet> {
  final _nameController = TextEditingController();
  final _goalController = TextEditingController();
  String? _nameError;

  String _selectedCategory = 'Productivity';
  String _selectedEmoji = '🔥';
  double _target = 1.0;
  String _frequency = 'Everyday';
  List<int> _customDays = [0, 1, 2, 3, 4, 5, 6];
  TimeOfDay _reminderTime = const TimeOfDay(hour: 7, minute: 0);
  String _selectedColor = 'text-primary';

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
    '🔥', '⚡', '🏃', '🏋️', '🚴', '🧘', '💧', '📖', '💻', '🎯', '🥗', '🧠'
  ];

  @override
  void dispose() {
    _nameController.dispose();
    _goalController.dispose();
    super.dispose();
  }

  void _submit() {
    final name = _nameController.text.trim();
    if (name.isEmpty) {
      setState(() => _nameError = 'Please enter a habit name');
      return;
    }

    final formattedTime = _reminderTime.format(context);
    final newHabit = Habit(
      id: DateTime.now().millisecondsSinceEpoch,
      name: name,
      category: _selectedCategory,
      emoji: _selectedEmoji,
      goal: _goalController.text.trim().isEmpty ? '1 session' : _goalController.text.trim(),
      unit: 'STEP',
      target: _target,
      progress: 0.0,
      done: false,
      color: _selectedColor,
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
    final colorChoices = [
      {'key': 'text-primary', 'label': 'Solar', 'color': theme.primary},
      {'key': 'text-secondary', 'label': 'Coral', 'color': theme.secondary},
      {'key': 'text-tertiary', 'label': 'Violet', 'color': theme.tertiary},
      {'key': 'text-emerald', 'label': 'Emerald', 'color': const Color(0xFF34D399)},
    ];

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
              style: GoogleFonts.manrope(color: theme.textSub, fontSize: 10, fontWeight: FontWeight.bold, letterSpacing: 1.2),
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
                    onTap: () => setState(() => _selectedEmoji = emoji),
                    child: Container(
                      width: 44,
                      decoration: BoxDecoration(
                        color: isSelected ? theme.primary.withOpacity(0.2) : theme.surfaceVariant,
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
              style: GoogleFonts.manrope(color: theme.textSub, fontSize: 10, fontWeight: FontWeight.bold, letterSpacing: 1.2),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _nameController,
              onChanged: (_) {
                if (_nameError != null) setState(() => _nameError = null);
              },
              style: GoogleFonts.manrope(color: theme.text, fontWeight: FontWeight.bold),
              decoration: InputDecoration(
                hintText: 'e.g. Deep Work Session',
                hintStyle: TextStyle(color: theme.textSub.withOpacity(0.5)),
                errorText: _nameError,
                filled: true,
                fillColor: theme.surfaceVariant,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide.none,
                ),
                contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              ),
            ),

            const SizedBox(height: 18),

            // Goal Field
            Text(
              'GOAL / TARGET DESCRIPTION',
              style: GoogleFonts.manrope(color: theme.textSub, fontSize: 10, fontWeight: FontWeight.bold, letterSpacing: 1.2),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _goalController,
              style: GoogleFonts.manrope(color: theme.text, fontWeight: FontWeight.bold),
              decoration: InputDecoration(
                hintText: 'e.g. 60 mins / 5 km / 20 pages',
                hintStyle: TextStyle(color: theme.textSub.withOpacity(0.5)),
                filled: true,
                fillColor: theme.surfaceVariant,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide.none,
                ),
                contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              ),
            ),

            const SizedBox(height: 18),

            // Category Chips
            Text(
              'CATEGORY',
              style: GoogleFonts.manrope(color: theme.textSub, fontSize: 10, fontWeight: FontWeight.bold, letterSpacing: 1.2),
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
                    if (selected) setState(() => _selectedCategory = cat);
                  },
                );
              }).toList(),
            ),

            const SizedBox(height: 18),

            // Frequency Presets + Custom Day Chips (from Stitch add_new_habit_obsidian_1)
            Text(
              'FREQUENCY',
              style: GoogleFonts.manrope(color: theme.textSub, fontSize: 10, fontWeight: FontWeight.bold, letterSpacing: 1.2),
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
                      margin: EdgeInsets.only(right: freq != _frequencies.last ? 8 : 0),
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      decoration: BoxDecoration(
                        color: isSelected ? theme.primary : theme.surfaceVariant,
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
                            color: isSelected ? theme.primaryDark : theme.text,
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
                        color: isSelected ? theme.primary.withOpacity(0.2) : theme.surfaceVariant,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: isSelected ? theme.primary : Colors.transparent,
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

            // Reminder Time + Color Label
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'REMINDER TIME',
                        style: GoogleFonts.manrope(color: theme.textSub, fontSize: 10, fontWeight: FontWeight.bold, letterSpacing: 1.2),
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
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                          decoration: BoxDecoration(
                            color: theme.surfaceVariant,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Flexible(
                                child: Text(
                                  _reminderTime.format(context),
                                  overflow: TextOverflow.ellipsis,
                                  style: GoogleFonts.manrope(color: theme.text, fontWeight: FontWeight.w800, fontSize: 13),
                                ),
                              ),
                              const SizedBox(width: 4),
                              Icon(Icons.schedule, size: 18, color: theme.primary),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'COLOR LABEL',
                        style: GoogleFonts.manrope(color: theme.textSub, fontSize: 10, fontWeight: FontWeight.bold, letterSpacing: 1.2),
                      ),
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
                        decoration: BoxDecoration(
                          color: theme.surfaceVariant,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: colorChoices.map((item) {
                            final key = item['key'] as String;
                            final color = item['color'] as Color;
                            final isSelected = _selectedColor == key;
                            return GestureDetector(
                              onTap: () => setState(() => _selectedColor = key),
                              child: Container(
                                width: 24,
                                height: 24,
                                decoration: BoxDecoration(
                                  color: color,
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: isSelected ? theme.text : Colors.transparent,
                                    width: 2.5,
                                  ),
                                ),
                              ),
                            );
                          }).toList(),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),

            const SizedBox(height: 18),

            // Target Step selector
            Text(
              'CHECKPOINTS / REPS',
              style: GoogleFonts.manrope(color: theme.textSub, fontSize: 10, fontWeight: FontWeight.bold, letterSpacing: 1.2),
            ),
            const SizedBox(height: 8),
            Row(
              children: [1.0, 3.0, 5.0, 10.0].map((t) {
                final isSelected = _target == t;
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: FilterChip(
                    label: Text('${t.toInt()}'),
                    selected: isSelected,
                    selectedColor: theme.primary,
                    backgroundColor: theme.surfaceVariant,
                    labelStyle: GoogleFonts.manrope(
                      color: isSelected ? theme.primaryDark : theme.text,
                      fontWeight: FontWeight.bold,
                      fontSize: 13,
                    ),
                    onSelected: (selected) {
                      if (selected) setState(() => _target = t);
                    },
                  ),
                );
              }).toList(),
            ),

            const SizedBox(height: 28),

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
                  style: GoogleFonts.manrope(fontWeight: FontWeight.w900, letterSpacing: 1.5, fontSize: 14),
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
