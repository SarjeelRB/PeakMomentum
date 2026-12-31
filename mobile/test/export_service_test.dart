import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:peakmomentum/models/habit.dart';
import 'package:peakmomentum/services/export_service.dart';

void main() {
  test('ExportService.buildBackupJson produces valid JSON with habits and history', () {
    final jsonText = ExportService.buildBackupJson(
      habits: const [
        Habit(
          id: 1,
          name: 'Morning Run',
          category: 'Fitness',
          emoji: '🏃',
          goal: '5 km',
          unit: 'KM',
          target: 5,
          progress: 5,
          done: true,
        ),
      ],
      history: {
        '2026-12-25': {'done': 1, 'total': 1, 'pct': 100},
      },
      streak: 7,
      focusHistory: {'2026-12-25': 45},
      now: DateTime.utc(2026, 12, 26, 12, 0),
    );

    final decoded = json.decode(jsonText) as Map<String, dynamic>;
    expect(decoded['app'], 'PeakMomentum');
    expect(decoded['streak'], 7);
    expect(decoded['exportedAt'], '2026-12-26T12:00:00.000Z');
    expect((decoded['habits'] as List).length, 1);
    expect((decoded['habits'] as List).first['name'], 'Morning Run');
    expect((decoded['history'] as Map)['2026-12-25']['pct'], 100);
    expect((decoded['focusHistory'] as Map)['2026-12-25'], 45);
  });
}
