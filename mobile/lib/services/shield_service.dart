import 'dart:convert';
import 'dart:io' show Platform;
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/shield_app.dart';
import 'app_settings_service.dart';

class InstalledAppInfo {
  final String name;
  final String package;
  final String iconBase64;
  final Uint8List? iconBytes;

  const InstalledAppInfo({
    required this.name,
    required this.package,
    required this.iconBase64,
    this.iconBytes,
  });

  factory InstalledAppInfo.fromMap(Map<dynamic, dynamic> map) {
    final pkg = map['package']?.toString() ?? '';
    final iconStr = map['icon']?.toString() ?? '';
    return InstalledAppInfo(
      name: map['name']?.toString() ?? '',
      package: pkg,
      iconBase64: iconStr,
      iconBytes: ShieldService.instance.decodeIcon(iconStr, packageKey: pkg),
    );
  }
}

class ShieldService extends ChangeNotifier {
  static final ShieldService instance = ShieldService._();
  ShieldService._();

  static const MethodChannel _channel = MethodChannel('peakmomentum/shield');
  static const String _storageKey = 'pm_shield_apps';

  bool get isSupported => !kIsWeb && Platform.isAndroid;

  List<ShieldApp> _apps = [];
  List<InstalledAppInfo>? _cachedInstalledApps;
  final Map<String, Uint8List> _iconCache = {};
  bool _isShieldActive = false;
  int _blockedAttempts = 0;
  int _minutesSaved = 0;
  bool _syncingNativeBlocks = false;
  bool _channelHandlerBound = false;
  String? _pendingUnlockPackage;
  String? _pendingUnlockAppName;
  void Function(int tab)? _onOpenTabRequested;

  String? get pendingUnlockPackage => _pendingUnlockPackage;
  String? get pendingUnlockAppName => _pendingUnlockAppName;

  void bindNavigationHandler(void Function(int tab) onOpenTab) {
    _onOpenTabRequested = onOpenTab;
    if (isSupported && !_channelHandlerBound) {
      _channelHandlerBound = true;
      _channel.setMethodCallHandler((call) async {
        if (call.method == 'openTab') {
          final args = call.arguments;
          if (args is Map) {
            final tab = (args['tab'] as num?)?.toInt();
            final pkg = args['package']?.toString() ?? '';
            final name = args['appName']?.toString() ?? '';
            if (pkg.isNotEmpty) {
              _pendingUnlockPackage = pkg;
              _pendingUnlockAppName = name.isNotEmpty ? name : pkg;
              notifyListeners();
            }
            if (tab != null) {
              _onOpenTabRequested?.call(tab);
            }
          }
        }
      });
    }
  }

  Future<int?> consumePendingNavigation() async {
    if (!isSupported) return null;
    try {
      final raw = await _channel.invokeMethod<dynamic>('consumePendingNavigation');
      if (raw is Map) {
        final tab = (raw['tab'] as num?)?.toInt();
        final pkg = raw['package']?.toString() ?? '';
        final name = raw['appName']?.toString() ?? '';
        if (pkg.isNotEmpty) {
          _pendingUnlockPackage = pkg;
          _pendingUnlockAppName = name.isNotEmpty ? name : pkg;
          notifyListeners();
        }
        return tab;
      }
      return null;
    } catch (_) {
      return null;
    }
  }

  Future<bool> grantTaskUnlockForHabit(String habitId) async {
    final pkg = _pendingUnlockPackage;
    if (!isSupported || pkg == null || pkg.isEmpty || habitId.isEmpty) {
      return false;
    }
    try {
      final ok = await _channel.invokeMethod<bool>(
            'grantTaskUnlockForHabit',
            {'package': pkg, 'habitId': habitId},
          ) ??
          false;
      if (ok) {
        _pendingUnlockPackage = null;
        _pendingUnlockAppName = null;
        notifyListeners();
      }
      return ok;
    } catch (_) {
      return false;
    }
  }

  static const String _nativeSyncDateKey = 'pm_shield_native_sync_date';
  static const String _nativeSyncCountKey = 'pm_shield_native_sync_count';

  /// Computes the incremental number of newly recorded native blocks to add
  /// to Flutter's cumulative counter without double-counting across restarts,
  /// repeated refreshes, or midnight resets.
  @visibleForTesting
  static ({int delta, int nextBaseline}) computeNativeBlockDelta({
    required String? lastSyncedDate,
    required int lastSyncedCount,
    required String nativeDate,
    required int nativeCount,
  }) {
    if (nativeCount < 0) {
      return (delta: 0, nextBaseline: lastSyncedCount);
    }
    if (lastSyncedDate == nativeDate) {
      if (nativeCount > lastSyncedCount) {
        return (delta: nativeCount - lastSyncedCount, nextBaseline: nativeCount);
      }
      // If equal, nothing new. If native reset unexpectedly, re-baseline without
      // subtracting or double-counting.
      return (delta: 0, nextBaseline: nativeCount);
    }
    // New day (or first sync ever): every block recorded for nativeDate is new.
    return (delta: nativeCount, nextBaseline: nativeCount);
  }

  Uint8List? decodeIcon(String iconBase64, {String? packageKey}) {
    if (iconBase64.isEmpty) return null;
    final key = (packageKey != null && packageKey.isNotEmpty)
        ? packageKey
        : iconBase64;
    final cached = _iconCache[key];
    if (cached != null) return cached;
    try {
      final bytes = base64Decode(iconBase64);
      _iconCache[key] = bytes;
      return bytes;
    } catch (_) {
      return null;
    }
  }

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
        _apps = list
            .map((item) => ShieldApp.fromJson(item as Map<String, dynamic>))
            .toList();
      } catch (_) {
        _apps = [];
      }
    } else {
      _apps = isSupported ? [] : _defaultApps();
      if (_apps.isNotEmpty) await _save();
    }

    _isShieldActive = prefs.getBool('pm_shield_active') ?? false;
    _blockedAttempts = prefs.getInt('pm_shield_blocked') ?? 0;
    _minutesSaved = prefs.getInt('pm_shield_saved') ?? 0;

    if (isSupported) {
      await syncNativeConfig();
      await refreshUsageToday();
      if (_isShieldActive && await hasAllRequiredPermissions()) {
        await startShield();
      }
    }
    notifyListeners();
  }

  static List<ShieldApp> _defaultApps() {
    return [
      ShieldApp(
        id: 'com.instagram.android',
        name: 'Instagram',
        icon: '📸',
        category: 'Social',
        dailyLimitMinutes: 45,
        maxOpens: 8,
        delaySeconds: 10,
        sessionLimitMinutes: 5,
      ),
      ShieldApp(
        id: 'com.google.android.youtube',
        name: 'YouTube',
        icon: '▶️',
        category: 'Entertainment',
        dailyLimitMinutes: 60,
        maxOpens: 6,
        delaySeconds: 10,
        sessionLimitMinutes: 15,
      ),
    ];
  }

  Future<bool> hasUsageAccess() async {
    if (!isSupported) return false;
    try {
      return await _channel.invokeMethod<bool>('hasUsageAccess') ?? false;
    } catch (_) {
      return false;
    }
  }

  Future<bool> hasOverlayPermission() async {
    if (!isSupported) return false;
    try {
      return await _channel.invokeMethod<bool>('hasOverlayPermission') ?? false;
    } catch (_) {
      return false;
    }
  }

  Future<bool> hasNotificationPermission() async {
    if (!isSupported) return false;
    try {
      return await _channel.invokeMethod<bool>('hasNotificationPermission') ?? false;
    } catch (_) {
      return false;
    }
  }

  Future<bool> hasAccessibilityPermission() async {
    if (!isSupported) return false;
    try {
      return await _channel.invokeMethod<bool>('hasAccessibilityPermission') ?? false;
    } catch (_) {
      return false;
    }
  }

  Future<bool> isBatteryOptimizationIgnored() async {
    if (!isSupported) return false;
    try {
      return await _channel.invokeMethod<bool>('isBatteryOptimizationIgnored') ?? false;
    } catch (_) {
      return false;
    }
  }

  Future<bool> hasAllRequiredPermissions() async {
    if (!isSupported) return false;
    final usage = await hasUsageAccess();
    final overlay = await hasOverlayPermission();
    return usage && overlay;
  }

  Future<Map<String, dynamic>> getShieldDiagnostics() async {
    if (!isSupported) return const {};
    try {
      final raw = await _channel.invokeMethod<dynamic>('getShieldDiagnostics');
      if (raw is Map) {
        return _deepConvertMap(raw);
      }
      return const {};
    } catch (_) {
      return const {};
    }
  }

  Future<void> openUsageSettings() async {
    if (!isSupported) return;
    try {
      await _channel.invokeMethod('openUsageSettings');
    } catch (_) {}
  }

  Future<void> openOverlaySettings() async {
    if (!isSupported) return;
    try {
      await _channel.invokeMethod('openOverlaySettings');
    } catch (_) {}
  }

  Future<void> openNotificationSettings() async {
    if (!isSupported) return;
    try {
      await _channel.invokeMethod('openNotificationSettings');
    } catch (_) {}
  }

  Future<void> openAccessibilitySettings() async {
    if (!isSupported) return;
    try {
      await _channel.invokeMethod('openAccessibilitySettings');
    } catch (_) {}
  }

  Future<void> requestBatteryExemption() async {
    if (!isSupported) return;
    try {
      await _channel.invokeMethod('requestBatteryExemption');
    } catch (_) {}
  }

  Future<List<InstalledAppInfo>> getInstalledApps({bool forceRefresh = false}) async {
    if (!isSupported) return [];
    if (!forceRefresh && _cachedInstalledApps != null) {
      return _cachedInstalledApps!;
    }
    try {
      final raw = await _channel.invokeMethod<List<dynamic>>('getInstalledApps');
      if (raw == null) return [];
      final apps = raw
          .whereType<Map<dynamic, dynamic>>()
          .map(InstalledAppInfo.fromMap)
          .where((a) => a.package.isNotEmpty)
          .toList()
        ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
      _cachedInstalledApps = apps;
      return apps;
    } catch (_) {
      return _cachedInstalledApps ?? [];
    }
  }

  Future<void> setBlockedApps(List<String> packages) async {
    if (!isSupported) return;
    try {
      await _channel.invokeMethod('setBlockedApps', packages);
    } catch (_) {}
  }

  Future<void> setTimedBlocks(Map<String, int> blocks) async {
    if (!isSupported) return;
    try {
      await _channel.invokeMethod('setTimedBlocks', blocks);
    } catch (_) {}
  }

  Future<void> setLimits(Map<String, Map<String, dynamic>> limits) async {
    if (!isSupported) return;
    try {
      await _channel.invokeMethod('setLimits', limits);
    } catch (_) {}
  }

  Future<void> setParentLimitSources(Map<String, String> sources) async {
    if (!isSupported) return;
    try {
      await _channel.invokeMethod('setParentLimitSources', sources);
    } catch (_) {}
  }

  Future<void> setStudySchedules(List<Map<String, dynamic>> schedules) async {
    if (!isSupported) return;
    try {
      await _channel.invokeMethod('setStudySchedules', schedules);
    } catch (_) {}
  }

  Future<void> setShieldDefaults({
    required int delaySeconds,
    required int sessionMinutes,
  }) async {
    if (!isSupported) return;
    try {
      await _channel.invokeMethod('setShieldDefaults', {
        'delaySeconds': delaySeconds,
        'sessionMinutes': sessionMinutes,
      });
    } catch (_) {}
  }

  Future<void> setFocusGuardWindow(FocusGuardConfig config) async {
    if (!isSupported) return;
    try {
      await _channel.invokeMethod('setFocusGuardWindow', {
        'enabled': config.enabled,
        'start': config.start,
        'end': config.end,
      });
    } catch (_) {}
  }

  Future<Map<String, dynamic>> getUsageSummary([DateTime? date]) async {
    if (!isSupported) return const {};
    try {
      final millis = (date ?? DateTime.now()).millisecondsSinceEpoch;
      final raw = await _channel.invokeMethod<dynamic>('getUsageSummary', millis);
      if (raw is Map) {
        return _deepConvertMap(raw);
      }
      return const {};
    } catch (_) {
      return const {};
    }
  }

  static Map<String, dynamic> _deepConvertMap(Map<dynamic, dynamic> raw) {
    final out = <String, dynamic>{};
    raw.forEach((k, v) {
      final key = k.toString();
      if (v is Map) {
        out[key] = _deepConvertMap(v);
      } else if (v is List) {
        out[key] = v
            .map((e) => e is Map ? _deepConvertMap(e) : e)
            .toList();
      } else {
        out[key] = v;
      }
    });
    return out;
  }

  Future<void> startShield() async {
    if (!isSupported) return;
    try {
      await _channel.invokeMethod('startShield');
    } catch (_) {}
  }

  Future<void> stopShield() async {
    if (!isSupported) return;
    try {
      await _channel.invokeMethod('stopShield');
    } catch (_) {}
  }

  Future<Map<String, Map<String, int>>> getUsageToday() async {
    if (!isSupported) return {};
    try {
      final raw = await _channel.invokeMethod<Map<dynamic, dynamic>>('getUsageToday');
      if (raw == null) return {};
      final result = <String, Map<String, int>>{};
      raw.forEach((key, value) {
        if (key is String && value is Map) {
          result[key] = {
            'usageMinutes': (value['usageMinutes'] as num?)?.toInt() ?? 0,
            'usageSeconds': (value['usageSeconds'] as num?)?.toInt() ?? 0,
            'openCount': (value['openCount'] as num?)?.toInt() ?? 0,
          };
        }
      });
      return result;
    } catch (_) {
      return {};
    }
  }

  Future<void> syncNativeBlockedAttempts() async {
    if (!isSupported || _syncingNativeBlocks) return;
    _syncingNativeBlocks = true;
    try {
      final diag = await getShieldDiagnostics();
      final nativeCountRaw = diag['nativeBlockedAttempts'];
      if (nativeCountRaw is! num) return;
      final nativeCount = nativeCountRaw.toInt();

      final now = DateTime.now();
      final fallbackDate =
          '${now.year.toString().padLeft(4, '0')}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
      final rawDate = diag['nativeBlockedDate']?.toString() ?? '';
      final nativeDate = rawDate.isNotEmpty ? rawDate : fallbackDate;

      final prefs = await SharedPreferences.getInstance();
      final lastDate = prefs.getString(_nativeSyncDateKey);
      final lastCount = prefs.getInt(_nativeSyncCountKey) ?? 0;

      final result = computeNativeBlockDelta(
        lastSyncedDate: lastDate,
        lastSyncedCount: lastCount,
        nativeDate: nativeDate,
        nativeCount: nativeCount,
      );

      await prefs.setString(_nativeSyncDateKey, nativeDate);
      await prefs.setInt(_nativeSyncCountKey, result.nextBaseline);

      if (result.delta > 0) {
        _blockedAttempts += result.delta;
        _minutesSaved += result.delta * 5;
        await prefs.setInt('pm_shield_blocked', _blockedAttempts);
        await prefs.setInt('pm_shield_saved', _minutesSaved);
        notifyListeners();
      }
    } catch (_) {
      // Keep previous counters untouched if platform call fails.
    } finally {
      _syncingNativeBlocks = false;
    }
  }

  Future<void> refreshUsageToday() async {
    if (!isSupported) return;
    final usage = await getUsageToday();
    bool changed = false;
    for (final app in _apps) {
      final stats = usage[app.id];
      final mins = stats?['usageMinutes'] ?? 0;
      final opens = stats?['openCount'] ?? 0;
      if (app.usageMinutes != mins || app.openCount != opens) {
        app.usageMinutes = mins;
        app.openCount = opens;
        changed = true;
      }
    }
    if (changed) {
      await _save();
      notifyListeners();
    }
    await syncNativeBlockedAttempts();
  }

  Future<void> syncNativeConfig() async {
    if (!isSupported) return;
    final nowMs = DateTime.now().millisecondsSinceEpoch;
    var expiredAny = false;
    for (final app in _apps) {
      if (app.isHardLocked && app.blockedUntilMs > 0 && nowMs >= app.blockedUntilMs) {
        app.isHardLocked = false;
        app.blockMode = ShieldApp.modeThirtyMinutes;
        app.blockedUntilMs = 0;
        expiredAny = true;
      }
    }
    if (expiredAny) {
      await _save();
      notifyListeners();
    }
    final hardBlocked = _apps
        .where((a) => a.isProtected && a.isHardLocked)
        .map((a) => a.id)
        .toList();
    final timedBlocks = <String, int>{};
    final limits = <String, Map<String, dynamic>>{};
    for (final app in _apps.where((a) => a.isProtected)) {
      if (!app.isHardLocked && app.isTimedBlockActiveAt(nowMs)) {
        timedBlocks[app.id] = app.blockedUntilMs;
      }
      limits[app.id] = {
        'dailyMinutes': app.dailyLimitMinutes,
        'maxOpens': app.maxOpens,
        'delaySeconds': 0,
        'breathingEnabled': false,
      };
    }
    await setBlockedApps(hardBlocked);
    await setTimedBlocks(timedBlocks);
    await setLimits(limits);
    final settings = AppSettingsService.instance;
    await setShieldDefaults(
      delaySeconds: settings.defaultDelaySecs,
      sessionMinutes: settings.defaultSessionMins,
    );
    await setFocusGuardWindow(settings.focusGuardConfig);
  }

  Future<void> toggleShield(bool active) async {
    _isShieldActive = active;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('pm_shield_active', active);
    if (isSupported) {
      await syncNativeConfig();
      if (active) {
        await startShield();
      } else {
        await stopShield();
      }
    }
    notifyListeners();
  }

  Future<void> setProtectedApps(
    List<InstalledAppInfo> selected, {
    String blockMode = ShieldApp.modeThirtyMinutes,
    int? customMinutes,
  }) async {
    final existingById = {for (final a in _apps) a.id: a};
    final settings = AppSettingsService.instance;
    final nowMs = DateTime.now().millisecondsSinceEpoch;
    final isWholeDay = blockMode == ShieldApp.modeWholeDay;
    final isCustom = blockMode == ShieldApp.modeCustom &&
        customMinutes != null &&
        customMinutes > 0;
    final blockedUntil = ShieldApp.resolveBlockedUntilMs(
      blockMode,
      customMinutes: customMinutes,
      nowMs: nowMs,
    );
    _apps = selected.map((info) {
      final prev = existingById[info.package];
      if (prev != null) {
        return prev.copyWith(
          name: info.name,
          iconBase64: info.iconBase64,
          dailyLimitMinutes: isCustom ? customMinutes : prev.dailyLimitMinutes,
          delaySeconds: 0,
          isHardLocked: isWholeDay,
          blockMode: blockMode,
          blockedUntilMs: blockedUntil,
        );
      }
      return ShieldApp(
        id: info.package,
        name: info.name,
        icon: '📱',
        iconBase64: info.iconBase64,
        category: 'Android App',
        dailyLimitMinutes: isCustom ? customMinutes : 30,
        delaySeconds: 0,
        sessionLimitMinutes: settings.defaultSessionMins,
        isHardLocked: isWholeDay,
        blockMode: blockMode,
        blockedUntilMs: blockedUntil,
      );
    }).toList();

    await _save();
    await syncNativeConfig();
    await refreshUsageToday();
    notifyListeners();
  }

  Future<void> updateApp(ShieldApp app) async {
    final idx = _apps.indexWhere((a) => a.id == app.id);
    if (idx != -1) {
      _apps[idx] = app;
      await _save();
      await syncNativeConfig();
      notifyListeners();
    }
  }

  Future<void> addApp(ShieldApp app) async {
    if (_apps.any((a) => a.id == app.id)) return;
    _apps.add(app);
    await _save();
    await syncNativeConfig();
    notifyListeners();
  }

  Future<void> removeApp(String id) async {
    _apps.removeWhere((a) => a.id == id);
    await _save();
    await syncNativeConfig();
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
