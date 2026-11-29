import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import '../models/habit.dart';
import 'habit_storage_service.dart';

class SyncService {
  /// Auto-detect server origin on Web (works on LAN IP or localhost), fallback for native.
  static String get baseUrl => kIsWeb ? Uri.base.origin : 'http://10.11.126.87:8080';

  /// Check whether the sync server is reachable
  static Future<bool> isServerOnline() async {
    try {
      final res = await http
          .get(Uri.parse('$baseUrl/api/health'))
          .timeout(const Duration(seconds: 2));
      return res.statusCode == 200;
    } catch (_) {
      return false;
    }
  }

  /// Push local habits to server
  static Future<bool> pushHabits(List<Habit> habits) async {
    try {
      final payload = json.encode(habits.map((h) => h.toMap()).toList());
      final res = await http
          .post(
            Uri.parse('$baseUrl/api/habits'),
            headers: {'Content-Type': 'application/json'},
            body: payload,
          )
          .timeout(const Duration(seconds: 3));
      return res.statusCode == 200;
    } catch (_) {
      return false;
    }
  }

  /// Pull latest habits from server
  static Future<List<Habit>?> pullHabits() async {
    try {
      final res = await http
          .get(Uri.parse('$baseUrl/api/habits'))
          .timeout(const Duration(seconds: 3));

      if (res.statusCode == 200) {
        final body = res.body;
        if (body.isNotEmpty && body != '[]') {
          final List<dynamic> decoded = json.decode(body);
          final serverHabits = decoded
              .map((item) => Habit.fromMap(Map<String, dynamic>.from(item)))
              .toList();
          if (serverHabits.isNotEmpty) {
            await HabitStorageService.saveHabits(serverHabits);
            return serverHabits;
          }
        }
      }
    } catch (_) {}
    return null;
  }
}
