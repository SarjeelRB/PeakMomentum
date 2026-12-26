import 'package:flutter_test/flutter_test.dart';
import 'package:peakmomentum/services/habit_detector.dart';

void main() {
  group('HabitDetector.detect', () {
    test('detects "run 5 km"', () {
      final res = HabitDetector.detect('run 5 km');
      expect(res.detected, isTrue);
      expect(res.emoji, '🏃');
      expect(res.category, 'Fitness');
      expect(res.unit, 'KM');
      expect(res.target, 5.0);
    });

    test('detects "Read 20 pages"', () {
      final res = HabitDetector.detect('Read 20 pages');
      expect(res.detected, isTrue);
      expect(res.emoji, '📖');
      expect(res.category, 'Mindset');
      expect(res.unit, 'PGS');
      expect(res.target, 20.0);
    });

    test('detects "Drink 2.5 liters"', () {
      final res = HabitDetector.detect('Drink 2.5 liters');
      expect(res.detected, isTrue);
      expect(res.emoji, '💧');
      expect(res.category, 'Wellness');
      expect(res.unit, 'L');
      expect(res.target, 2.5);
    });

    test('detects "meditate" without number', () {
      final res = HabitDetector.detect('meditate');
      expect(res.detected, isTrue);
      expect(res.emoji, '🧘');
      expect(res.category, 'Mindfulness');
      expect(res.unit, 'MIN');
      expect(res.target, isNull);
    });

    test('detects "gym" without number', () {
      final res = HabitDetector.detect('gym');
      expect(res.detected, isTrue);
      expect(res.emoji, '🏋️');
      expect(res.category, 'Fitness');
      expect(res.unit, 'REPS');
      expect(res.target, isNull);
    });

    test('returns detected=false for plain unrecognized name', () {
      final res = HabitDetector.detect('Call Mom');
      expect(res.detected, isFalse);
      expect(res.unit, isNull);
      expect(res.target, isNull);
    });

    test('converts ml to L', () {
      final res = HabitDetector.detect('Drink 500 ml water');
      expect(res.detected, isTrue);
      expect(res.unit, 'L');
      expect(res.target, 0.5);
    });
  });

  group('HabitDetector.formatNumber', () {
    test('strips trailing .0 and keeps decimals', () {
      expect(HabitDetector.formatNumber(5.0), '5');
      expect(HabitDetector.formatNumber(2.5), '2.5');
      expect(HabitDetector.formatNumber(0.25), '0.25');
      expect(HabitDetector.formatNumber(2.50), '2.5');
    });
  });
}
