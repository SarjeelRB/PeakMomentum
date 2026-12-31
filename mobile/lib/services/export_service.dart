import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:share_plus/share_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/habit.dart';
import 'habit_storage_service.dart';

class ExportService {
  ExportService._();

  /// Builds valid, pretty-printed JSON containing habits, completion history,
  /// streak, and focus history.
  static String buildBackupJson({
    required List<Habit> habits,
    required Map<String, Map<String, dynamic>> history,
    required int streak,
    required Map<String, dynamic> focusHistory,
    DateTime? now,
  }) {
    final timestamp = (now ?? DateTime.now()).toUtc().toIso8601String();
    final payload = <String, dynamic>{
      'app': 'PeakMomentum',
      'version': 1,
      'exportedAt': timestamp,
      'streak': streak,
      'habits': habits.map((h) => h.toMap()).toList(),
      'history': history,
      'focusHistory': focusHistory,
    };
    return const JsonEncoder.withIndent('  ').convert(payload);
  }

  /// Creates `peakmomentum_backup_YYYY-MM-DD.json` and opens the system share
  /// sheet so the user can save or share it as a JSON file.
  static Future<({String fileName, int habitsCount, int historyDays})>
      exportHabitsAndHistory() async {
    final habits = await HabitStorageService.loadHabits();
    final history = await HabitStorageService.loadHistory();
    final streak = await HabitStorageService.loadStreak();
    final prefs = await SharedPreferences.getInstance();
    final rawFocus = prefs.getString('pm_focus_history');
    Map<String, dynamic> focusHistory = {};
    if (rawFocus != null && rawFocus.isNotEmpty) {
      try {
        focusHistory = Map<String, dynamic>.from(json.decode(rawFocus) as Map);
      } catch (_) {}
    }

    final now = DateTime.now();
    final dateKey =
        '${now.year.toString().padLeft(4, '0')}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
    final fileName = 'peakmomentum_backup_$dateKey.json';
    final jsonText = buildBackupJson(
      habits: habits,
      history: history,
      streak: streak,
      focusHistory: focusHistory,
      now: now,
    );

    if (kIsWeb) {
      final bytes = Uint8List.fromList(utf8.encode(jsonText));
      await SharePlus.instance.share(
        ShareParams(
          files: [
            XFile.fromData(
              bytes,
              name: fileName,
              mimeType: 'application/json',
            ),
          ],
          text: 'PeakMomentum habits and history backup',
        ),
      );
    } else {
      final file = File('${Directory.systemTemp.path}/$fileName');
      await file.writeAsString(jsonText, flush: true);
      await SharePlus.instance.share(
        ShareParams(
          files: [
            XFile(file.path, name: fileName, mimeType: 'application/json'),
          ],
          text: 'PeakMomentum habits and history backup',
        ),
      );
    }

    return (
      fileName: fileName,
      habitsCount: habits.length,
      historyDays: history.length,
    );
  }
}
