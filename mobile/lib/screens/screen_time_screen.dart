import 'dart:typed_data';
import 'package:flutter/material.dart';
import '../l10n/app_localizations.dart';
import '../services/shield_service.dart';
import '../services/theme_service.dart';
import '../widgets/usage_widgets.dart';

/// Full on-device Screen Time screen showing total usage, ranked apps,
/// hourly activity, and an interactive 7-day chart.
class ScreenTimeScreen extends StatefulWidget {
  final Future<bool> Function()? checkUsageAccess;
  final Future<Map<String, dynamic>> Function(DateTime date)? loadUsageSummary;
  final Future<List<InstalledAppInfo>> Function()? loadInstalledApps;
  final Future<void> Function()? openUsageSettings;
  final bool? isSupportedOverride;
  final DateTime? initialDate;

  const ScreenTimeScreen({
    super.key,
    this.checkUsageAccess,
    this.loadUsageSummary,
    this.loadInstalledApps,
    this.openUsageSettings,
    this.isSupportedOverride,
    this.initialDate,
  });

  @override
  State<ScreenTimeScreen> createState() => _ScreenTimeScreenState();
}

class _ScreenTimeScreenState extends State<ScreenTimeScreen>
    with WidgetsBindingObserver {
  bool _isLoading = true;
  bool _hasUsageAccess = false;
  late DateTime _selectedDate;
  late List<DateTime> _days;
  Map<String, LocalUsageSummary> _summariesByDate = {};
  Map<String, Uint8List?> _appIconsByPackage = {};

  bool get _isSupported =>
      widget.isSupportedOverride ?? ShieldService.instance.isSupported;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    final anchor = startOfUsageDay(widget.initialDate ?? DateTime.now());
    _selectedDate = anchor;
    _days = buildLast7DaysSlots(anchor);
    _loadData();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _loadData();
    }
  }

  Future<void> _loadData() async {
    if (!_isSupported) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _hasUsageAccess = false;
      });
      return;
    }

    final checkAccess =
        widget.checkUsageAccess ?? ShieldService.instance.hasUsageAccess;
    final fetchSummary =
        widget.loadUsageSummary ?? ShieldService.instance.getUsageSummary;
    final fetchApps =
        widget.loadInstalledApps ?? ShieldService.instance.getInstalledApps;

    final granted = await checkAccess();
    if (!mounted) return;

    if (!granted) {
      setState(() {
        _hasUsageAccess = false;
        _isLoading = false;
        _summariesByDate = {};
      });
      return;
    }

    final anchor = startOfUsageDay(widget.initialDate ?? DateTime.now());
    final days = buildLast7DaysSlots(anchor);
    final summaryFutures = days.map((day) async {
      final key = formatUsageDateKey(day);
      final raw = await fetchSummary(day);
      return MapEntry(key, LocalUsageSummary.fromMap(raw, dateKey: key));
    }).toList();

    final appsFuture = fetchApps();
    final entries = await Future.wait(summaryFutures);
    final installedApps = await appsFuture;

    if (!mounted) return;

    final icons = <String, Uint8List?>{};
    for (final info in installedApps) {
      icons[info.package] = info.iconBytes ??
          ShieldService.instance
              .decodeIcon(info.iconBase64, packageKey: info.package);
    }

    final selectedKey = formatUsageDateKey(_selectedDate);
    final validKeys = days.map(formatUsageDateKey).toSet();

    setState(() {
      _hasUsageAccess = true;
      _days = days;
      if (!validKeys.contains(selectedKey)) {
        _selectedDate = anchor;
      }
      _summariesByDate = Map.fromEntries(entries);
      _appIconsByPackage = icons;
      _isLoading = false;
    });
  }

  Future<void> _grantUsageAccess() async {
    final openSettings =
        widget.openUsageSettings ?? ShieldService.instance.openUsageSettings;
    await openSettings();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: ThemeService.instance,
      builder: (context, _) {
        final theme = ThemeService.instance.current;
        final selectedKey = formatUsageDateKey(_selectedDate);
        final selectedSummary = _summariesByDate[selectedKey];
        final prevKey = formatUsageDateKey(
            _selectedDate.subtract(const Duration(days: 1)));
        final prevSummary = _summariesByDate[prevKey];
        final anchorNow = widget.initialDate ?? DateTime.now();

        return Scaffold(
          backgroundColor: theme.background,
          appBar: AppBar(
            backgroundColor: theme.background,
            elevation: 0,
            leading: IconButton(
              icon: Icon(Icons.arrow_back_ios_new_rounded, color: theme.text),
              onPressed: () => Navigator.of(context).pop(),
            ),
            title: Text(AppLocalizations.of(context).screenTime, style: theme.title),
          ),
          body: _isLoading
              ? Center(
                  child: CircularProgressIndicator(color: theme.accent),
                )
              : RefreshIndicator(
                  color: theme.accent,
                  backgroundColor: theme.surface,
                  onRefresh: _loadData,
                  child: ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.pagePadding,
                      8,
                      AppSpacing.pagePadding,
                      32,
                    ),
                    children: [
                      if (!_isSupported)
                        _buildEmptyCard(
                          theme,
                          Icons.phonelink_off_outlined,
                          'Screen Time is available on Android devices.',
                        )
                      else if (!_hasUsageAccess)
                        UsageAccessPrompt(
                          onGrantAccess: _grantUsageAccess,
                          theme: theme,
                        )
                      else ...[
                        _buildHeroCard(
                          theme,
                          _selectedDate,
                          anchorNow,
                          selectedSummary,
                          prevSummary,
                        ),
                        const SizedBox(height: AppSpacing.cardGap),
                        SevenDayUsageChart(
                          days: _days,
                          summariesByDate: _summariesByDate,
                          selectedDateKey: selectedKey,
                          onSelectDay: (day) {
                            setState(() => _selectedDate = startOfUsageDay(day));
                          },
                          theme: theme,
                        ),
                        const SizedBox(height: AppSpacing.cardGap),
                        if (selectedSummary == null || !selectedSummary.hasData)
                          _buildEmptyCard(
                            theme,
                            Icons.phone_android_rounded,
                            'No screen time data recorded for ${formatUsageDayLabel(_selectedDate, now: anchorNow)}.',
                          )
                        else ...[
                          _buildAppsCard(theme, selectedSummary),
                          if (selectedSummary.hourly.any((m) => m > 0)) ...[
                            const SizedBox(height: AppSpacing.cardGap),
                            _buildHourlyCard(theme, selectedSummary),
                          ],
                        ],
                      ],
                    ],
                  ),
                ),
        );
      },
    );
  }

  Widget _buildHeroCard(
    AppTheme theme,
    DateTime selectedDate,
    DateTime now,
    LocalUsageSummary? summary,
    LocalUsageSummary? previous,
  ) {
    final dayLabel = formatUsageDayLabel(selectedDate, now: now);
    final totalMins = summary?.totalScreenMinutes ?? 0;
    final hasCurrent = summary != null && summary.hasData;
    final hasPrev = previous != null && previous.hasData;
    final diff = hasCurrent && hasPrev
        ? totalMins - previous.totalScreenMinutes
        : null;

    String? diffText;
    Color diffColor = theme.textSecondary;
    if (diff != null) {
      if (diff == 0) {
        diffText = 'Same as previous day';
      } else if (diff > 0) {
        diffText = '+${formatScreenTimeMinutes(diff)} vs previous day';
        diffColor = theme.danger;
      } else {
        diffText = '-${formatScreenTimeMinutes(diff.abs())} vs previous day';
        diffColor = theme.success;
      }
    }

    return Container(
      padding: const EdgeInsets.all(AppSpacing.cardPadding),
      decoration: theme.cardDecoration,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '${dayLabel.toUpperCase()} · ON THIS DEVICE',
            style: theme.overline,
          ),
          const SizedBox(height: 8),
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(
                hasCurrent ? formatScreenTimeMinutes(totalMins) : '0m',
                style: theme.display.copyWith(
                  fontSize: 34,
                  color: hasCurrent ? theme.accent : theme.textSecondary,
                ),
              ),
              if (diffText != null) ...[
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    diffText,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.caption.copyWith(
                      color: diffColor,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ],
          ),
          if (summary != null &&
              (summary.pickups > 0 || summary.lateNightMinutes > 0)) ...[
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                if (summary.pickups > 0)
                  _buildChip(
                    theme,
                    Icons.touch_app_rounded,
                    '${summary.pickups} ${summary.pickups == 1 ? 'pickup' : 'pickups'}',
                    theme.text,
                  ),
                if (summary.lateNightMinutes > 0)
                  _buildChip(
                    theme,
                    Icons.nights_stay_rounded,
                    'Late night: ${formatScreenTimeMinutes(summary.lateNightMinutes)}',
                    theme.warning,
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildChip(AppTheme theme, IconData icon, String text, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: theme.surfaceHigh,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: color),
          const SizedBox(width: 6),
          Text(
            text,
            style: theme.caption.copyWith(
              color: color,
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAppsCard(AppTheme theme, LocalUsageSummary summary) {
    final maxMins = summary.apps.isEmpty
        ? 1
        : summary.apps
            .map((a) => a.minutes)
            .reduce((a, b) => a > b ? a : b)
            .clamp(1, 1440);

    return Container(
      padding: const EdgeInsets.all(AppSpacing.cardPadding),
      decoration: theme.cardDecoration,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(AppLocalizations.of(context).appsByTimeUsed, style: theme.overline),
          const SizedBox(height: 12),
          if (summary.apps.isEmpty)
            Text(
              'No app usage recorded.',
              style: theme.caption.copyWith(fontSize: 13),
            )
          else
            ...summary.apps.map(
              (app) => ScreenTimeAppRow(
                app: app,
                maxMinutes: maxMins,
                iconBytes: _appIconsByPackage[app.package],
                theme: theme,
                showOpens: true,
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildHourlyCard(AppTheme theme, LocalUsageSummary summary) {
    final maxH = summary.hourly.isEmpty
        ? 1
        : summary.hourly.reduce((a, b) => a > b ? a : b).clamp(1, 60);

    return Container(
      padding: const EdgeInsets.all(AppSpacing.cardPadding),
      decoration: theme.cardDecoration,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(AppLocalizations.of(context).hourlyActivity, style: theme.overline),
          const SizedBox(height: 12),
          SizedBox(
            height: 64,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: List.generate(24, (h) {
                final val = h < summary.hourly.length ? summary.hourly[h] : 0;
                final frac = (val / maxH).clamp(0.06, 1.0);
                final isLate = h < 5;
                return Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 1.5),
                    child: FractionallySizedBox(
                      heightFactor: val == 0 ? 0.06 : frac,
                      alignment: Alignment.bottomCenter,
                      child: Container(
                        decoration: BoxDecoration(
                          color: val == 0
                              ? theme.surfaceHigh
                              : (isLate ? theme.warning : theme.accent),
                          borderRadius: BorderRadius.circular(3),
                        ),
                      ),
                    ),
                  ),
                );
              }),
            ),
          ),
          const SizedBox(height: 6),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('12a', style: theme.caption.copyWith(fontSize: 10)),
              Text('6a', style: theme.caption.copyWith(fontSize: 10)),
              Text('12p', style: theme.caption.copyWith(fontSize: 10)),
              Text('6p', style: theme.caption.copyWith(fontSize: 10)),
              Text('11p', style: theme.caption.copyWith(fontSize: 10)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyCard(AppTheme theme, IconData icon, String message) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: theme.cardDecoration,
      child: Column(
        children: [
          Icon(icon, size: 32, color: theme.textSecondary),
          const SizedBox(height: 10),
          Text(
            message,
            textAlign: TextAlign.center,
            style: theme.caption.copyWith(fontSize: 13.5),
          ),
        ],
      ),
    );
  }
}
