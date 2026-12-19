class ShieldApp {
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
  });

  bool get isOverLimit => usageMinutes >= dailyLimitMinutes || openCount >= maxOpens;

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
      };

  factory ShieldApp.fromJson(Map<String, dynamic> json) => ShieldApp(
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
        isHardLocked: json['isHardLocked'] as bool? ?? false,
        isProtected: json['isProtected'] as bool? ?? true,
      );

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
  }) {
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
      isHardLocked: isHardLocked ?? this.isHardLocked,
      isProtected: isProtected ?? this.isProtected,
    );
  }
}
