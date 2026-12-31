import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import '../models/habit.dart';
import 'family_service.dart';
import 'habit_storage_service.dart';
import 'sync_service.dart';

enum VoiceScreenTarget {
  habits,
  progress,
  focus,
  achievements,
  coach,
  screenTime,
  settings,
}

sealed class VoiceCommand {
  const VoiceCommand();
}

class OpenScreenCommand extends VoiceCommand {
  final VoiceScreenTarget target;
  const OpenScreenCommand(this.target);
}

class CompleteHabitCommand extends VoiceCommand {
  final Habit habit;
  const CompleteHabitCommand(this.habit);
}

class UnknownVoiceCommand extends VoiceCommand {
  final String transcript;
  const UnknownVoiceCommand(this.transcript);
}

class VoiceListenException implements Exception {
  final String code;
  final String message;
  const VoiceListenException(this.code, this.message);

  @override
  String toString() => message;
}

class VoiceLiveEvent {
  final String type; // 'ready', 'speaking', 'rms', 'partial', 'end'
  final String? text;
  final double rms;

  const VoiceLiveEvent({
    required this.type,
    this.text,
    this.rms = 0.0,
  });
}

class VoiceCommandService {
  VoiceCommandService._();

  static const MethodChannel _channel = MethodChannel('peakmomentum/voice');
  static bool _handlerBound = false;
  static void Function(VoiceLiveEvent event)? _activeListener;

  static void _ensureHandlerBound() {
    if (_handlerBound) return;
    _handlerBound = true;
    _channel.setMethodCallHandler((call) async {
      if (call.method == 'onVoiceEvent' && call.arguments is Map) {
        final map = Map<dynamic, dynamic>.from(call.arguments as Map);
        final type = map['type'] as String? ?? '';
        final text = map['text'] as String?;
        final rms = (map['value'] as num?)?.toDouble() ?? 0.0;
        _activeListener?.call(VoiceLiveEvent(type: type, text: text, rms: rms));
      }
    });
  }

  static bool get isSupported =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  /// Requests microphone permission only when called (on mic tap), then listens
  /// once for a spoken command using in-app SpeechRecognizer (no Google dialog).
  static Future<String> listenOnce({
    String localeTag = 'en-IN',
    void Function(VoiceLiveEvent event)? onEvent,
  }) async {
    if (!isSupported) {
      throw const VoiceListenException(
        'unsupported',
        'Voice commands are available on Android devices.',
      );
    }
    _ensureHandlerBound();
    _activeListener = onEvent;
    try {
      final result = await _channel.invokeMethod<String>(
        'listen',
        {'locale': localeTag},
      );
      return (result ?? '').trim();
    } on PlatformException catch (e) {
      switch (e.code) {
        case 'permission_denied':
          throw const VoiceListenException(
            'permission_denied',
            'Microphone permission is needed for voice commands.',
          );
        case 'unavailable':
          throw const VoiceListenException(
            'unavailable',
            'Speech recognition is not available on this device.',
          );
        case 'cancelled':
          throw const VoiceListenException('cancelled', 'Listening cancelled.');
        default:
          throw VoiceListenException(
            e.code,
            e.message ?? 'Could not capture voice input.',
          );
      }
    } finally {
      if (identical(_activeListener, onEvent)) {
        _activeListener = null;
      }
    }
  }

  static Future<void> stopListening() async {
    if (!isSupported) return;
    try {
      await _channel.invokeMethod('stop');
    } catch (_) {}
  }

  static Future<void> cancelListening() async {
    if (!isSupported) return;
    try {
      await _channel.invokeMethod('cancel');
    } catch (_) {}
  }

  static String localeTagFor(String languageCode) {
    switch (languageCode) {
      case 'hi':
        return 'hi-IN';
      case 'kn':
        return 'kn-IN';
      default:
        return 'en-IN';
    }
  }

  static final RegExp _punctuationRegex =
      RegExp(r'[^\p{L}\p{M}\p{N}\s]', unicode: true);

  static String _normalizeText(String input) => input
      .toLowerCase()
      .replaceAll(_punctuationRegex, ' ')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();

  /// Parses spoken text into an open-screen command or a complete-habit command.
  static VoiceCommand parseCommand(String rawTranscript, List<Habit> habits) {
    final text = _normalizeText(rawTranscript);
    if (text.isEmpty) return const UnknownVoiceCommand('');

    // 1. Complete habit commands (English + common Hindi / Kannada patterns)
    final completePattern = RegExp(
      r'^(?:mark|complete|finish|finished|done|check off|tick|i completed|i finished|completed)\s+(?:my\s+)?(.+?)(?:\s+as\s+done|\s+done|\s+complete|\s+completed)?$',
    );
    final match = completePattern.firstMatch(text);
    if (match != null) {
      final targetQuery = (match.group(1) ?? '').trim();
      final matched = _findBestHabitMatch(targetQuery, habits);
      if (matched != null) {
        return CompleteHabitCommand(matched);
      }
    }

    // Hindi / Kannada trailing completion keywords: "<habit> हो गया / पूरा / ಮುಗಿಯಿತು / ಪೂರ್ಣ"
    final localizedSuffix = RegExp(
      r'^(.+?)\s+(?:हो गया|हो गई|पूरा हुआ|पूरा|पूर्ण|done|ಮುಗಿಯಿತು|ಪೂರ್ಣ|ಪೂರ್ಣವಾಯಿತು)$',
    ).firstMatch(text);
    if (localizedSuffix != null) {
      final targetQuery = (localizedSuffix.group(1) ?? '').trim();
      final matched = _findBestHabitMatch(targetQuery, habits);
      if (matched != null) {
        return CompleteHabitCommand(matched);
      }
    }

    // 2. Open screen commands
    final screenMatch = _matchScreenTarget(text);
    if (screenMatch != null) {
      return OpenScreenCommand(screenMatch);
    }

    return UnknownVoiceCommand(rawTranscript.trim());
  }

  static VoiceScreenTarget? _matchScreenTarget(String text) {
    final hasNavVerb = RegExp(
      r'(open|go to|goto|show|switch to|navigate to|view|खोलो|खोलें|दिखाओ|ತೆರೆ|ತೋರಿಸು)',
    ).hasMatch(text);
    final strippedVerb = text
        .replaceAll(
          RegExp(r'\b(open|go to|goto|show|switch to|navigate to|view|my|the|page|tab)\b'),
          ' ',
        )
        .replaceAll(RegExp(r'(खोलो|खोलें|दिखाओ|ತೆರೆ|ತೋರಿಸು)'), ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();

    if (strippedVerb.contains('screen time') ||
        strippedVerb == 'usage' ||
        strippedVerb.contains('स्क्रीन टाइम') ||
        strippedVerb.contains('ಸ್ಕ್ರೀನ್ ಟೈಮ್')) {
      return VoiceScreenTarget.screenTime;
    }

    final clean = strippedVerb
        .replaceAll(RegExp(r'\bscreen\b'), ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();

    if (!hasNavVerb && clean.split(' ').length > 2) return null;

    if (clean.contains('setting') ||
        clean.contains('language') ||
        clean.contains('theme') ||
        clean.contains('सेटिंग') ||
        clean.contains('भाषा') ||
        clean.contains('ಸೆಟ್ಟಿಂಗ್') ||
        clean.contains('ಭಾಷೆ')) {
      return VoiceScreenTarget.settings;
    }
    if (clean.contains('achievement') ||
        clean.contains('badge') ||
        clean.contains('arena') ||
        clean.contains('legend') ||
        clean.contains('उपलब्ध') ||
        clean.contains('बैज') ||
        clean.contains('ಸಾಧನೆ') ||
        clean.contains('ಬ್ಯಾಡ್ಜ್')) {
      return VoiceScreenTarget.achievements;
    }
    if (clean.contains('progress') ||
        clean.contains('stat') ||
        clean.contains('heatmap') ||
        clean.contains('report') ||
        clean.contains('प्रगति') ||
        clean.contains('ಪ್ರಗತಿ')) {
      return VoiceScreenTarget.progress;
    }
    if (clean.contains('focus') ||
        clean.contains('timer') ||
        clean.contains('shield') ||
        clean.contains('फोकस') ||
        clean.contains('शील्ड') ||
        clean.contains('ಫೋಕಸ್') ||
        clean.contains('ಶೀಲ್ಡ್')) {
      return VoiceScreenTarget.focus;
    }
    if (clean.contains('coach') ||
        clean.contains('peak ai') ||
        clean == 'ai' ||
        clean == 'chat' ||
        clean.contains('कोच') ||
        clean.contains('ಕೋಚ್')) {
      return VoiceScreenTarget.coach;
    }
    if (clean.contains('habit') ||
        clean == 'home' ||
        clean == 'today' ||
        clean.contains('आदत') ||
        clean.contains('ಅಭ್ಯಾಸ')) {
      return VoiceScreenTarget.habits;
    }
    return null;
  }

  static Habit? _findBestHabitMatch(String query, List<Habit> habits) {
    if (query.isEmpty || habits.isEmpty) return null;
    final normQuery = _normalizeText(query);
    final queryTokens =
        normQuery.split(' ').where((t) => t.length >= 2).toSet();

    Habit? exact;
    for (final h in habits) {
      if (_normalizeText(h.name) == normQuery) {
        exact = h;
        break;
      }
    }
    if (exact != null) return exact;

    Habit? best;
    int bestScore = 0;
    for (final h in habits) {
      final name = _normalizeText(h.name);
      int score = 0;
      if (name.contains(normQuery) || normQuery.contains(name)) {
        score += 3;
      }
      final nameTokens = name.split(' ').where((t) => t.length >= 2).toSet();
      score += queryTokens.intersection(nameTokens).length;
      if (score > bestScore) {
        bestScore = score;
        best = h;
      }
    }
    return bestScore > 0 ? best : null;
  }

  /// Marks [habit] done in storage and triggers sync. Returns updated list.
  static Future<List<Habit>> completeHabit(Habit habit) async {
    final habits = await HabitStorageService.loadHabits();
    final updated = habits.map((h) {
      if (h.id == habit.id) {
        return h.copyWith(done: true, progress: h.target);
      }
      return h;
    }).toList();
    await SyncService.pushHabits(updated);
    FamilyService.instance.syncTodayForActiveLinks();
    return updated;
  }
}
