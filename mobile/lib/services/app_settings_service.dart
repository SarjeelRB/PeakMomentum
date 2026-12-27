import 'dart:io' show Platform;
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

class FocusGuardConfig {
  final bool enabled;
  final String start; // HH:mm
  final String end; // HH:mm

  const FocusGuardConfig({
    required this.enabled,
    required this.start,
    required this.end,
  });
}

class AppSettingsService extends ChangeNotifier {
  AppSettingsService._();
  static final AppSettingsService instance = AppSettingsService._();

  static const MethodChannel _securityChannel =
      MethodChannel('peakmomentum/security');

  static const String _hapticsKey = 'pm_haptics_enabled';
  static const String _biometricKey = 'pm_biometric_lock_enabled';
  static const String _focusGuardKey = 'pm_focus_guard_window';
  static const String _defaultDelayKey = 'pm_default_delay_secs';
  static const String _defaultSessionKey = 'pm_default_session_mins';

  static const List<String> focusGuardWindows = [
    'Off',
    '9:00 AM – 12:00 PM',
    '5:00 PM – 8:00 PM',
    '8:00 PM – 11:00 PM',
  ];

  bool _hapticsEnabled = true;
  bool _biometricLockEnabled = false;
  String _focusGuardWindow = '5:00 PM – 8:00 PM';
  int _defaultDelaySecs = 10;
  int _defaultSessionMins = 5;

  bool get hapticsEnabled => _hapticsEnabled;
  bool get biometricLockEnabled => _biometricLockEnabled;
  String get focusGuardWindow => _focusGuardWindow;
  int get defaultDelaySecs => _defaultDelaySecs;
  int get defaultSessionMins => _defaultSessionMins;
  bool get isBiometricPlatformSupported => !kIsWeb && Platform.isAndroid;

  static FocusGuardConfig parseFocusGuardWindow(String window) {
    switch (window) {
      case '9:00 AM – 12:00 PM':
        return const FocusGuardConfig(
          enabled: true,
          start: '09:00',
          end: '12:00',
        );
      case '5:00 PM – 8:00 PM':
        return const FocusGuardConfig(
          enabled: true,
          start: '17:00',
          end: '20:00',
        );
      case '8:00 PM – 11:00 PM':
        return const FocusGuardConfig(
          enabled: true,
          start: '20:00',
          end: '23:00',
        );
      default:
        return const FocusGuardConfig(
          enabled: false,
          start: '17:00',
          end: '20:00',
        );
    }
  }

  FocusGuardConfig get focusGuardConfig =>
      parseFocusGuardWindow(_focusGuardWindow);

  Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    _hapticsEnabled = prefs.getBool(_hapticsKey) ?? true;
    _biometricLockEnabled = prefs.getBool(_biometricKey) ?? false;
    final savedWindow = prefs.getString(_focusGuardKey);
    if (savedWindow != null && focusGuardWindows.contains(savedWindow)) {
      _focusGuardWindow = savedWindow;
    }
    _defaultDelaySecs =
        (prefs.getInt(_defaultDelayKey) ?? 10).clamp(5, 120);
    _defaultSessionMins =
        (prefs.getInt(_defaultSessionKey) ?? 5).clamp(1, 60);
    notifyListeners();
  }

  Future<void> setHapticsEnabled(bool enabled) async {
    _hapticsEnabled = enabled;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_hapticsKey, enabled);
    if (enabled) lightImpact();
    notifyListeners();
  }

  void lightImpact() {
    if (!_hapticsEnabled) return;
    try {
      HapticFeedback.lightImpact();
    } catch (_) {}
  }

  void heavyImpact() {
    if (!_hapticsEnabled) return;
    try {
      HapticFeedback.heavyImpact();
    } catch (_) {}
  }

  void selectionClick() {
    if (!_hapticsEnabled) return;
    try {
      HapticFeedback.selectionClick();
    } catch (_) {}
  }

  Future<void> setDefaultDelaySecs(int seconds) async {
    _defaultDelaySecs = seconds.clamp(5, 120);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_defaultDelayKey, _defaultDelaySecs);
    notifyListeners();
  }

  Future<void> setDefaultSessionMins(int minutes) async {
    _defaultSessionMins = minutes.clamp(1, 60);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_defaultSessionKey, _defaultSessionMins);
    notifyListeners();
  }

  Future<void> setFocusGuardWindow(String window) async {
    final resolved = focusGuardWindows.contains(window)
        ? window
        : focusGuardWindows.first;
    _focusGuardWindow = resolved;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_focusGuardKey, resolved);
    notifyListeners();
  }

  Future<void> setBiometricLockEnabled(bool enabled) async {
    _biometricLockEnabled = enabled;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_biometricKey, enabled);
    notifyListeners();
  }

  Future<bool> canAuthenticate() async {
    if (!isBiometricPlatformSupported) return false;
    try {
      return await _securityChannel.invokeMethod<bool>('canAuthenticate') ??
          false;
    } catch (_) {
      return false;
    }
  }

  Future<bool> authenticate({
    String reason = 'Unlock PeakMomentum',
  }) async {
    if (!isBiometricPlatformSupported) return true;
    try {
      return await _securityChannel.invokeMethod<bool>(
            'authenticate',
            {'reason': reason},
          ) ??
          false;
    } catch (_) {
      return false;
    }
  }
}
