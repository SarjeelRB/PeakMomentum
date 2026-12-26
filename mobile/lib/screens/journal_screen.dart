import 'package:flutter/material.dart';
import '../services/theme_service.dart';

class JournalEntry {
  final String id;
  final String habitName;
  final String text;
  final String mood;
  final DateTime date;

  JournalEntry({
    required this.id,
    required this.habitName,
    required this.text,
    required this.mood,
    required this.date,
  });
}

class JournalScreen extends StatefulWidget {
  const JournalScreen({super.key});

  @override
  State<JournalScreen> createState() => _JournalScreenState();
}

class _JournalScreenState extends State<JournalScreen> {
  final List<JournalEntry> _entries = [
    JournalEntry(
      id: '1',
      habitName: 'Deep Work Session',
      text: 'Completed 60 minutes uninterrupted. Turned off all Slack notifications. Huge breakthrough on project architecture!',
      mood: '🔥',
      date: DateTime.now().subtract(const Duration(hours: 3)),
    ),
    JournalEntry(
      id: '2',
      habitName: 'Morning Run',
      text: 'Felt tough getting out of bed, but the crisp morning air energized the rest of my day. 5km in 26 mins.',
      mood: '⚡',
      date: DateTime.now().subtract(const Duration(days: 1)),
    ),
    JournalEntry(
      id: '3',
      habitName: 'Meditation',
      text: 'Practiced 4-4-4 box breathing. Lowered resting heart rate and stopped mental chatter before bed.',
      mood: '🧘',
      date: DateTime.now().subtract(const Duration(days: 2)),
    ),
  ];

  void _showNewEntrySheet() {
    final textCtrl = TextEditingController();
    String selectedMood = '🔥';
    String selectedHabit = 'Deep Work Session';

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) {
          final theme = ThemeService.instance.current;
          return Container(
            decoration: BoxDecoration(
              color: theme.surface,
              borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
              border: Border(top: BorderSide(color: theme.hairline)),
            ),
            padding: EdgeInsets.only(
              top: 24,
              left: 24,
              right: 24,
              bottom: MediaQuery.of(ctx).viewInsets.bottom + 24,
            ),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      margin: const EdgeInsets.only(bottom: 20),
                      decoration: BoxDecoration(
                        color: theme.textSecondary.withOpacity(0.35),
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  Text(
                    'LOG REFLECTION',
                    style: TextStyle(color: theme.accent, fontSize: 11, fontWeight: FontWeight.w900, letterSpacing: 2.0),
                  ),
                  const SizedBox(height: 4),
                  Text('Habit Journal', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w900, color: theme.text)),
                  const SizedBox(height: 18),

                  // Mood selector
                  Text('HOW DID IT FEEL?', style: TextStyle(color: theme.textSecondary, fontSize: 10, fontWeight: FontWeight.bold, letterSpacing: 1.2)),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: ['🔥', '⚡', '🧘', '😊', '😴'].map((m) {
                      final isSel = m == selectedMood;
                      return GestureDetector(
                        onTap: () => setModalState(() => selectedMood = m),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                          decoration: BoxDecoration(
                            color: isSel ? theme.accent.withOpacity(0.2) : theme.surfaceHigh,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: isSel ? theme.accent : Colors.transparent),
                          ),
                          child: Text(m, style: const TextStyle(fontSize: 22)),
                        ),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 18),

                  // Text
                  Text('NOTES & INSIGHTS', style: TextStyle(color: theme.textSecondary, fontSize: 10, fontWeight: FontWeight.bold, letterSpacing: 1.2)),
                  const SizedBox(height: 8),
                  TextField(
                    controller: textCtrl,
                    maxLines: 4,
                    style: TextStyle(color: theme.text, fontSize: 14),
                    decoration: InputDecoration(
                      hintText: 'What went well? What caused friction today?',
                      hintStyle: TextStyle(color: theme.textSecondary.withOpacity(0.7)),
                      filled: true,
                      fillColor: theme.surfaceHigh,
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
                    ),
                  ),
                  const SizedBox(height: 24),

                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: theme.accent,
                        foregroundColor: theme.onAccent,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      ),
                      onPressed: () {
                        final text = textCtrl.text.trim();
                        if (text.isNotEmpty) {
                          setState(() {
                            _entries.insert(
                              0,
                              JournalEntry(
                                id: DateTime.now().millisecondsSinceEpoch.toString(),
                                habitName: selectedHabit,
                                text: text,
                                mood: selectedMood,
                                date: DateTime.now(),
                              ),
                            );
                          });
                          Navigator.pop(ctx);
                        }
                      },
                      child: const Text('SAVE ENTRY', style: TextStyle(fontWeight: FontWeight.w900, letterSpacing: 1.5)),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: ThemeService.instance,
      builder: (context, _) {
        final theme = ThemeService.instance.current;
        return Scaffold(
          backgroundColor: theme.background,
          appBar: AppBar(
            title: Text(
              'HABIT JOURNAL',
              style: TextStyle(
                fontWeight: FontWeight.w900,
                letterSpacing: 2.0,
                color: theme.accent,
                fontSize: 18,
              ),
            ),
            backgroundColor: Colors.transparent,
            elevation: 0,
          ),
          body: ListView(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
            children: [
              Text(
                'YOUR STORY',
                style: TextStyle(color: theme.textSecondary, fontSize: 11, fontWeight: FontWeight.bold, letterSpacing: 1.5),
              ),
              const SizedBox(height: 6),
              Text(
                'Reflect & Repeat.',
                style: TextStyle(fontSize: 34, fontWeight: FontWeight.w900, height: 1.15, letterSpacing: -0.5, color: theme.text),
              ),
              const SizedBox(height: 20),

              // Daily quote
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: theme.surface,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: theme.hairline),
                ),
                child: Row(
                  children: [
                    Icon(Icons.format_quote, color: theme.accent, size: 24),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'Reflection is the most underrated habit of all.',
                        style: TextStyle(fontStyle: FontStyle.italic, color: theme.textSecondary, fontSize: 13),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),

              // Feed header
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('PAST REFLECTIONS', style: TextStyle(color: theme.textSecondary, fontSize: 11, fontWeight: FontWeight.bold, letterSpacing: 1.2)),
                  Text('${_entries.length} ENTRIES', style: TextStyle(color: theme.textSecondary, fontSize: 11, fontWeight: FontWeight.bold)),
                ],
              ),
              const SizedBox(height: 12),

              ..._entries.map((entry) {
                return Container(
                  margin: const EdgeInsets.only(bottom: 14),
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: theme.surface,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: theme.hairline),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Row(
                            children: [
                              Text(entry.mood, style: const TextStyle(fontSize: 18)),
                              const SizedBox(width: 8),
                              Text(
                                entry.habitName,
                                style: TextStyle(color: theme.accent, fontWeight: FontWeight.w900, fontSize: 13),
                              ),
                            ],
                          ),
                          Text(
                            '${entry.date.day}/${entry.date.month}',
                            style: TextStyle(color: theme.textSecondary, fontSize: 11, fontWeight: FontWeight.bold),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Text(
                        entry.text,
                        style: TextStyle(color: theme.text, fontSize: 14, height: 1.45),
                      ),
                    ],
                  ),
                );
              }),

              const SizedBox(height: 60),
            ],
          ),
          floatingActionButton: FloatingActionButton(
            backgroundColor: theme.accent,
            foregroundColor: theme.onAccent,
            onPressed: _showNewEntrySheet,
            child: const Icon(Icons.edit_note, size: 28),
          ),
        );
      },
    );
  }
}
