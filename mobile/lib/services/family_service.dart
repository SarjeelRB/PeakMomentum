import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class FamilyMessage {
  final String id;
  final String sender;
  final String text;
  final String timestamp;

  FamilyMessage({
    required this.id,
    required this.sender,
    required this.text,
    required this.timestamp,
  });

  factory FamilyMessage.fromJson(Map<String, dynamic> json) => FamilyMessage(
        id: json['id']?.toString() ?? '',
        sender: json['sender'] as String? ?? 'Parent',
        text: json['text'] as String? ?? '',
        timestamp: json['timestamp'] as String? ?? 'Just now',
      );
}

class ChildSnapshot {
  final String code;
  final String childName;
  final int streak;
  final int score;
  final int focusMins;
  final int habitsDone;
  final int totalHabits;
  final int blockedAttempts;
  final List<FamilyMessage> messages;

  ChildSnapshot({
    required this.code,
    required this.childName,
    required this.streak,
    required this.score,
    required this.focusMins,
    required this.habitsDone,
    required this.totalHabits,
    required this.blockedAttempts,
    this.messages = const [],
  });

  factory ChildSnapshot.fromJson(Map<String, dynamic> json) {
    var rawMsgs = json['messages'];
    List<FamilyMessage> msgs = [];
    if (rawMsgs is List) {
      msgs = rawMsgs.map((m) => FamilyMessage.fromJson(m as Map<String, dynamic>)).toList();
    }
    return ChildSnapshot(
      code: json['code'] as String? ?? '',
      childName: json['childName'] as String? ?? 'Child',
      streak: (json['streak'] as num?)?.toInt() ?? 0,
      score: (json['score'] as num?)?.toInt() ?? 0,
      focusMins: (json['focusMins'] as num?)?.toInt() ?? 0,
      habitsDone: (json['habitsDone'] as num?)?.toInt() ?? 0,
      totalHabits: (json['totalHabits'] as num?)?.toInt() ?? 0,
      blockedAttempts: (json['blockedAttempts'] as num?)?.toInt() ?? 0,
      messages: msgs,
    );
  }
}

class FamilyService extends ChangeNotifier {
  static final FamilyService instance = FamilyService._();
  FamilyService._();

  static const String _familyCodeKey = 'pm_family_link_code';
  static String get _serverUrl => kIsWeb
      ? '${Uri.base.origin}/api/family'
      : 'http://10.11.126.87:8080/api/family';

  String _myCode = 'PEAK-88';
  List<FamilyMessage> _incomingKudos = [];
  ChildSnapshot? _pairedChild;
  bool _isLoading = false;

  String get myCode => _myCode;
  List<FamilyMessage> get incomingKudos => _incomingKudos;
  ChildSnapshot? get pairedChild => _pairedChild;
  bool get isLoading => _isLoading;

  Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    _myCode = prefs.getString(_familyCodeKey) ?? 'PEAK-88';
    await checkIncomingKudos();
    notifyListeners();
  }

  Future<void> setFamilyCode(String code) async {
    _myCode = code.toUpperCase().trim();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_familyCodeKey, _myCode);
    notifyListeners();
  }

  /// Syncs child progress to the Family Link server
  Future<bool> syncChildProgress({
    required String childName,
    required int streak,
    required int score,
    required int focusMins,
    required int habitsDone,
    required int totalHabits,
    required int blockedAttempts,
  }) async {
    try {
      final body = jsonEncode({
        'code': _myCode,
        'childName': childName,
        'streak': streak,
        'score': score,
        'focusMins': focusMins,
        'habitsDone': habitsDone,
        'totalHabits': totalHabits,
        'blockedAttempts': blockedAttempts,
      });

      final res = await http.post(
        Uri.parse('$_serverUrl/sync'),
        headers: {'Content-Type': 'application/json'},
        body: body,
      ).timeout(const Duration(seconds: 4));

      return res.statusCode == 200;
    } catch (_) {
      return false;
    }
  }

  /// Checks for any encouragement notes or high-fives from parents
  Future<void> checkIncomingKudos() async {
    try {
      final res = await http
          .get(Uri.parse('$_serverUrl/encourage?code=$_myCode'))
          .timeout(const Duration(seconds: 3));

      if (res.statusCode == 200) {
        final List<dynamic> list = jsonDecode(res.body);
        _incomingKudos = list.map((m) => FamilyMessage.fromJson(m as Map<String, dynamic>)).toList();
        notifyListeners();
      }
    } catch (_) {}
  }

  /// Parent connects to a child's family code
  Future<bool> connectToChild(String code) async {
    _isLoading = true;
    notifyListeners();
    try {
      final clean = code.toUpperCase().trim();
      final res = await http
          .get(Uri.parse('$_serverUrl?code=$clean'))
          .timeout(const Duration(seconds: 4));

      if (res.statusCode == 200) {
        final Map<String, dynamic> data = jsonDecode(res.body);
        if (data.containsKey('error') || data['found'] == false) {
          _isLoading = false;
          notifyListeners();
          return false;
        }
        _pairedChild = ChildSnapshot.fromJson(data);
        _isLoading = false;
        notifyListeners();
        return true;
      }
    } catch (_) {}
    _isLoading = false;
    notifyListeners();
    return false;
  }

  /// Parent sends High-Five / Encouragement to child
  Future<bool> sendEncouragement({
    required String code,
    required String message,
    required String sender,
  }) async {
    try {
      final body = jsonEncode({
        'code': code.toUpperCase().trim(),
        'message': message,
        'sender': sender,
      });

      final res = await http.post(
        Uri.parse('$_serverUrl/encourage'),
        headers: {'Content-Type': 'application/json'},
        body: body,
      ).timeout(const Duration(seconds: 4));

      if (res.statusCode == 200) {
        // Refresh local child state
        await connectToChild(code);
        return true;
      }
    } catch (_) {}
    return false;
  }
}
