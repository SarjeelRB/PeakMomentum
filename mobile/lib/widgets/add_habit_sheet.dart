import 'package:flutter/material.dart';
import '../models/habit.dart';

class AddHabitSheet extends StatefulWidget {
  final Function(Habit) onHabitCreated;

  const AddHabitSheet({super.key, required this.onHabitCreated});

  @override
  State<AddHabitSheet> createState() => _AddHabitSheetState();
}

class _AddHabitSheetState extends State<AddHabitSheet> {
  final _nameController = TextEditingController();
  final _goalController = TextEditingController();

  String _selectedCategory = 'Productivity';
  String _selectedEmoji = '🔥';
  double _target = 1.0;

  final List<String> _categories = [
    'Productivity',
    'Wellness',
    'Mindset',
    'Fitness',
    'Mindfulness',
  ];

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
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please enter a habit name'),
          backgroundColor: Color(0xFFfc7d75),
        ),
      );
      return;
    }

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
      color: 'text-primary',
    );

    widget.onHabitCreated(newHabit);
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: Color(0xFF141414),
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      padding: EdgeInsets.only(
        top: 24,
        left: 24,
        right: 24,
        bottom: MediaQuery.of(context).viewInsets.bottom + 24,
      ),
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
                  color: Colors.white24,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),

            const Text(
              'NEW HABIT',
              style: TextStyle(
                color: Color(0xFFff906a),
                fontSize: 11,
                fontWeight: FontWeight.w900,
                letterSpacing: 2.0,
              ),
            ),
            const SizedBox(height: 4),
            const Text(
              'Design Your Habit',
              style: TextStyle(
                fontSize: 26,
                fontWeight: FontWeight.w900,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 20),

            // Emoji Selection
            const Text(
              'ICON',
              style: TextStyle(color: Colors.grey, fontSize: 10, fontWeight: FontWeight.bold, letterSpacing: 1.2),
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
                        color: isSelected ? const Color(0xFFff906a).withOpacity(0.2) : const Color(0xFF202020),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: isSelected ? const Color(0xFFff906a) : Colors.transparent,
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
            const Text(
              'NAME',
              style: TextStyle(color: Colors.grey, fontSize: 10, fontWeight: FontWeight.bold, letterSpacing: 1.2),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _nameController,
              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
              decoration: InputDecoration(
                hintText: 'e.g. Deep Work Session',
                hintStyle: const TextStyle(color: Colors.white30),
                filled: true,
                fillColor: const Color(0xFF202020),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide.none,
                ),
                contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              ),
            ),

            const SizedBox(height: 18),

            // Goal Field
            const Text(
              'GOAL / TARGET DESCRIPTION',
              style: TextStyle(color: Colors.grey, fontSize: 10, fontWeight: FontWeight.bold, letterSpacing: 1.2),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _goalController,
              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
              decoration: InputDecoration(
                hintText: 'e.g. 60 mins / 5 km / 20 pages',
                hintStyle: const TextStyle(color: Colors.white30),
                filled: true,
                fillColor: const Color(0xFF202020),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide.none,
                ),
                contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              ),
            ),

            const SizedBox(height: 18),

            // Category Chips
            const Text(
              'CATEGORY',
              style: TextStyle(color: Colors.grey, fontSize: 10, fontWeight: FontWeight.bold, letterSpacing: 1.2),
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
                  selectedColor: const Color(0xFFff906a),
                  backgroundColor: const Color(0xFF202020),
                  labelStyle: TextStyle(
                    color: isSelected ? const Color(0xFF591700) : Colors.white,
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

            // Target Step selector
            const Text(
              'CHECKPOINTS / REPS',
              style: TextStyle(color: Colors.grey, fontSize: 10, fontWeight: FontWeight.bold, letterSpacing: 1.2),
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
                    selectedColor: const Color(0xFFff906a),
                    backgroundColor: const Color(0xFF202020),
                    labelStyle: TextStyle(
                      color: isSelected ? const Color(0xFF591700) : Colors.white,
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
                  backgroundColor: const Color(0xFFff906a),
                  foregroundColor: const Color(0xFF591700),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  elevation: 0,
                ),
                onPressed: _submit,
                child: const Text(
                  'CREATE HABIT',
                  style: TextStyle(fontWeight: FontWeight.w900, letterSpacing: 1.5, fontSize: 14),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
