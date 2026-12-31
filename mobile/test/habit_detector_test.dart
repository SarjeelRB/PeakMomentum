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

    test('does not match substrings inside unrelated words', () {
      expect(HabitDetector.detect('network').detected, isFalse);
      expect(HabitDetector.detect('Network with team').detected, isFalse);
      expect(HabitDetector.detect('bake bread').detected, isFalse);
      expect(HabitDetector.detect('Sunday brunch').detected, isFalse);
      expect(HabitDetector.detect('scan barcode').detected, isFalse);
      expect(HabitDetector.detect('clean bedroom').detected, isFalse);
    });

    test('matches valid plurals and word forms', () {
      final workouts = HabitDetector.detect('Morning workouts');
      expect(workouts.detected, isTrue);
      expect(workouts.category, 'Fitness');

      final squats = HabitDetector.detect('20 squats');
      expect(squats.detected, isTrue);
      expect(squats.category, 'Fitness');
      expect(squats.unit, 'REPS');

      final working = HabitDetector.detect('working 30 mins');
      expect(working.detected, isTrue);
      expect(working.category, 'Productivity');
      expect(working.unit, 'MIN');
      expect(working.target, 30.0);

      final books = HabitDetector.detect('Finish 2 books');
      expect(books.detected, isTrue);
      expect(books.category, 'Mindset');
    });

    test('parses steps as STEP unit', () {
      final walkSteps = HabitDetector.detect('Walk 10000 steps');
      expect(walkSteps.detected, isTrue);
      expect(walkSteps.category, 'Fitness');
      expect(walkSteps.unit, 'STEP');
      expect(walkSteps.target, 10000.0);

      final plainSteps = HabitDetector.detect('8000 steps');
      expect(plainSteps.detected, isTrue);
      expect(plainSteps.unit, 'STEP');
      expect(plainSteps.target, 8000.0);

      final oneStep = HabitDetector.detect('Take 1 step');
      expect(oneStep.detected, isTrue);
      expect(oneStep.unit, 'STEP');
      expect(oneStep.target, 1.0);
    });

    test('auto-suggests v12 emojis for swim, music, vitamins, and gratitude', () {
      expect(HabitDetector.detect('Morning swim').emoji, '🏊');
      expect(HabitDetector.detect('Practice guitar 20 mins').emoji, '🎵');
      expect(HabitDetector.detect('Take vitamins').emoji, '💊');
      expect(HabitDetector.detect('Daily gratitude').emoji, '🌟');
      expect(HabitDetector.detect('Healthy meal').emoji, '🥗');
      expect(HabitDetector.detect('Budget review').emoji, '💰');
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
