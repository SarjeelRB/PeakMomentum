class ShieldApp {
  static const String modeThirtyMinutes = '30m';
  static const String modeWholeDay = 'whole_day';
  static const String modeCustom = 'custom';
  static const int thirtyMinutesMs = 30 * 60 * 1000;

  static int resolveBlockedUntilMs(
    String blockMode, {
    int? customMinutes,
    int? nowMs,
  }) {
    final base = nowMs ?? DateTime.now().millisecondsSinceEpoch;
    if (blockMode == modeWholeDay) {
      final now = DateTime.fromMillisecondsSinceEpoch(base);
      // Expires at 12:01 AM the next day (local time).
      return DateTime(now.year, now.month, now.day + 1, 0, 1)
          .millisecondsSinceEpoch;
    }
    if (blockMode == modeCustom && customMinutes != null && customMinutes > 0) {
      return base + customMinutes * 60 * 1000;
    }
    return base + thirtyMinutesMs;
  }

  final String id;
  final String name;
  final String icon; // emoji or icon name
  final String iconBase64;
  final String category;
  int usageMinutes;
  int dailyLimitMinutes;
  int openCount;
  int maxOpens;
  int delaySeconds;
  int sessionLimitMinutes;
  bool isHardLocked;
  bool isProtected;
  String blockMode;
  int blockedUntilMs;

  ShieldApp({
    required this.id,
    required this.name,
    required this.icon,
    this.iconBase64 = '',
    this.category = 'Social',
    this.usageMinutes = 0,
    this.dailyLimitMinutes = 30,
    this.openCount = 0,
    this.maxOpens = 5,
    this.delaySeconds = 10,
    this.sessionLimitMinutes = 5,
    this.isHardLocked = false,
    this.isProtected = true,
    String? blockMode,
    this.blockedUntilMs = 0,
  }) : blockMode = blockMode ?? (isHardLocked ? modeWholeDay : modeThirtyMinutes);

  bool isTimedBlockActiveAt([int? nowMs]) =>
      blockedUntilMs > (nowMs ?? DateTime.now().millisecondsSinceEpoch);

  bool get isTimedBlockActive => isTimedBlockActiveAt();

  int remainingTimedBlockMinutes([int? nowMs]) {
    final diff = blockedUntilMs - (nowMs ?? DateTime.now().millisecondsSinceEpoch);
    if (diff <= 0) return 0;
    return (diff / 60000).ceil();
  }

  bool get isStrictBlocked => isHardLocked || isTimedBlockActive;

  bool get isOverLimit => usageMinutes >= dailyLimitMinutes || openCount > maxOpens;

  double get usagePercent {
    if (dailyLimitMinutes <= 0) return 0.0;
    return (usageMinutes / dailyLimitMinutes).clamp(0.0, 1.0);
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'icon': icon,
        'iconBase64': iconBase64,
        'category': category,
        'usageMinutes': usageMinutes,
        'dailyLimitMinutes': dailyLimitMinutes,
        'openCount': openCount,
        'maxOpens': maxOpens,
        'delaySeconds': delaySeconds,
        'sessionLimitMinutes': sessionLimitMinutes,
        'isHardLocked': isHardLocked,
        'isProtected': isProtected,
        'blockMode': blockMode,
        'blockedUntilMs': blockedUntilMs,
      };

  factory ShieldApp.fromJson(Map<String, dynamic> json) {
    final hardLocked = json['isHardLocked'] as bool? ?? false;
    return ShieldApp(
      id: json['id'] as String,
      name: json['name'] as String,
      icon: json['icon'] as String? ?? '📱',
      iconBase64: json['iconBase64'] as String? ?? '',
      category: json['category'] as String? ?? 'Social',
      usageMinutes: (json['usageMinutes'] as num?)?.toInt() ?? 0,
      dailyLimitMinutes: (json['dailyLimitMinutes'] as num?)?.toInt() ?? 30,
      openCount: (json['openCount'] as num?)?.toInt() ?? 0,
      maxOpens: (json['maxOpens'] as num?)?.toInt() ?? 5,
      delaySeconds: (json['delaySeconds'] as num?)?.toInt() ?? 10,
      sessionLimitMinutes: (json['sessionLimitMinutes'] as num?)?.toInt() ?? 5,
      isHardLocked: hardLocked,
      isProtected: json['isProtected'] as bool? ?? true,
      blockMode: json['blockMode'] as String? ??
          (hardLocked ? modeWholeDay : modeThirtyMinutes),
      blockedUntilMs: (json['blockedUntilMs'] as num?)?.toInt() ?? 0,
    );
  }

  ShieldApp copyWith({
    String? name,
    String? iconBase64,
    int? usageMinutes,
    int? dailyLimitMinutes,
    int? openCount,
    int? maxOpens,
    int? delaySeconds,
    int? sessionLimitMinutes,
    bool? isHardLocked,
    bool? isProtected,
    String? blockMode,
    int? blockedUntilMs,
  }) {
    final nextHard = isHardLocked ?? this.isHardLocked;
    return ShieldApp(
      id: id,
      name: name ?? this.name,
      icon: icon,
      iconBase64: iconBase64 ?? this.iconBase64,
      category: category,
      usageMinutes: usageMinutes ?? this.usageMinutes,
      dailyLimitMinutes: dailyLimitMinutes ?? this.dailyLimitMinutes,
      openCount: openCount ?? this.openCount,
      maxOpens: maxOpens ?? this.maxOpens,
      delaySeconds: delaySeconds ?? this.delaySeconds,
      sessionLimitMinutes: sessionLimitMinutes ?? this.sessionLimitMinutes,
      isHardLocked: nextHard,
      isProtected: isProtected ?? this.isProtected,
      blockMode: blockMode ?? this.blockMode,
      blockedUntilMs: blockedUntilMs ?? this.blockedUntilMs,
    );
  }
}
