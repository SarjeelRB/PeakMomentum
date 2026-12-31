class HabitDetectionResult {
  final String? emoji;
  final List<String> altEmojis;
  final String? category;
  final String? unit;
  final double? target;
  final bool detected;

  const HabitDetectionResult({
    this.emoji,
    this.altEmojis = const [],
    this.category,
    this.unit,
    this.target,
    this.detected = false,
  });

  Map<String, dynamic> toMap() => {
        'emoji': emoji,
        'category': category,
        'unit': unit,
        'target': target,
      };
}

class _KeywordRule {
  final List<String> keywords;
  final String category;
  final String defaultUnit;
  final String emoji;
  final List<String> altEmojis;

  const _KeywordRule({
    required this.keywords,
    required this.category,
    required this.defaultUnit,
    required this.emoji,
    required this.altEmojis,
  });
}

class HabitDetector {
  HabitDetector._();

  static const List<String> supportedUnits = [
    'STEP',
    'KM',
    'MIN',
    'HR',
    'L',
    'PGS',
    'REPS',
  ];

  static const List<_KeywordRule> _rules = [
    _KeywordRule(
      keywords: ['cycle', 'cycling', 'bike'],
      category: 'Fitness',
      defaultUnit: 'KM',
      emoji: '🚴',
      altEmojis: ['🚴', '🏃', '⚡', '🔥', '🏅'],
    ),
    _KeywordRule(
      keywords: ['run', 'running', 'walk', 'walking', 'jog', 'jogging', 'sprint', 'hike', 'hiking', 'steps', 'cardio'],
      category: 'Fitness',
      defaultUnit: 'KM',
      emoji: '🏃',
      altEmojis: ['🏃', '🚶', '👟', '⚡', '🔥'],
    ),
    _KeywordRule(
      keywords: ['swim', 'swimming', 'pool'],
      category: 'Fitness',
      defaultUnit: 'MIN',
      emoji: '🏊',
      altEmojis: ['🏊', '🌊', '💪', '⚡', '🔥'],
    ),
    _KeywordRule(
      keywords: ['gym', 'workout', 'exercise', 'pushup', 'pushups', 'lift', 'weights', 'squat', 'plank', 'pullup', 'strength'],
      category: 'Fitness',
      defaultUnit: 'REPS',
      emoji: '🏋️',
      altEmojis: ['🏋️', '💪', '🔥', '⚡', '🎯'],
    ),
    _KeywordRule(
      keywords: ['water', 'hydrate', 'hydration', 'drink'],
      category: 'Wellness',
      defaultUnit: 'L',
      emoji: '💧',
      altEmojis: ['💧', '🥤', '🌊', '✨', '💚'],
    ),
    _KeywordRule(
      keywords: ['eat', 'food', 'diet', 'meal', 'nutrition', 'salad', 'healthy'],
      category: 'Wellness',
      defaultUnit: 'REPS',
      emoji: '🥗',
      altEmojis: ['🥗', '🥦', '🍎', '💚', '✨'],
    ),
    _KeywordRule(
      keywords: ['vitamin', 'vitamins', 'medicine', 'supplement', 'pill', 'pills'],
      category: 'Wellness',
      defaultUnit: 'REPS',
      emoji: '💊',
      altEmojis: ['💊', '🧴', '💧', '❤️', '✨'],
    ),
    _KeywordRule(
      keywords: ['cold shower', 'shower', 'skincare'],
      category: 'Wellness',
      defaultUnit: 'MIN',
      emoji: '🚿',
      altEmojis: ['🚿', '❄️', '💦', '🧴', '✨'],
    ),
    _KeywordRule(
      keywords: ['read', 'reading', 'book', 'books', 'pages'],
      category: 'Mindset',
      defaultUnit: 'PGS',
      emoji: '📖',
      altEmojis: ['📖', '📚', '🧠', '💡', '✍️'],
    ),
    _KeywordRule(
      keywords: ['meditate', 'meditation', 'yoga', 'stretch', 'stretching', 'pilates', 'breath', 'breathe', 'breathing', 'mindful', 'calm'],
      category: 'Mindfulness',
      defaultUnit: 'MIN',
      emoji: '🧘',
      altEmojis: ['🧘', '🤸', '🌬️', '🌿', '✨'],
    ),
    _KeywordRule(
      keywords: ['gratitude', 'thankful', 'affirmation', 'positive'],
      category: 'Mindfulness',
      defaultUnit: 'MIN',
      emoji: '🌟',
      altEmojis: ['🌟', '✨', '🌅', '❤️', '🙏'],
    ),
    _KeywordRule(
      keywords: ['journal', 'journaling', 'diary', 'write', 'blog'],
      category: 'Mindfulness',
      defaultUnit: 'MIN',
      emoji: '📝',
      altEmojis: ['📝', '✍️', '📖', '💭', '✨'],
    ),
    _KeywordRule(
      keywords: ['code', 'coding', 'program', 'programming', 'develop', 'software'],
      category: 'Productivity',
      defaultUnit: 'MIN',
      emoji: '💻',
      altEmojis: ['💻', '⌨️', '🎯', '🧠', '🚀'],
    ),
    _KeywordRule(
      keywords: ['study', 'studying', 'work', 'focus', 'deep work', 'learn'],
      category: 'Productivity',
      defaultUnit: 'MIN',
      emoji: '📚',
      altEmojis: ['📚', '🎯', '⏱️', '💡', '🔥'],
    ),
    _KeywordRule(
      keywords: ['money', 'finance', 'save', 'invest', 'budget'],
      category: 'Productivity',
      defaultUnit: 'MIN',
      emoji: '💰',
      altEmojis: ['💰', '📈', '💳', '🎯', '✨'],
    ),
    _KeywordRule(
      keywords: ['music', 'guitar', 'piano', 'sing', 'practice'],
      category: 'Mindset',
      defaultUnit: 'MIN',
      emoji: '🎵',
      altEmojis: ['🎵', '🎸', '🎹', '🎤', '✨'],
    ),
    _KeywordRule(
      keywords: ['draw', 'paint', 'art', 'sketch', 'design'],
      category: 'Mindset',
      defaultUnit: 'MIN',
      emoji: '🎨',
      altEmojis: ['🎨', '✏️', '🖌️', '💡', '✨'],
    ),
    _KeywordRule(
      keywords: ['sleep', 'sleeping', 'bed', 'rest', 'nap'],
      category: 'Wellness',
      defaultUnit: 'HR',
      emoji: '😴',
      altEmojis: ['😴', '🌙', '🛏️', '✨', '💤'],
    ),
  ];

  static final RegExp _numUnitRegex = RegExp(
    r'(\d+(?:\.\d+)?)\s*(kms?|kilometers?|kilometres?|mins?|minutes?|hrs?|hours?|liters?|litres?|ml|l|pages?|pgs?|pg|reps?|times|steps?)\b',
    caseSensitive: false,
  );

  static ({String unit, double target})? parseNumberAndUnit(String text) {
    final match = _numUnitRegex.firstMatch(text);
    if (match == null) return null;
    final rawNum = double.tryParse(match.group(1) ?? '');
    final rawUnit = (match.group(2) ?? '').toLowerCase();
    if (rawNum == null || rawNum <= 0) return null;

    if (rawUnit == 'km' ||
        rawUnit == 'kms' ||
        rawUnit.startsWith('kilometer') ||
        rawUnit.startsWith('kilometre')) {
      return (unit: 'KM', target: rawNum);
    }
    if (rawUnit == 'min' || rawUnit == 'mins' || rawUnit.startsWith('minute')) {
      return (unit: 'MIN', target: rawNum);
    }
    if (rawUnit == 'hr' || rawUnit == 'hrs' || rawUnit.startsWith('hour')) {
      return (unit: 'HR', target: rawNum);
    }
    if (rawUnit == 'ml') {
      final liters = (rawNum / 1000.0 * 100).round() / 100.0;
      return (unit: 'L', target: liters);
    }
    if (rawUnit == 'l' ||
        rawUnit.startsWith('liter') ||
        rawUnit.startsWith('litre')) {
      return (unit: 'L', target: rawNum);
    }
    if (rawUnit.startsWith('page') || rawUnit == 'pg' || rawUnit == 'pgs') {
      return (unit: 'PGS', target: rawNum);
    }
    if (rawUnit.startsWith('rep') || rawUnit == 'times') {
      return (unit: 'REPS', target: rawNum);
    }
    if (rawUnit.startsWith('step')) {
      return (unit: 'STEP', target: rawNum);
    }
    return null;
  }

  static HabitDetectionResult detect(String name, [String goalText = '']) {
    final trimmedName = name.trim();
    final trimmedGoal = goalText.trim();
    if (trimmedName.length < 3 && trimmedGoal.length < 3) {
      return const HabitDetectionResult(detected: false);
    }

    final parsed = parseNumberAndUnit(trimmedName) ??
        parseNumberAndUnit(trimmedGoal);

    final lower = '$trimmedName $trimmedGoal'.toLowerCase();
    _KeywordRule? matchedRule;
    for (final rule in _rules) {
      for (final kw in rule.keywords) {
        if (RegExp(r'\b' + RegExp.escape(kw) + r'(?:s|es|ing|ed)?\b')
            .hasMatch(lower)) {
          matchedRule = rule;
          break;
        }
      }
      if (matchedRule != null) break;
    }

    if (matchedRule == null && parsed == null) {
      return const HabitDetectionResult(detected: false);
    }

    final unit = parsed?.unit ?? matchedRule?.defaultUnit ?? 'STEP';
    final target = parsed?.target;
    final category = matchedRule?.category;
    final emoji = matchedRule?.emoji;
    final alts = matchedRule?.altEmojis ?? const <String>[];

    return HabitDetectionResult(
      emoji: emoji,
      altEmojis: alts,
      category: category,
      unit: unit,
      target: target,
      detected: true,
    );
  }

  static double stepForUnit(String unit) {
    switch (unit.toUpperCase()) {
      case 'KM':
        return 0.5;
      case 'MIN':
        return 5.0;
      case 'HR':
        return 0.5;
      case 'L':
        return 0.25;
      case 'PGS':
      case 'REPS':
      case 'STEP':
      default:
        return 1.0;
    }
  }

  static String formatNumber(double value) {
    final rounded = (value * 100).round() / 100.0;
    if ((rounded - rounded.roundToDouble()).abs() < 0.001) {
      return rounded.round().toString();
    }
    final str = rounded.toStringAsFixed(2);
    return str.replaceFirst(RegExp(r'\.?0+$'), '');
  }

  static String formatGoal(double target, String unit) {
    final numStr = formatNumber(target);
    switch (unit.toUpperCase()) {
      case 'KM':
        return '$numStr km';
      case 'MIN':
        return '$numStr min';
      case 'HR':
        return '$numStr hr';
      case 'L':
        return '$numStr L';
      case 'PGS':
        return '$numStr pages';
      case 'REPS':
        return '$numStr reps';
      case 'STEP':
      default:
        return '$numStr ${target == 1 ? 'step' : 'steps'}';
    }
  }
}
