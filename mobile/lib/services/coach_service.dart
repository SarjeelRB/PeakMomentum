import 'dart:async';
import 'dart:convert';
import 'package:firebase_auth/firebase_auth.dart';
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

enum CoachErrorType { network, rateLimited, notConfigured, auth, server }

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
      case CoachErrorType.auth:
        return message.isNotEmpty
            ? message
            : 'Please sign in to chat with Peak Coach.';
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
  static const Duration coldStartTimeout = Duration(seconds: 90);
  static const Duration warmTimeout = Duration(seconds: 30);
  static const Duration _idleResetWindow = Duration(minutes: 10);
  static DateTime? _lastSuccessAt;

  static String get _endpoint {
    final base = kIsWeb ? Uri.base.origin : AppConfig.serverUrl;
    return '$base/api/coach';
  }

  /// Uses a 90-second timeout for the first reply (or after 10 min idle) so
  /// free-tier hosts like Render have time to wake up from cold start.
  static Duration timeoutForRequest({DateTime? now, DateTime? lastSuccessAt}) {
    final last = lastSuccessAt ?? _lastSuccessAt;
    if (last == null) return coldStartTimeout;
    final ref = now ?? DateTime.now();
    return ref.difference(last) > _idleResetWindow
        ? coldStartTimeout
        : warmTimeout;
  }

  static Future<String> _getIdToken({bool forceRefresh = false}) async {
    User? user;
    try {
      user = FirebaseAuth.instance.currentUser;
    } catch (_) {
      throw const CoachException(
        CoachErrorType.auth,
        'Please sign in to chat with Peak Coach.',
      );
    }
    if (user == null) {
      throw const CoachException(
        CoachErrorType.auth,
        'Please sign in to chat with Peak Coach.',
      );
    }
    String? token;
    try {
      token = await user.getIdToken(forceRefresh);
    } on FirebaseAuthException catch (e) {
      if (e.code == 'network-request-failed') {
        throw const CoachException(CoachErrorType.network, 'Network error');
      }
      throw const CoachException(
        CoachErrorType.auth,
        'Please sign in again to chat with Peak Coach.',
      );
    } catch (_) {
      throw const CoachException(CoachErrorType.network, 'Network error');
    }
    if (token == null || token.isEmpty) {
      throw const CoachException(
        CoachErrorType.auth,
        'Please sign in again to chat with Peak Coach.',
      );
    }
    return token;
  }

  static Future<bool?> checkStatus() async {
    try {
      final res = await http
          .get(Uri.parse('$_endpoint/status'))
          .timeout(const Duration(seconds: 10));
      if (res.statusCode == 200) {
        _lastSuccessAt = DateTime.now();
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

    final timeout = timeoutForRequest();

    for (int attempt = 0; attempt < 2; attempt++) {
      final token = await _getIdToken(forceRefresh: attempt == 1);
      try {
        final res = await http
            .post(
              Uri.parse(_endpoint),
              headers: {
                'Content-Type': 'application/json',
                'Authorization': 'Bearer $token',
              },
              body: body,
            )
            .timeout(timeout);

        if (res.statusCode == 200) {
          _lastSuccessAt = DateTime.now();
          final decoded = jsonDecode(res.body) as Map<String, dynamic>;
          final reply = (decoded['reply'] as String? ?? '').trim();
          if (reply.isEmpty) {
            throw const CoachException(CoachErrorType.server, 'Empty reply from coach.');
          }
          return reply;
        }

        if (res.statusCode == 401) {
          if (attempt == 0) continue; // Refresh expired token once and retry
          throw const CoachException(
            CoachErrorType.auth,
            'Please sign in again to chat with Peak Coach.',
          );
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

    throw const CoachException(
      CoachErrorType.auth,
      'Please sign in again to chat with Peak Coach.',
    );
  }

  /// Generates a real-data on-device daily brief when the Gemini backend is
  /// unreachable or not deployed yet. Does not fabricate cloud AI responses.
  static String buildLocalDailyBrief(CoachContext ctx) {
    final hour = ctx.hourOfDay;
    final greeting = hour < 12
        ? 'Good morning.'
        : hour < 17
            ? 'Good afternoon.'
            : hour < 21
                ? 'Good evening.'
                : 'Late-night check-in.';

    final streakPart = ctx.streak > 0
        ? "You're on a ${ctx.streak}-day streak"
        : 'Today is a fresh start';

    final remaining = (ctx.habitsTotal - ctx.habitsDone).clamp(0, ctx.habitsTotal);
    String progressPart;
    if (ctx.habitsTotal == 0) {
      progressPart = 'add your first habit to build momentum.';
    } else if (remaining == 0) {
      progressPart =
          'all ${ctx.habitsTotal} habits are done today — keep the win!';
    } else if (ctx.habitsDone == 0) {
      progressPart = '$remaining habits waiting — start with the easiest one.';
    } else {
      progressPart =
          '${ctx.habitsDone}/${ctx.habitsTotal} habits done — $remaining left to lock in today.';
    }

    final extras = <String>[];
    if (ctx.focusMinsToday > 0) {
      extras.add('${ctx.focusMinsToday}m focused');
    }
    if (ctx.blockedAttempts > 0) {
      extras.add(
        '${ctx.blockedAttempts} distraction${ctx.blockedAttempts == 1 ? '' : 's'} blocked',
      );
    }

    final extraText = extras.isEmpty ? '' : ' (${extras.join(', ')}).';
    return '$greeting $streakPart — $progressPart$extraText';
  }

  /// Generates a real-data on-device weekly review when the Gemini backend is
  /// unreachable or not deployed yet.
  static String buildLocalWeeklyReview({
    required String dateRangeLabel,
    required int streak,
    required int avgCompletionPct,
    required int completedTargets,
    required int totalTargets,
    required int focusMinutes,
    required int blockedAttempts,
  }) {
    final tone = avgCompletionPct >= 80
        ? 'Strong consistency'
        : avgCompletionPct >= 50
            ? 'Solid progress'
            : 'Building momentum';

    final targetText = totalTargets > 0
        ? '$completedTargets/$totalTargets targets completed'
        : 'no habit targets logged yet';

    final focusHours = focusMinutes ~/ 60;
    final focusRem = focusMinutes % 60;
    final focusText = focusMinutes == 0
        ? '0m of focus time'
        : focusHours > 0
            ? '${focusHours}h ${focusRem}m focused'
            : '${focusMinutes}m focused';

    final shieldText = blockedAttempts > 0
        ? ' Shield blocked $blockedAttempts distraction attempt${blockedAttempts == 1 ? '' : 's'}.'
        : '';

    final nextStep = avgCompletionPct >= 80
        ? 'Keep your rhythm steady and protect your morning routine next week.'
        : 'Pick one easy win each morning to lift completion above ${(avgCompletionPct + 15).clamp(20, 95)}%.';

    return '$tone for $dateRangeLabel: $avgCompletionPct% avg completion with $targetText, '
        '${streak}d streak, and $focusText.$shieldText $nextStep';
  }
}
