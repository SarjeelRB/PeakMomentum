import 'dart:convert';

class Habit {
  final dynamic id;
  final String name;
  final String category;
  final String emoji;
  final String goal;
  final String unit;
  final double target;
  final double progress;
  final bool done;
  final String color;
  final String frequency;
  final List<int> customDays;
  final String reminderTime;

  const Habit({
    required this.id,
    required this.name,
    this.category = 'General',
    this.emoji = '⚡',
    this.goal = '',
    this.unit = '',
    this.target = 1.0,
    this.progress = 0.0,
    this.done = false,
    this.color = 'text-primary',
    this.frequency = 'Everyday',
    this.customDays = const [0, 1, 2, 3, 4, 5, 6],
    this.reminderTime = '07:00 AM',
  });

  /// Completion percentage from 0.0 to 1.0
  double get completionPercentage {
    if (done) return 1.0;
    if (target <= 0) return 0.0;
    final ratio = progress / target;
    return ratio.clamp(0.0, 1.0);
  }

  Habit copyWith({
    dynamic id,
    String? name,
    String? category,
    String? emoji,
    String? goal,
    String? unit,
    double? target,
    double? progress,
    bool? done,
    String? color,
    String? frequency,
    List<int>? customDays,
    String? reminderTime,
  }) {
    return Habit(
      id: id ?? this.id,
      name: name ?? this.name,
      category: category ?? this.category,
      emoji: emoji ?? this.emoji,
      goal: goal ?? this.goal,
      unit: unit ?? this.unit,
      target: target ?? this.target,
      progress: progress ?? this.progress,
      done: done ?? this.done,
      color: color ?? this.color,
      frequency: frequency ?? this.frequency,
      customDays: customDays ?? this.customDays,
      reminderTime: reminderTime ?? this.reminderTime,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'category': category,
      'emoji': emoji,
      'goal': goal,
      'unit': unit,
      'target': target,
      'progress': progress,
      'done': done,
      'color': color,
      'frequency': frequency,
      'customDays': customDays,
      'reminderTime': reminderTime,
    };
  }

  factory Habit.fromMap(Map<String, dynamic> map) {
    return Habit(
      id: map['id'],
      name: map['name'] ?? '',
      category: map['category'] ?? 'General',
      emoji: map['emoji'] ?? '⚡',
      goal: map['goal'] ?? '',
      unit: map['unit'] ?? '',
      target: (map['target'] as num?)?.toDouble() ?? 1.0,
      progress: (map['progress'] as num?)?.toDouble() ?? 0.0,
      done: map['done'] == true,
      color: map['color'] ?? 'text-primary',
      frequency: map['frequency'] ?? 'Everyday',
      customDays: (map['customDays'] as List?)?.map((e) => (e as num).toInt()).toList() ?? const [0, 1, 2, 3, 4, 5, 6],
      reminderTime: map['reminderTime'] ?? '07:00 AM',
    );
  }

  String toJson() => json.encode(toMap());

  factory Habit.fromJson(String source) =>
      Habit.fromMap(json.decode(source) as Map<String, dynamic>);

  /// Mirroring the Web version's default habits (PM.defaultHabits)
  static List<Habit> defaultHabits() {
    return [
      const Habit(
        id: 1,
        name: 'Deep Work Session',
        category: 'Productivity',
        emoji: '🔥',
        goal: '60 mins focus',
        unit: 'MIN',
        target: 60.0,
        done: false,
        progress: 0.0,
        color: 'text-primary',
      ),
      const Habit(
        id: 2,
        name: 'Hydrate Well',
        category: 'Wellness',
        emoji: '💧',
        goal: '2.5 Liters',
        unit: 'L',
        target: 2.5,
        done: false,
        progress: 0.0,
        color: 'text-tertiary',
      ),
      const Habit(
        id: 3,
        name: 'Evening Reading',
        category: 'Mindset',
        emoji: '📖',
        goal: '20 Pages',
        unit: 'PGS',
        target: 20.0,
        done: false,
        progress: 0.0,
        color: 'text-secondary',
      ),
      const Habit(
        id: 4,
        name: 'Morning Run',
        category: 'Fitness',
        emoji: '🏃',
        goal: '5 km',
        unit: 'KM',
        target: 5.0,
        done: false,
        progress: 0.0,
        color: 'text-primary',
      ),
      const Habit(
        id: 5,
        name: 'Meditation',
        category: 'Mindfulness',
        emoji: '🧘',
        goal: '10 mins',
        unit: 'MIN',
        target: 10.0,
        done: false,
        progress: 0.0,
        color: 'text-tertiary',
      ),
    ];
  }
}
