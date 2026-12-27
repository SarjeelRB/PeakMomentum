import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../config.dart';
import 'habit_storage_service.dart';
import 'shield_service.dart';

class ChatMessage {
  final String text;
  final bool isUser;
  final DateTime timestamp;
  final bool isError;
  final String? retryPrompt;

  ChatMessage({
    required this.text,
    required this.isUser,
    DateTime? timestamp,
    this.isError = false,
    this.retryPrompt,
  }) : timestamp = timestamp ?? DateTime.now();

  Map<String, dynamic> toJson() => {
        'text': text,
        'isUser': isUser,
        'timestamp': timestamp.toIso8601String(),
      };

  factory ChatMessage.fromJson(Map<String, dynamic> json) => ChatMessage(
        text: json['text'] as String? ?? '',
        isUser: json['isUser'] as bool? ?? false,
        timestamp: DateTime.tryParse(json['timestamp'] as String? ?? '') ?? DateTime.now(),
      );
}

enum CoachErrorType { network, rateLimited, notConfigured, server }

class CoachException implements Exception {
  final CoachErrorType type;
  final String message;

  const CoachException(this.type, this.message);

  String get userMessage {
    switch (type) {
      case CoachErrorType.network:
        return "Can't reach the coach. Check your connection.";
      case CoachErrorType.rateLimited:
        return 'Hourly limit reached, try again later';
      case CoachErrorType.notConfigured:
        return "Coach isn't set up yet";
      case CoachErrorType.server:
        return message.isNotEmpty ? message : 'Coach returned an error.';
    }
  }
}

class CoachContext {
  final int streak;
  final int bestStreak;
  final int habitsDone;
  final int habitsTotal;
  final List<String> habitNames;
  final int focusMinsToday;
  final int blockedAttempts;
  final int hourOfDay;

  const CoachContext({
    required this.streak,
    required this.bestStreak,
    required this.habitsDone,
    required this.habitsTotal,
    required this.habitNames,
    required this.focusMinsToday,
    required this.blockedAttempts,
    required this.hourOfDay,
  });

  static Future<CoachContext> fromStorage() async {
    final prefs = await SharedPreferences.getInstance();
    final habits = await HabitStorageService.loadHabits();
    final streak = await HabitStorageService.loadStreak();
    final focusToday = await FocusStorage.loadToday();
    final savedBest = prefs.getInt('pm_best_streak') ?? streak;
    final bestStreak = streak > savedBest ? streak : savedBest;
    if (bestStreak > savedBest) {
      await prefs.setInt('pm_best_streak', bestStreak);
    }

    return CoachContext(
      streak: streak,
      bestStreak: bestStreak,
      habitsDone: habits.where((h) => h.done).length,
      habitsTotal: habits.length,
      habitNames: habits.map((h) => h.name).toList(),
      focusMinsToday: focusToday.minutes,
      blockedAttempts: ShieldService.instance.blockedAttempts,
      hourOfDay: DateTime.now().hour,
    );
  }

  Map<String, dynamic> toJson() => {
        'streak': streak,
        'bestStreak': bestStreak,
        'habitsDone': habitsDone,
        'habitsTotal': habitsTotal,
        'habitNames': habitNames,
        'focusMinsToday': focusMinsToday,
        'blockedAttempts': blockedAttempts,
        'hourOfDay': hourOfDay,
      };
}

class CoachService {
  static String get _endpoint {
    final base = kIsWeb ? Uri.base.origin : AppConfig.serverUrl;
    return '$base/api/coach';
  }

  static Future<bool?> checkStatus() async {
    try {
      final res = await http
          .get(Uri.parse('$_endpoint/status'))
          .timeout(const Duration(seconds: 5));
      if (res.statusCode == 200) {
        final decoded = jsonDecode(res.body) as Map<String, dynamic>;
        return decoded['configured'] == true;
      }
    } catch (_) {}
    return null;
  }

  static Future<String> sendMessage(
    String message,
    List<ChatMessage> history,
    CoachContext ctx,
  ) async {
    final recent = history.where((m) => !m.isError).toList();
    final trimmed = recent.length > 10 ? recent.sublist(recent.length - 10) : recent;

    final body = jsonEncode({
      'message': message,
      'history': trimmed
          .map((m) => {
                'role': m.isUser ? 'user' : 'model',
                'text': m.text,
              })
          .toList(),
      'context': ctx.toJson(),
    });

    try {
      final res = await http
          .post(
            Uri.parse(_endpoint),
            headers: {'Content-Type': 'application/json'},
            body: body,
          )
          .timeout(const Duration(seconds: 20));

      if (res.statusCode == 200) {
        final decoded = jsonDecode(res.body) as Map<String, dynamic>;
        final reply = (decoded['reply'] as String? ?? '').trim();
        if (reply.isEmpty) {
          throw const CoachException(CoachErrorType.server, 'Empty reply from coach.');
        }
        return reply;
      }

      if (res.statusCode == 429) {
        throw const CoachException(CoachErrorType.rateLimited, 'Rate limit exceeded');
      }
      if (res.statusCode == 503) {
        throw const CoachException(CoachErrorType.notConfigured, 'Coach not configured');
      }

      String errMsg = 'Server error (${res.statusCode})';
      try {
        final decoded = jsonDecode(res.body) as Map<String, dynamic>;
        if (decoded['error'] is String) errMsg = decoded['error'] as String;
      } catch (_) {}
      throw CoachException(CoachErrorType.server, errMsg);
    } on CoachException {
      rethrow;
    } on TimeoutException {
      throw const CoachException(CoachErrorType.network, 'Request timed out');
    } catch (_) {
      throw const CoachException(CoachErrorType.network, 'Network error');
    }
  }
}
