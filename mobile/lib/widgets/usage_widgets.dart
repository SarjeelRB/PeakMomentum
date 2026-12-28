import 'dart:typed_data';
import 'package:flutter/material.dart';
import '../l10n/app_localizations.dart';
import '../services/theme_service.dart';

/// Formats a duration in minutes to match child_detail_screen style (e.g. "45m", "2h", "1h 15m").
String formatScreenTimeMinutes(int mins) {
  final safe = mins < 0 ? 0 : mins;
  if (safe < 60) return '${safe}m';
  final h = safe ~/ 60;
  final m = safe % 60;
  return m == 0 ? '${h}h' : '${h}h ${m}m';
}

/// Returns a local YYYY-MM-DD key for [date].
String formatUsageDateKey(DateTime date) {
  final y = date.year.toString().padLeft(4, '0');
  final m = date.month.toString().padLeft(2, '0');
  final d = date.day.toString().padLeft(2, '0');
  return '$y-$m-$d';
}

/// Returns local midnight for [date].
DateTime startOfUsageDay(DateTime date) =>
    DateTime(date.year, date.month, date.day);

/// Returns the 7 calendar days ending at [anchor], oldest first.
List<DateTime> buildLast7DaysSlots(DateTime anchor) {
  final end = startOfUsageDay(anchor);
  return List.generate(7, (i) => end.subtract(Duration(days: 6 - i)));
}

/// Human-friendly label for a day slot (e.g. "Today", "Yesterday", "Thu, Dec 24").
String formatUsageDayLabel(DateTime date, {DateTime? now}) {
  final ref = startOfUsageDay(now ?? DateTime.now());
  final target = startOfUsageDay(date);
  final diffDays = ref.difference(target).inDays;
  if (diffDays == 0) return 'Today';
  if (diffDays == 1) return 'Yesterday';
  const weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
  const months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];
  return '${weekdays[target.weekday - 1]}, ${months[target.month - 1]} ${target.day}';
}

/// On-device usage entry parsed from ShieldService.getUsageSummary().
class LocalAppUsage {
  final String package;
  final String label;
  final int minutes;
  final int opens;
  final String category;

  const LocalAppUsage({
    required this.package,
    required this.label,
    required this.minutes,
    this.opens = 0,
    this.category = 'other',
  });

  factory LocalAppUsage.fromMap(Map<String, dynamic> map) {
    final pkg = map['package']?.toString() ?? '';
    final rawLabel = map['label']?.toString() ?? '';
    return LocalAppUsage(
      package: pkg,
      label: rawLabel.isNotEmpty ? rawLabel : (pkg.isNotEmpty ? pkg : 'App'),
      minutes: (map['minutes'] as num?)?.toInt() ?? 0,
      opens: (map['opens'] as num?)?.toInt() ?? 0,
      category: map['category']?.toString() ?? 'other',
    );
  }
}

/// Sorts apps by minutes descending, then opens descending, then label ascending.
List<LocalAppUsage> sortAppsByUsage(Iterable<LocalAppUsage> apps) {
  final list = apps.toList();
  list.sort((a, b) {
    final byMins = b.minutes.compareTo(a.minutes);
    if (byMins != 0) return byMins;
    final byOpens = b.opens.compareTo(a.opens);
    if (byOpens != 0) return byOpens;
    return a.label.toLowerCase().compareTo(b.label.toLowerCase());
  });
  return list;
}

/// On-device daily usage summary parsed from ShieldService.getUsageSummary().
class LocalUsageSummary {
  final String dateKey;
  final int totalScreenMinutes;
  final int pickups;
  final List<int> hourly;
  final int lateNightMinutes;
  final Map<String, int> categories;
  final List<LocalAppUsage> apps;

  const LocalUsageSummary({
    required this.dateKey,
    this.totalScreenMinutes = 0,
    this.pickups = 0,
    this.hourly = const [],
    this.lateNightMinutes = 0,
    this.categories = const {},
    this.apps = const [],
  });

  factory LocalUsageSummary.empty(String dateKey) =>
      LocalUsageSummary(dateKey: dateKey, hourly: List.filled(24, 0));

  factory LocalUsageSummary.fromMap(
    Map<String, dynamic> map, {
    required String dateKey,
  }) {
    if (map.isEmpty) return LocalUsageSummary.empty(dateKey);

    final rawHourly = map['hourly'];
    final hourly = List<int>.generate(24, (i) {
      if (rawHourly is List && i < rawHourly.length) {
        return (rawHourly[i] as num?)?.toInt() ?? 0;
      }
      return 0;
    });

    final rawCats = map['categories'];
    final categories = <String, int>{};
    if (rawCats is Map) {
      rawCats.forEach((k, v) {
        categories[k.toString()] = (v as num?)?.toInt() ?? 0;
      });
    }

    final rawApps = map['apps'];
    final parsedApps = <LocalAppUsage>[];
    if (rawApps is List) {
      for (final item in rawApps) {
        if (item is Map) {
          parsedApps.add(LocalAppUsage.fromMap(Map<String, dynamic>.from(item)));
        }
      }
    }

    return LocalUsageSummary(
      dateKey: dateKey,
      totalScreenMinutes: (map['totalScreenMinutes'] as num?)?.toInt() ?? 0,
      pickups: (map['pickups'] as num?)?.toInt() ?? 0,
      hourly: hourly,
      lateNightMinutes: (map['lateNightMinutes'] as num?)?.toInt() ?? 0,
      categories: categories,
      apps: sortAppsByUsage(parsedApps),
    );
  }

  /// True when Android returned any usage data for this day.
  bool get hasData => totalScreenMinutes > 0 || apps.isNotEmpty || pickups > 0;

  /// Lookup map of package name to minutes used on this day.
  Map<String, int> get minutesByPackage => {
        for (final app in apps)
          if (app.package.isNotEmpty) app.package: app.minutes,
      };
}

/// App icon with a letter/icon fallback matching child_detail_screen style.
class UsageAppIcon extends StatelessWidget {
  final Uint8List? iconBytes;
  final String label;
  final AppTheme theme;
  final double size;

  const UsageAppIcon({
    super.key,
    required this.iconBytes,
    required this.label,
    required this.theme,
    this.size = 34,
  });

  @override
  Widget build(BuildContext context) {
    final bytes = iconBytes;
    if (bytes != null && bytes.isNotEmpty) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(8),
        child: Image.memory(
          bytes,
          width: size,
          height: size,
          fit: BoxFit.cover,
          gaplessPlayback: true,
        ),
      );
    }
    final letter = label.trim().isNotEmpty ? label.trim()[0].toUpperCase() : '';
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: theme.accent.withOpacity(0.16),
        borderRadius: BorderRadius.circular(8),
      ),
      alignment: Alignment.center,
      child: letter.isNotEmpty
          ? Text(
              letter,
              style: theme.bodyStrong.copyWith(
                color: theme.accent,
                fontSize: size * 0.44,
              ),
            )
          : Icon(Icons.apps_rounded, color: theme.accent, size: size * 0.56),
    );
  }
}

/// Single ranked app row with icon, name, formatted usage time, and proportional bar.
class ScreenTimeAppRow extends StatelessWidget {
  final LocalAppUsage app;
  final int maxMinutes;
  final Uint8List? iconBytes;
  final AppTheme theme;
  final bool showOpens;

  const ScreenTimeAppRow({
    super.key,
    required this.app,
    required this.maxMinutes,
    required this.theme,
    this.iconBytes,
    this.showOpens = false,
  });

  @override
  Widget build(BuildContext context) {
    final denom = maxMinutes <= 0 ? 1 : maxMinutes;
    final frac = (app.minutes / denom).clamp(0.0, 1.0);
    final trailingText = showOpens && app.opens > 0
        ? '${formatScreenTimeMinutes(app.minutes)} · ${app.opens} ${app.opens == 1 ? 'open' : 'opens'}'
        : formatScreenTimeMinutes(app.minutes);

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          UsageAppIcon(
            iconBytes: iconBytes,
            label: app.label,
            theme: theme,
            size: 34,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        app.label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.bodyStrong.copyWith(fontSize: 13.5),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      trailingText,
                      style: theme.caption.copyWith(
                        color: theme.accent,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 5),
                ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: frac,
                    minHeight: 6,
                    backgroundColor: theme.surfaceHigh,
                    valueColor: AlwaysStoppedAnimation<Color>(theme.accent),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Interactive 7-day usage bar chart modeled on child_detail_screen._buildSevenDayChart.
class SevenDayUsageChart extends StatelessWidget {
  final List<DateTime> days;
  final Map<String, LocalUsageSummary> summariesByDate;
  final String selectedDateKey;
  final ValueChanged<DateTime> onSelectDay;
  final AppTheme theme;

  const SevenDayUsageChart({
    super.key,
    required this.days,
    required this.summariesByDate,
    required this.selectedDateKey,
    required this.onSelectDay,
    required this.theme,
  });

  @override
  Widget build(BuildContext context) {
    final values = days.map((d) {
      final key = formatUsageDateKey(d);
      return summariesByDate[key]?.totalScreenMinutes ?? 0;
    }).toList();
    final maxVal = values.isEmpty
        ? 1
        : values.reduce((a, b) => a > b ? a : b).clamp(1, 1440);
    const shortDays = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];

    return Container(
      padding: const EdgeInsets.all(AppSpacing.cardPadding),
      decoration: theme.cardDecoration,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(AppLocalizations.of(context).last7Days, style: theme.overline),
              Text(AppLocalizations.of(context).tapADay,
                  style: theme.caption.copyWith(fontSize: 11)),
            ],
          ),
          const SizedBox(height: 14),
          SizedBox(
            height: 108,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: List.generate(days.length, (i) {
                final day = days[i];
                final key = formatUsageDateKey(day);
                final mins = values[i];
                final isSelected = key == selectedDateKey;
                final hasData = mins > 0;
                final frac = hasData ? (mins / maxVal).clamp(0.1, 1.0) : 0.06;
                final label = shortDays[day.weekday - 1];

                return Expanded(
                  child: InkWell(
                    key: ValueKey('usage_day_$key'),
                    borderRadius: BorderRadius.circular(10),
                    onTap: () => onSelectDay(day),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                          vertical: 4, horizontal: 2),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              hasData ? formatScreenTimeMinutes(mins) : '—',
                              style: theme.caption.copyWith(
                                fontSize: 10,
                                color: isSelected
                                    ? theme.accent
                                    : theme.textSecondary,
                                fontWeight: isSelected
                                    ? FontWeight.w700
                                    : FontWeight.w500,
                              ),
                            ),
                          ),
                          const SizedBox(height: 6),
                          Expanded(
                            child: Align(
                              alignment: Alignment.bottomCenter,
                              child: FractionallySizedBox(
                                heightFactor: frac,
                                child: Container(
                                  width: isSelected ? 22 : 18,
                                  decoration: BoxDecoration(
                                    color: !hasData
                                        ? (isSelected
                                            ? theme.accent.withOpacity(0.35)
                                            : theme.surfaceHigh)
                                        : (isSelected
                                            ? theme.accent
                                            : theme.accent.withOpacity(0.42)),
                                    borderRadius: BorderRadius.circular(6),
                                    border: isSelected
                                        ? Border.all(
                                            color: theme.accent,
                                            width: 1.5,
                                          )
                                        : null,
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            label,
                            style: theme.caption.copyWith(
                              fontSize: 11,
                              color: isSelected
                                  ? theme.accent
                                  : theme.textSecondary,
                              fontWeight: isSelected
                                  ? FontWeight.w800
                                  : FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Container(
                            width: 4,
                            height: 4,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: isSelected
                                  ? theme.accent
                                  : Colors.transparent,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }),
            ),
          ),
        ],
      ),
    );
  }
}

/// Prompt shown when Android Usage Access has not been granted.
class UsageAccessPrompt extends StatelessWidget {
  final VoidCallback onGrantAccess;
  final AppTheme theme;
  final bool compact;

  const UsageAccessPrompt({
    super.key,
    required this.onGrantAccess,
    required this.theme,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    final content = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: compact ? 40 : 48,
          height: compact ? 40 : 48,
          decoration: BoxDecoration(
            color: theme.accent.withOpacity(0.14),
            shape: BoxShape.circle,
          ),
          child: Icon(
            Icons.bar_chart_rounded,
            size: compact ? 20 : 24,
            color: theme.accent,
          ),
        ),
        SizedBox(height: compact ? 10 : 14),
        Text(
          AppLocalizations.of(context).usageAccessRequired,
          textAlign: TextAlign.center,
          style: theme.bodyStrong.copyWith(fontSize: compact ? 14 : 16),
        ),
        const SizedBox(height: 6),
        Text(
          'Allow Usage Access to see your screen time and top apps. All data stays on this device.',
          textAlign: TextAlign.center,
          style: theme.caption.copyWith(fontSize: 12.5, height: 1.4),
        ),
        const SizedBox(height: 14),
        ElevatedButton.icon(
          onPressed: onGrantAccess,
          icon: const Icon(Icons.lock_open_rounded, size: 17),
          label: Text(AppLocalizations.of(context).grantUsageAccess),
        ),
      ],
    );

    if (compact) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: content,
      );
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: theme.cardDecoration,
      child: content,
    );
  }
}

/// Summary card shown on the Focus page above "Controlled apps".
class ScreenTimeSectionCard extends StatelessWidget {
  final AppTheme theme;
  final bool isSupported;
  final bool isLoading;
  final bool hasUsageAccess;
  final LocalUsageSummary? todaySummary;
  final Map<String, Uint8List?> appIconsByPackage;
  final VoidCallback onShowAll;
  final VoidCallback onGrantAccess;
  final bool isShieldActive;
  final int blockedAttempts;
  final int minutesSaved;

  const ScreenTimeSectionCard({
    super.key,
    required this.theme,
    required this.isSupported,
    required this.isLoading,
    required this.hasUsageAccess,
    required this.todaySummary,
    required this.appIconsByPackage,
    required this.onShowAll,
    required this.onGrantAccess,
    this.isShieldActive = false,
    this.blockedAttempts = 0,
    this.minutesSaved = 0,
  });

  @override
  Widget build(BuildContext context) {
    final summary = todaySummary;
    final topFive = summary == null
        ? const <LocalAppUsage>[]
        : summary.apps.take(5).toList();
    final maxMins = topFive.isEmpty
        ? 1
        : topFive.map((a) => a.minutes).reduce((a, b) => a > b ? a : b).clamp(1, 1440);

    return Container(
      padding: const EdgeInsets.all(AppSpacing.cardPadding),
      decoration: theme.cardDecoration,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: GradientHeading(
                    prefix: 'Screen ',
                    highlighted: 'time',
                    style: theme.title,
                    baseColor: theme.text,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              TextButton(
                onPressed: onShowAll,
                style: TextButton.styleFrom(
                  foregroundColor: theme.accent,
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      AppLocalizations.of(context).showAll,
                      style: theme.caption.copyWith(
                        color: theme.accent,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(width: 2),
                    Icon(Icons.chevron_right_rounded,
                        size: 16, color: theme.accent),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (!isSupported)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 10),
              child: Row(
                children: [
                  Icon(Icons.phonelink_off_outlined,
                      color: theme.textSecondary, size: 20),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Screen time is available on Android devices.',
                      style: theme.caption.copyWith(fontSize: 13.5),
                    ),
                  ),
                ],
              ),
            )
          else if (isLoading)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 18),
              child: Center(
                child: SizedBox(
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.2,
                    color: theme.accent,
                  ),
                ),
              ),
            )
          else if (!hasUsageAccess)
            UsageAccessPrompt(
              onGrantAccess: onGrantAccess,
              theme: theme,
              compact: true,
            )
          else if (summary == null || !summary.hasData)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 16),
              child: Column(
                children: [
                  Icon(Icons.phone_android_rounded,
                      size: 28, color: theme.textSecondary),
                  const SizedBox(height: 8),
                  Text(
                    'No screen time recorded yet today.',
                    textAlign: TextAlign.center,
                    style: theme.caption.copyWith(fontSize: 13),
                  ),
                ],
              ),
            )
          else ...[
            Row(
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Text(
                  formatScreenTimeMinutes(summary.totalScreenMinutes),
                  style: theme.display.copyWith(
                    fontSize: 30,
                    color: theme.accent,
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  'today',
                  style: theme.caption.copyWith(fontSize: 13),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Row(
              children: [
                Icon(
                  Icons.security_rounded,
                  size: 15,
                  color: isShieldActive ? theme.accent : theme.textSecondary,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    [
                      if (minutesSaved > 0)
                        'Time saved: ${formatScreenTimeMinutes(minutesSaved)}'
                      else if (blockedAttempts > 0)
                        '$blockedAttempts ${blockedAttempts == 1 ? 'open' : 'opens'} blocked',
                      isShieldActive ? 'Shield active' : 'Shield paused',
                    ].join(' · '),
                    style: theme.caption.copyWith(
                      fontSize: 12,
                      color: isShieldActive ? theme.text : theme.textSecondary,
                    ),
                  ),
                ),
              ],
            ),
            if (topFive.isNotEmpty) ...[
              const SizedBox(height: 14),
              ...topFive.map(
                (app) => ScreenTimeAppRow(
                  app: app,
                  maxMinutes: maxMins,
                  iconBytes: appIconsByPackage[app.package],
                  theme: theme,
                ),
              ),
            ],
          ],
        ],
      ),
    );
  }
}

/// Insight generated from real on-device usage patterns (no neural-network claims).
class MomentumShieldInsight {
  final String message;
  final List<String> tags;
  final bool hasAlert;

  const MomentumShieldInsight({
    required this.message,
    required this.tags,
    required this.hasAlert,
  });
}

MomentumShieldInsight buildMomentumShieldInsight({
  required bool isSupported,
  required bool hasUsageAccess,
  required LocalUsageSummary? summary,
  required int blockedAttempts,
}) {
  if (!isSupported) {
    return const MomentumShieldInsight(
      message:
          'On-device pattern checks monitor frequent re-opens and late-night use on Android devices.',
      tags: [],
      hasAlert: false,
    );
  }
  if (!hasUsageAccess) {
    return const MomentumShieldInsight(
      message:
          'Grant Usage Access so Shield can spot real patterns like frequent re-opens and late-night use. All analysis stays on this device.',
      tags: [],
      hasAlert: false,
    );
  }
  if (summary == null || !summary.hasData) {
    return const MomentumShieldInsight(
      message:
          'No usage patterns recorded yet today. As you use your phone, Shield checks for frequent re-opens and late-night use.',
      tags: [],
      hasAlert: false,
    );
  }

  final tags = <String>[];
  final findings = <String>[];

  // Check late-night usage (00:00 - 04:59)
  if (summary.lateNightMinutes >= 15) {
    tags.add('Late-night: ${formatScreenTimeMinutes(summary.lateNightMinutes)}');
    findings.add(
      '${formatScreenTimeMinutes(summary.lateNightMinutes)} spent late at night (12a–5a)',
    );
  }

  // Check frequent re-opens of a single app
  LocalAppUsage? mostReopened;
  for (final app in summary.apps) {
    if (mostReopened == null || app.opens > mostReopened.opens) {
      mostReopened = app;
    }
  }
  if (mostReopened != null && mostReopened.opens >= 8) {
    tags.add('${mostReopened.label}: ${mostReopened.opens} opens');
    findings.add(
      '${mostReopened.label} was opened ${mostReopened.opens} times today',
    );
  } else if (summary.pickups >= 40) {
    tags.add('${summary.pickups} pickups');
    findings.add('${summary.pickups} phone pickups logged today');
  }

  // Check dominant single app time
  if (summary.apps.isNotEmpty) {
    final top = summary.apps.first;
    final share = summary.totalScreenMinutes > 0
        ? top.minutes / summary.totalScreenMinutes
        : 0.0;
    if (top.minutes >= 45 && share >= 0.4) {
      tags.add('${top.label}: ${formatScreenTimeMinutes(top.minutes)}');
      if (findings.length < 2) {
        findings.add(
          '${top.label} accounts for ${(share * 100).round()}% of today\'s screen time',
        );
      }
    }
  }

  if (blockedAttempts > 0) {
    tags.add('$blockedAttempts blocked');
  }

  if (findings.isNotEmpty) {
    final joined = findings.join(' and ');
    return MomentumShieldInsight(
      message:
          'Detected $joined. Consider adding or tightening a breathing delay or daily limit in Controlled Apps.',
      tags: tags,
      hasAlert: true,
    );
  }

  return MomentumShieldInsight(
    message:
        'Steady pattern today (${formatScreenTimeMinutes(summary.totalScreenMinutes)} across ${summary.pickups} ${summary.pickups == 1 ? 'pickup' : 'pickups'}). No late-night spikes or frequent re-open loops detected.',
    tags: tags,
    hasAlert: false,
  );
}

/// Bottom card on Focus page describing honest, on-device usage pattern checks.
class MomentumShieldAiCard extends StatelessWidget {
  final AppTheme theme;
  final MomentumShieldInsight insight;

  const MomentumShieldAiCard({
    super.key,
    required this.theme,
    required this.insight,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.cardPadding),
      decoration: BoxDecoration(
        color: theme.surface,
        borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
        border: Border.all(
          color: (insight.hasAlert ? theme.warning : theme.accent)
              .withOpacity(0.24),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.psychology_rounded,
                color: insight.hasAlert ? theme.warning : theme.accent,
                size: 20,
              ),
              const SizedBox(width: 8),
              Text(
                'Momentum Shield AI',
                style: theme.title.copyWith(
                  fontSize: 16,
                  color: insight.hasAlert ? theme.warning : theme.accent,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            insight.message,
            style: theme.body.copyWith(
              color: theme.textSecondary,
              fontSize: 13.5,
              height: 1.45,
            ),
          ),
          if (insight.tags.isNotEmpty) ...[
            const SizedBox(height: 10),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: insight.tags
                  .map(
                    (tag) => Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 9, vertical: 4),
                      decoration: BoxDecoration(
                        color: theme.surfaceHigh,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Text(
                        tag,
                        style: theme.caption.copyWith(
                          fontSize: 11,
                          color: theme.text,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  )
                  .toList(),
            ),
          ],
        ],
      ),
    );
  }
}
