import 'package:flutter/material.dart';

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
        builder: (ctx, setModalState) => Container(
          decoration: const BoxDecoration(
            color: Color(0xFF141414),
            borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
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
                    decoration: BoxDecoration(color: Colors.white24, borderRadius: BorderRadius.circular(2)),
                  ),
                ),
                const Text(
                  'LOG REFLECTION',
                  style: TextStyle(color: Color(0xFFff906a), fontSize: 11, fontWeight: FontWeight.w900, letterSpacing: 2.0),
                ),
                const SizedBox(height: 4),
                const Text('Habit Journal', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w900, color: Colors.white)),
                const SizedBox(height: 18),

                // Mood selector
                const Text('HOW DID IT FEEL?', style: TextStyle(color: Colors.grey, fontSize: 10, fontWeight: FontWeight.bold, letterSpacing: 1.2)),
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
                          color: isSel ? const Color(0xFFff906a).withOpacity(0.2) : const Color(0xFF202020),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: isSel ? const Color(0xFFff906a) : Colors.transparent),
                        ),
                        child: Text(m, style: const TextStyle(fontSize: 22)),
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 18),

                // Text
                const Text('NOTES & INSIGHTS', style: TextStyle(color: Colors.grey, fontSize: 10, fontWeight: FontWeight.bold, letterSpacing: 1.2)),
                const SizedBox(height: 8),
                TextField(
                  controller: textCtrl,
                  maxLines: 4,
                  style: const TextStyle(color: Colors.white, fontSize: 14),
                  decoration: InputDecoration(
                    hintText: 'What went well? What caused friction today?',
                    hintStyle: const TextStyle(color: Colors.white30),
                    filled: true,
                    fillColor: const Color(0xFF202020),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
                  ),
                ),
                const SizedBox(height: 24),

                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFff906a),
                      foregroundColor: const Color(0xFF591700),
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
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'HABIT JOURNAL',
          style: TextStyle(
            fontWeight: FontWeight.w900,
            letterSpacing: 2.0,
            color: Color(0xFFff906a),
            fontSize: 18,
          ),
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: ListView(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        children: [
          const Text(
            'YOUR STORY',
            style: TextStyle(color: Colors.grey, fontSize: 11, fontWeight: FontWeight.bold, letterSpacing: 1.5),
          ),
          const SizedBox(height: 6),
          const Text(
            'Reflect & Repeat.',
            style: TextStyle(fontSize: 34, fontWeight: FontWeight.w900, height: 1.15, letterSpacing: -0.5),
          ),
          const SizedBox(height: 20),

          // Daily quote
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: const Color(0xFF161616),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.white12),
            ),
            child: const Row(
              children: [
                Icon(Icons.format_quote, color: Color(0xFFff906a), size: 24),
                SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'Reflection is the most underrated habit of all.',
                    style: TextStyle(fontStyle: FontStyle.italic, color: Colors.white70, fontSize: 13),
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
              const Text('PAST REFLECTIONS', style: TextStyle(color: Colors.grey, fontSize: 11, fontWeight: FontWeight.bold, letterSpacing: 1.2)),
              Text('${_entries.length} ENTRIES', style: const TextStyle(color: Colors.grey, fontSize: 11, fontWeight: FontWeight.bold)),
            ],
          ),
          const SizedBox(height: 12),

          ..._entries.map((entry) {
            return Container(
              margin: const EdgeInsets.only(bottom: 14),
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: const Color(0xFF1a1a1a),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: Colors.white10),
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
                            style: const TextStyle(color: Color(0xFFff906a), fontWeight: FontWeight.w900, fontSize: 13),
                          ),
                        ],
                      ),
                      Text(
                        '${entry.date.day}/${entry.date.month}',
                        style: const TextStyle(color: Colors.grey, fontSize: 11, fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text(
                    entry.text,
                    style: const TextStyle(color: Colors.white, fontSize: 14, height: 1.45),
                  ),
                ],
              ),
            );
          }),

          const SizedBox(height: 60),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: const Color(0xFFff906a),
        foregroundColor: const Color(0xFF591700),
        onPressed: _showNewEntrySheet,
        child: const Icon(Icons.edit_note, size: 28),
      ),
    );
  }
}
