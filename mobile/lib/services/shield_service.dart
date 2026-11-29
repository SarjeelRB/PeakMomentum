import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/shield_app.dart';

class ShieldService extends ChangeNotifier {
  static final ShieldService instance = ShieldService._();
  ShieldService._();

  static const String _storageKey = 'pm_shield_apps';

  List<ShieldApp> _apps = [];
  bool _isShieldActive = true;
  int _blockedAttempts = 18;
  int _minutesSaved = 45;

  List<ShieldApp> get apps => _apps;
  bool get isShieldActive => _isShieldActive;
  int get blockedAttempts => _blockedAttempts;
  int get minutesSaved => _minutesSaved;

  Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_storageKey);
    if (raw != null) {
      try {
        final List<dynamic> list = jsonDecode(raw);
        _apps = list.map((item) => ShieldApp.fromJson(item as Map<String, dynamic>)).toList();
      } catch (_) {
        _apps = _defaultApps();
      }
    } else {
      _apps = _defaultApps();
      await _save();
    }

    _isShieldActive = prefs.getBool('pm_shield_active') ?? true;
    _blockedAttempts = prefs.getInt('pm_shield_blocked') ?? 18;
    _minutesSaved = prefs.getInt('pm_shield_saved') ?? 45;
    notifyListeners();
  }

  static List<ShieldApp> _defaultApps() {
    return [
      ShieldApp(
        id: 'instagram',
        name: 'Instagram',
        icon: '📸',
        category: 'Social',
        usageMinutes: 32,
        dailyLimitMinutes: 45,
        openCount: 6,
        maxOpens: 8,
        delaySeconds: 10,
        sessionLimitMinutes: 5,
      ),
      ShieldApp(
        id: 'youtube',
        name: 'YouTube',
        icon: '▶️',
        category: 'Entertainment',
        usageMinutes: 54,
        dailyLimitMinutes: 60,
        openCount: 5,
        maxOpens: 6,
        delaySeconds: 10,
        sessionLimitMinutes: 15,
      ),
      ShieldApp(
        id: 'x_twitter',
        name: 'X (Twitter)',
        icon: '🐦',
        category: 'News & Social',
        usageMinutes: 12,
        dailyLimitMinutes: 30,
        openCount: 3,
        maxOpens: 5,
        delaySeconds: 10,
        sessionLimitMinutes: 5,
      ),
      ShieldApp(
        id: 'tiktok',
        name: 'TikTok',
        icon: '🎵',
        category: 'Short Video',
        usageMinutes: 38,
        dailyLimitMinutes: 20,
        openCount: 9,
        maxOpens: 4,
        delaySeconds: 15,
        sessionLimitMinutes: 5,
        isHardLocked: false,
      ),
    ];
  }

  Future<void> toggleShield(bool active) async {
    _isShieldActive = active;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('pm_shield_active', active);
    notifyListeners();
  }

  Future<void> updateApp(ShieldApp app) async {
    final idx = _apps.indexWhere((a) => a.id == app.id);
    if (idx != -1) {
      _apps[idx] = app;
      await _save();
      notifyListeners();
    }
  }

  Future<void> addApp(ShieldApp app) async {
    _apps.add(app);
    await _save();
    notifyListeners();
  }

  Future<void> removeApp(String id) async {
    _apps.removeWhere((a) => a.id == id);
    await _save();
    notifyListeners();
  }

  Future<void> recordBlockEvent() async {
    _blockedAttempts += 1;
    _minutesSaved += 5;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('pm_shield_blocked', _blockedAttempts);
    await prefs.setInt('pm_shield_saved', _minutesSaved);
    notifyListeners();
  }

  Future<void> _save() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = jsonEncode(_apps.map((a) => a.toJson()).toList());
    await prefs.setString(_storageKey, raw);
  }
}
