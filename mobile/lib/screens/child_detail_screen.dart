import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../services/family_service.dart';
import '../services/theme_service.dart';

class ChildDetailScreen extends StatefulWidget {
  final FamilyLink link;

  const ChildDetailScreen({super.key, required this.link});

  @override
  State<ChildDetailScreen> createState() => _ChildDetailScreenState();
}

class _ChildDetailScreenState extends State<ChildDetailScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  int _selectedTab = 0;
  DateTime _selectedDate = DateTime.now();

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _tabController.addListener(() {
      if (_tabController.index != _selectedTab && mounted) {
        setState(() => _selectedTab = _tabController.index);
      }
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  String _formatMinutes(int mins) {
    if (mins < 60) return '${mins}m';
    final h = mins ~/ 60;
    final m = mins % 60;
    return m == 0 ? '${h}h' : '${h}h ${m}m';
  }

  String _relativeTime(DateTime? dt) {
    if (dt == null) return 'Not updated yet';
    final diff = DateTime.now().difference(dt);
    if (diff.inMinutes < 1) return 'Updated just now';
    if (diff.inMinutes < 60) return 'Updated ${diff.inMinutes} min ago';
    if (diff.inHours < 24) return 'Updated ${diff.inHours}h ago';
    return 'Updated ${diff.inDays}d ago';
  }

  bool _isStale(DateTime? dt) {
    if (dt == null) return false;
    return DateTime.now().difference(dt) > const Duration(hours: 1);
  }

  Color _statusColor(FamilyLinkStatus status, AppTheme theme) {
    switch (status) {
      case FamilyLinkStatus.active:
        return AppStatsColors.mint;
      case FamilyLinkStatus.paused:
        return AppStatsColors.yellow;
      case FamilyLinkStatus.declined:
      case FamilyLinkStatus.ended:
        return AppStatsColors.rose;
      case FamilyLinkStatus.pending:
        return AppStatsColors.coral;
    }
  }

  String _statusLabel(FamilyLink link) {
    if (link.isExpired) return 'Expired';
    switch (link.status) {
      case FamilyLinkStatus.pending:
        return 'Pending';
      case FamilyLinkStatus.active:
        return 'Active';
      case FamilyLinkStatus.paused:
        return 'Paused';
      case FamilyLinkStatus.declined:
        return 'Declined';
      case FamilyLinkStatus.ended:
        return 'Ended';
    }
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: now.subtract(const Duration(days: 29)),
      lastDate: now,
    );
    if (picked != null && mounted) {
      setState(() => _selectedDate = picked);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = ThemeService.instance.current;
    final family = FamilyService.instance;
    final dateKey = FamilyService.todayDateKey(_selectedDate);
    final yesterdayKey = FamilyService.todayDateKey(
        _selectedDate.subtract(const Duration(days: 1)));

    return StreamBuilder<FamilyLink?>(
      stream: family.watchLink(widget.link.id),
      initialData: widget.link,
      builder: (context, linkSnap) {
        final link = linkSnap.data ?? widget.link;
        final isActive = link.status == FamilyLinkStatus.active;

        final leadingBack = Padding(
          padding: const EdgeInsets.only(left: 16, top: 8, bottom: 8),
          child: InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: () => Navigator.of(context).pop(),
            child: Container(
              decoration: BoxDecoration(
                color: theme.surface,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                Icons.arrow_back_ios_new_rounded,
                color: theme.text,
                size: 16,
              ),
            ),
          ),
        );

        final statusPill = Container(
          margin: const EdgeInsets.only(right: 16),
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
          decoration: BoxDecoration(
            color: _statusColor(link.status, theme).withOpacity(0.15),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 6,
                height: 6,
                decoration: BoxDecoration(
                  color: _statusColor(link.status, theme),
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 6),
              Text(
                _statusLabel(link),
                style: GoogleFonts.manrope(
                  color: _statusColor(link.status, theme),
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        );

        if (!isActive) {
          return Scaffold(
            backgroundColor: theme.bg,
            appBar: AppBar(
              backgroundColor: theme.bg,
              elevation: 0,
              scrolledUnderElevation: 0,
              leadingWidth: 64,
              leading: leadingBack,
              actions: [statusPill],
            ),
            body: _buildNonActiveState(theme, link),
          );
        }

        return Scaffold(
          backgroundColor: theme.bg,
          body: StreamBuilder<DailyUsage?>(
            stream: family.watchUsageForDate(link.id, dateKey),
            builder: (context, usageSnap) {
              return StreamBuilder<DailyProgress?>(
                stream: family.watchProgressForDate(link.id, dateKey),
                builder: (context, progSnap) {
                  if (usageSnap.hasError || progSnap.hasError) {
                    return SafeArea(
                      child: Column(
                        children: [
                          SizedBox(
                            height: 56,
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                SizedBox(width: 64, child: leadingBack),
                                statusPill,
                              ],
                            ),
                          ),
                          Expanded(
                            child: _buildErrorState(
                              theme,
                              'Could not load data. Check permissions.',
                            ),
                          ),
                        ],
                      ),
                    );
                  }
                  final usage = usageSnap.data;
                  final progress = progSnap.data;
                  final lastUpdated =
                      usage?.updatedAt ?? progress?.updatedAt;
                  final screenSummary = usage != null
                      ? _formatMinutes(usage.totalScreenMinutes)
                      : '--';
                  final streakSummary = progress != null
                      ? '${progress.streak}-day streak'
                      : 'Streak --';
                  final habitsSummary = progress != null
                      ? '${progress.habitsDone}/${progress.habitsTotal} habits'
                      : 'Habits --';

                  final Widget activeTab = switch (_selectedTab) {
                    1 => _HabitsTab(
                        link: link,
                        progress: progress,
                      ),
                    2 => _LimitsTab(
                        link: link,
                        knownApps: usage?.apps ?? const [],
                      ),
                    _ => _UsageTab(
                        link: link,
                        selectedDate: _selectedDate,
                        dateKey: dateKey,
                        yesterdayKey: yesterdayKey,
                        usage: usage,
                        onPickDate: _pickDate,
                        onShiftDate: (delta) {
                          final next = _selectedDate.add(Duration(days: delta));
                          final now = DateTime.now();
                          if (!next.isAfter(now)) {
                            setState(() => _selectedDate = next);
                          }
                        },
                        formatMinutes: _formatMinutes,
                      ),
                  };

                  return CustomScrollView(
                    slivers: [
                      SliverAppBar(
                        pinned: true,
                        backgroundColor: theme.bg,
                        surfaceTintColor: Colors.transparent,
                        elevation: 0,
                        scrolledUnderElevation: 0,
                        toolbarHeight: 54,
                        leadingWidth: 64,
                        leading: leadingBack,
                        actions: [statusPill],
                      ),
                      SliverToBoxAdapter(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'FAMILY LINK · ${_relativeTime(lastUpdated).toUpperCase()}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: theme.overline.copyWith(
                                  color: _isStale(lastUpdated)
                                      ? AppStatsColors.yellow
                                      : theme.textSub,
                                ),
                              ),
                              const SizedBox(height: 6),
                              GradientHeading(
                                prefix: "${link.childName}'s ",
                                highlighted: 'Momentum',
                                style: theme.display,
                                baseColor: theme.text,
                              ),
                              const SizedBox(height: 4),
                              Text(
                                '$screenSummary screen time · $streakSummary · $habitsSummary',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: theme.caption.copyWith(fontSize: 13),
                              ),
                              if (_isStale(lastUpdated)) ...[
                                const SizedBox(height: 10),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 12, vertical: 8),
                                  decoration: BoxDecoration(
                                    color: AppStatsColors.yellow
                                        .withOpacity(0.14),
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Row(
                                    children: [
                                      const Icon(
                                        Icons.schedule_rounded,
                                        size: 16,
                                        color: AppStatsColors.yellow,
                                      ),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: Text(
                                          'Last update was over 1 hour ago. Data may be waiting for ${link.childName}\'s device to come online.',
                                          style: GoogleFonts.manrope(
                                            color: theme.text,
                                            fontSize: 12,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                              const SizedBox(height: 14),
                              _buildDayStrip(theme),
                              const SizedBox(height: 12),
                              _buildSummaryStrip(theme, usage, progress),
                              const SizedBox(height: 12),
                              Container(
                                padding: const EdgeInsets.all(4),
                                decoration: theme.highCardDecoration.copyWith(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: TabBar(
                                  controller: _tabController,
                                  onTap: (idx) {
                                    if (_selectedTab != idx) {
                                      setState(() => _selectedTab = idx);
                                    }
                                  },
                                  indicator: BoxDecoration(
                                    color: theme.accent,
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  indicatorSize: TabBarIndicatorSize.tab,
                                  dividerColor: Colors.transparent,
                                  labelColor: theme.onAccent,
                                  unselectedLabelColor: theme.textSub,
                                  labelStyle: GoogleFonts.manrope(
                                    fontWeight: FontWeight.w800,
                                    fontSize: 13,
                                  ),
                                  tabs: const [
                                    Tab(text: 'Usage'),
                                    Tab(text: 'Habits'),
                                    Tab(text: 'Limits'),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 8),
                            ],
                          ),
                        ),
                      ),
                      SliverToBoxAdapter(child: activeTab),
                    ],
                  );
                },
              );
            },
          ),
        );
      },
    );
  }

  Widget _buildNonActiveState(AppTheme theme, FamilyLink link) {
    String headline;
    String body;
    IconData icon;
    Color color;

    switch (link.status) {
      case FamilyLinkStatus.pending:
        headline = link.isExpired
            ? 'Invite expired'
            : 'Waiting for ${link.childName} to allow';
        body = link.isExpired
            ? 'Create a new invite from Family Link to try again.'
            : 'Nothing is shared until ${link.childName} enters the code and taps Allow.';
        icon = Icons.hourglass_top_rounded;
        color = AppStatsColors.coral;
        break;
      case FamilyLinkStatus.declined:
        headline = '${link.childName} chose not to share';
        body = 'No usage or habit data is collected.';
        icon = Icons.block_rounded;
        color = AppStatsColors.rose;
        break;
      case FamilyLinkStatus.paused:
        headline = 'Paused by ${link.childName}';
        body =
            'Sharing is paused. Numbers and limits are hidden until ${link.childName} switches sharing back on.';
        icon = Icons.pause_circle_outline_rounded;
        color = AppStatsColors.yellow;
        break;
      case FamilyLinkStatus.ended:
        headline = 'Sharing ended';
        body = 'This Family Link has ended and all shared data was removed.';
        icon = Icons.link_off_rounded;
        color = theme.textSub;
        break;
      case FamilyLinkStatus.active:
        headline = '';
        body = '';
        icon = Icons.check_circle;
        color = AppStatsColors.mint;
    }

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: color.withOpacity(0.14),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, size: 36, color: color),
            ),
            const SizedBox(height: 16),
            Text(
              headline,
              textAlign: TextAlign.center,
              style: GoogleFonts.epilogue(
                color: theme.text,
                fontSize: 20,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              body,
              textAlign: TextAlign.center,
              style: GoogleFonts.manrope(
                color: theme.textSub,
                fontSize: 13,
                height: 1.5,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDayStrip(AppTheme theme) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final selected =
        DateTime(_selectedDate.year, _selectedDate.month, _selectedDate.day);
    const shortDays = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
    final days = List.generate(7, (i) => today.subtract(Duration(days: 6 - i)));

    return Row(
      children: days.asMap().entries.map((entry) {
        final idx = entry.key;
        final d = entry.value;
        final isSelected = d == selected;
        return Expanded(
          child: Padding(
            padding: EdgeInsets.only(right: idx < 6 ? 6 : 0),
            child: InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: () => setState(() => _selectedDate = d),
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 8),
                decoration: BoxDecoration(
                  color: isSelected ? theme.accent : theme.surface,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      shortDays[d.weekday - 1],
                      style: GoogleFonts.manrope(
                        color: isSelected
                            ? theme.onAccent.withOpacity(0.8)
                            : theme.textSub,
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${d.day}',
                      style: GoogleFonts.epilogue(
                        color: isSelected ? theme.onAccent : theme.text,
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildSummaryStrip(
      AppTheme theme, DailyUsage? usage, DailyProgress? progress) {
    final screenText =
        usage != null ? _formatMinutes(usage.totalScreenMinutes) : '--';
    final streakText = progress != null ? '${progress.streak}d' : '--';
    final habitsText = progress != null
        ? '${progress.habitsDone}/${progress.habitsTotal}'
        : '--';

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 14),
      decoration: theme.cardDecoration,
      child: Row(
        children: [
          _summaryCell(theme, 'Screen', screenText, theme.accent),
          _divider(theme),
          _summaryCell(theme, 'Streak', streakText, AppStatsColors.yellow),
          _divider(theme),
          _summaryCell(theme, 'Done', habitsText, AppStatsColors.mint),
        ],
      ),
    );
  }

  Widget _summaryCell(
      AppTheme theme, String label, String value, Color accent) {
    return Expanded(
      child: Column(
        children: [
          Text(
            value,
            style: GoogleFonts.epilogue(
              color: accent,
              fontSize: 18,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: theme.caption,
          ),
        ],
      ),
    );
  }

  Widget _divider(AppTheme theme) {
    return Container(
      width: 1,
      height: 28,
      color: theme.hairline,
    );
  }

  Widget _buildErrorState(AppTheme theme, String message) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Text(
          message,
          textAlign: TextAlign.center,
          style: GoogleFonts.manrope(color: AppStatsColors.rose, fontSize: 14),
        ),
      ),
    );
  }
}

class _UsageTab extends StatelessWidget {
  final FamilyLink link;
  final DateTime selectedDate;
  final String dateKey;
  final String yesterdayKey;
  final DailyUsage? usage;
  final VoidCallback onPickDate;
  final ValueChanged<int> onShiftDate;
  final String Function(int) formatMinutes;

  const _UsageTab({
    required this.link,
    required this.selectedDate,
    required this.dateKey,
    required this.yesterdayKey,
    required this.usage,
    required this.onPickDate,
    required this.onShiftDate,
    required this.formatMinutes,
  });

  static const _avatarColors = [
    AppStatsColors.coral,
    AppStatsColors.mint,
    AppStatsColors.sky,
    AppStatsColors.yellow,
    AppStatsColors.lilac,
    AppStatsColors.rose,
  ];

  @override
  Widget build(BuildContext context) {
    final theme = ThemeService.instance.current;
    final family = FamilyService.instance;
    final isToday = dateKey == FamilyService.todayDateKey();

    return StreamBuilder<DailyUsage?>(
      stream: family.watchUsageForDate(link.id, yesterdayKey),
      builder: (context, yestSnap) {
        return StreamBuilder<List<DailyUsage>>(
          stream: family.watchUsageWindow(link.id, days: 7),
          builder: (context, weekSnap) {
            return StreamBuilder<List<ParentAppLimit>>(
              stream: family.watchLimits(link.id),
              builder: (context, limitsSnap) {
                final limitsByPkg = {
                  for (final l in (limitsSnap.data ?? const <ParentAppLimit>[]))
                    l.packageName: l
                };

                return ListView(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 36),
                  children: [
                    // Date selector
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        IconButton(
                          onPressed: () => onShiftDate(-1),
                          icon: Icon(Icons.chevron_left_rounded,
                              color: theme.text),
                        ),
                        InkWell(
                          onTap: onPickDate,
                          borderRadius: BorderRadius.circular(10),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 14, vertical: 8),
                            decoration: BoxDecoration(
                              color: theme.surface,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Row(
                              children: [
                                Icon(Icons.calendar_today_rounded,
                                    size: 14, color: theme.accent),
                                const SizedBox(width: 8),
                                Text(
                                  isToday ? 'Today ($dateKey)' : dateKey,
                                  style: GoogleFonts.manrope(
                                    color: theme.text,
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        IconButton(
                          onPressed: isToday ? null : () => onShiftDate(1),
                          icon: Icon(
                            Icons.chevron_right_rounded,
                            color: isToday
                                ? theme.textSub.withOpacity(0.3)
                                : theme.text,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    if (usage == null)
                      _emptyCard(
                        theme,
                        'No usage recorded for $dateKey yet.',
                        Icons.phone_android_rounded,
                      )
                    else ...[
                      _buildHeroUsageCard(theme, usage!, yestSnap.data),
                      const SizedBox(height: 12),
                      _buildCategoriesCard(theme, usage!),
                      const SizedBox(height: 12),
                      _buildTopAppsCard(theme, usage!, limitsByPkg),
                      const SizedBox(height: 12),
                      _buildHourlyCard(theme, usage!),
                    ],
                    const SizedBox(height: 12),
                    _buildSevenDayChart(
                        theme, weekSnap.data ?? const <DailyUsage>[]),
                  ],
                );
              },
            );
          },
        );
      },
    );
  }

  Widget _buildHeroUsageCard(
      AppTheme theme, DailyUsage u, DailyUsage? yesterday) {
    final diff = yesterday != null
        ? u.totalScreenMinutes - yesterday.totalScreenMinutes
        : null;
    final diffText = diff == null
        ? 'No yesterday baseline'
        : diff == 0
            ? 'Same as yesterday'
            : diff > 0
                ? '+${formatMinutes(diff)} vs yesterday'
                : '-${formatMinutes(diff.abs())} vs yesterday';
    final diffColor = diff == null
        ? theme.textSub
        : diff > 0
            ? AppStatsColors.rose
            : AppStatsColors.mint;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: theme.cardDecoration,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'TOTAL SCREEN TIME',
            style: GoogleFonts.manrope(
              color: theme.textSub,
              fontSize: 11,
              fontWeight: FontWeight.w800,
              letterSpacing: 1.2,
            ),
          ),
          const SizedBox(height: 6),
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(
                formatMinutes(u.totalScreenMinutes),
                style: GoogleFonts.epilogue(
                  color: theme.text,
                  fontSize: 32,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(width: 12),
              Text(
                diffText,
                style: GoogleFonts.manrope(
                  color: diffColor,
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _chip(
                theme,
                Icons.touch_app_rounded,
                '${u.pickups} pickups',
                theme.text,
              ),
              if (u.lateNightMinutes > 0)
                _chip(
                  theme,
                  Icons.nights_stay_rounded,
                  'Late night: ${formatMinutes(u.lateNightMinutes)}',
                  AppStatsColors.yellow,
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _chip(AppTheme theme, IconData icon, String text, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: theme.surfaceVariant,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: color),
          const SizedBox(width: 6),
          Text(
            text,
            style: GoogleFonts.manrope(
              color: color,
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCategoriesCard(AppTheme theme, DailyUsage u) {
    final study = u.categories['productivity'] ?? 0;
    final entertainment = (u.categories['social'] ?? 0) +
        (u.categories['video'] ?? 0) +
        (u.categories['game'] ?? 0) +
        (u.categories['audio'] ?? 0);
    final other = u.categories['other'] ?? 0;
    final total = study + entertainment + other;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: theme.cardDecoration,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'STUDY VS ENTERTAINMENT',
            style: GoogleFonts.manrope(
              color: theme.textSub,
              fontSize: 11,
              fontWeight: FontWeight.w800,
              letterSpacing: 1.2,
            ),
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: SizedBox(
              height: 12,
              child: total == 0
                  ? Container(color: theme.surfaceVariant)
                  : Row(
                      children: [
                        if (study > 0)
                          Expanded(
                            flex: study,
                            child: Container(color: AppStatsColors.mint),
                          ),
                        if (entertainment > 0)
                          Expanded(
                            flex: entertainment,
                            child: Container(color: AppStatsColors.coral),
                          ),
                        if (other > 0)
                          Expanded(
                            flex: other,
                            child: Container(color: theme.textSub.withOpacity(0.4)),
                          ),
                      ],
                    ),
            ),
          ),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _legendDot(
                  theme, AppStatsColors.mint, 'Study ${formatMinutes(study)}'),
              _legendDot(theme, AppStatsColors.coral,
                  'Entertainment ${formatMinutes(entertainment)}'),
              _legendDot(theme, theme.textSub.withOpacity(0.6),
                  'Other ${formatMinutes(other)}'),
            ],
          ),
        ],
      ),
    );
  }

  Widget _legendDot(AppTheme theme, Color color, String label) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 5),
        Text(
          label,
          style: GoogleFonts.manrope(
            color: theme.textSub,
            fontSize: 11,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }

  Widget _buildTopAppsCard(AppTheme theme, DailyUsage u,
      Map<String, ParentAppLimit> limitsByPkg) {
    final maxMins = u.apps.isEmpty
        ? 1
        : u.apps
            .map((a) => a.minutes)
            .reduce((a, b) => a > b ? a : b)
            .clamp(1, 10000);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: theme.cardDecoration,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'TOP APPS',
            style: GoogleFonts.manrope(
              color: theme.textSub,
              fontSize: 11,
              fontWeight: FontWeight.w800,
              letterSpacing: 1.2,
            ),
          ),
          const SizedBox(height: 12),
          if (u.apps.isEmpty)
            Text(
              'No app usage recorded.',
              style: GoogleFonts.manrope(color: theme.textSub, fontSize: 13),
            )
          else
            ...u.apps.asMap().entries.map((entry) {
              final idx = entry.key;
              final app = entry.value;
              final lim = limitsByPkg[app.package];
              Color barColor = AppStatsColors.mint;
              if (lim != null) {
                final ratio = lim.dailyMinutes > 0
                    ? app.minutes / lim.dailyMinutes
                    : 1.0;
                if (lim.blocked ||
                    app.minutes >= lim.dailyMinutes ||
                    app.opens > lim.maxOpens) {
                  barColor = AppStatsColors.rose;
                } else if (ratio >= 0.8 ||
                    (lim.maxOpens > 0 && app.opens / lim.maxOpens >= 0.8)) {
                  barColor = AppStatsColors.yellow;
                } else {
                  barColor = AppStatsColors.mint;
                }
              }

              final avatarColor = _avatarColors[idx % _avatarColors.length];
              final letter =
                  app.label.isNotEmpty ? app.label[0].toUpperCase() : '?';
              final frac = lim != null && lim.dailyMinutes > 0
                  ? (app.minutes / lim.dailyMinutes).clamp(0.0, 1.0)
                  : (app.minutes / maxMins).clamp(0.0, 1.0);

              return Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 17,
                      backgroundColor: avatarColor.withOpacity(0.18),
                      child: Text(
                        letter,
                        style: GoogleFonts.epilogue(
                          color: avatarColor,
                          fontWeight: FontWeight.w800,
                          fontSize: 14,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: Text(
                                  app.label,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: GoogleFonts.manrope(
                                    color: theme.text,
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Text(
                                '${formatMinutes(app.minutes)} · ${app.opens} opens',
                                style: GoogleFonts.manrope(
                                  color: barColor,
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
                              backgroundColor: theme.surfaceVariant,
                              valueColor: AlwaysStoppedAnimation(barColor),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              );
            }),
        ],
      ),
    );
  }

  Widget _buildHourlyCard(AppTheme theme, DailyUsage u) {
    final maxH = u.hourly.isEmpty
        ? 1
        : u.hourly.reduce((a, b) => a > b ? a : b).clamp(1, 60);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: theme.cardDecoration,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'HOURLY ACTIVITY',
            style: GoogleFonts.manrope(
              color: theme.textSub,
              fontSize: 11,
              fontWeight: FontWeight.w800,
              letterSpacing: 1.2,
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 64,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: List.generate(24, (h) {
                final val = h < u.hourly.length ? u.hourly[h] : 0;
                final frac = (val / maxH).clamp(0.05, 1.0);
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
                              ? theme.surfaceVariant
                              : isLate
                                  ? AppStatsColors.yellow
                                  : AppStatsColors.coral,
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
              Text('12a',
                  style: GoogleFonts.manrope(
                      color: theme.textSub, fontSize: 10)),
              Text('6a',
                  style: GoogleFonts.manrope(
                      color: theme.textSub, fontSize: 10)),
              Text('12p',
                  style: GoogleFonts.manrope(
                      color: theme.textSub, fontSize: 10)),
              Text('6p',
                  style: GoogleFonts.manrope(
                      color: theme.textSub, fontSize: 10)),
              Text('11p',
                  style: GoogleFonts.manrope(
                      color: theme.textSub, fontSize: 10)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSevenDayChart(AppTheme theme, List<DailyUsage> weekDocs) {
    final byDate = {for (final d in weekDocs) d.date: d.totalScreenMinutes};
    final now = DateTime.now();
    final days = List.generate(7, (i) {
      final d = now.subtract(Duration(days: 6 - i));
      final key = FamilyService.todayDateKey(d);
      return MapEntry(d, byDate[key] ?? 0);
    });
    final maxVal = days
        .map((e) => e.value)
        .reduce((a, b) => a > b ? a : b)
        .clamp(1, 1440);
    const shortDays = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: theme.cardDecoration,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'LAST 7 DAYS',
            style: GoogleFonts.manrope(
              color: theme.textSub,
              fontSize: 11,
              fontWeight: FontWeight.w800,
              letterSpacing: 1.2,
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 92,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: days.map((entry) {
                final mins = entry.value;
                final frac = mins == 0 ? 0.06 : (mins / maxVal).clamp(0.1, 1.0);
                final label = shortDays[entry.key.weekday - 1];
                final isSelected = FamilyService.todayDateKey(entry.key) == dateKey;
                return Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      Text(
                        mins > 0 ? formatMinutes(mins) : '-',
                        style: GoogleFonts.manrope(
                          color: isSelected ? theme.text : theme.textSub,
                          fontSize: 10,
                          fontWeight:
                              isSelected ? FontWeight.w800 : FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Expanded(
                        child: Align(
                          alignment: Alignment.bottomCenter,
                          child: FractionallySizedBox(
                            heightFactor: frac,
                            child: Container(
                              width: 18,
                              decoration: BoxDecoration(
                                color: isSelected
                                    ? theme.accent
                                    : theme.surfaceHigh,
                                borderRadius: BorderRadius.circular(6),
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        label,
                        style: GoogleFonts.manrope(
                          color: isSelected ? theme.text : theme.textSub,
                          fontSize: 11,
                          fontWeight:
                              isSelected ? FontWeight.w900 : FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _emptyCard(AppTheme theme, String message, IconData icon) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: theme.cardDecoration,
      child: Column(
        children: [
          Icon(icon, size: 32, color: theme.textSub),
          const SizedBox(height: 10),
          Text(
            message,
            textAlign: TextAlign.center,
            style: GoogleFonts.manrope(color: theme.textSub, fontSize: 13),
          ),
        ],
      ),
    );
  }
}

class _HabitsTab extends StatelessWidget {
  final FamilyLink link;
  final DailyProgress? progress;

  const _HabitsTab({required this.link, required this.progress});

  @override
  Widget build(BuildContext context) {
    final theme = ThemeService.instance.current;
    final family = FamilyService.instance;

    return StreamBuilder<List<DailyProgress>>(
      stream: family.watchProgressWindow(link.id, days: 7),
      builder: (context, weekSnap) {
        final weekDocs = weekSnap.data ?? const <DailyProgress>[];
        final byDate = {for (final d in weekDocs) d.date: d.pct};
        final now = DateTime.now();
        const shortDays = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];

        return ListView(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 36),
          children: [
            if (progress == null)
              Container(
                padding: const EdgeInsets.all(24),
                decoration: theme.cardDecoration,
                child: Text(
                  'No habit progress shared yet.',
                  textAlign: TextAlign.center,
                  style: GoogleFonts.manrope(color: theme.textSub, fontSize: 13),
                ),
              )
            else ...[
              Row(
                children: [
                  Expanded(
                    child: _metricCard(
                      theme,
                      'CURRENT STREAK',
                      '${progress!.streak}d',
                      theme.accent,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _metricCard(
                      theme,
                      'BEST STREAK',
                      '${progress!.bestStreak}d',
                      AppStatsColors.mint,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: theme.cardDecoration,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          "TODAY'S HABITS",
                          style: GoogleFonts.manrope(
                            color: theme.textSub,
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 1.2,
                          ),
                        ),
                        Text(
                          '${progress!.habitsDone} / ${progress!.habitsTotal} done',
                          style: GoogleFonts.manrope(
                            color: theme.accent,
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    if (progress!.habits.isEmpty)
                      Text(
                        'No habits listed.',
                        style: GoogleFonts.manrope(
                            color: theme.textSub, fontSize: 13),
                      )
                    else
                      ...progress!.habits.map((h) => Container(
                            margin: const EdgeInsets.only(bottom: 8),
                            padding: const EdgeInsets.symmetric(
                                horizontal: 12, vertical: 10),
                            decoration: BoxDecoration(
                              color: theme.surfaceHigh,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Row(
                              children: [
                                Icon(
                                  h.done
                                      ? Icons.check_circle_rounded
                                      : Icons.radio_button_unchecked_rounded,
                                  size: 19,
                                  color: h.done
                                      ? AppStatsColors.mint
                                      : theme.textSub,
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    h.name,
                                    style: GoogleFonts.manrope(
                                      color: h.done
                                          ? theme.text
                                          : theme.textSub,
                                      fontSize: 13.5,
                                      fontWeight: h.done
                                          ? FontWeight.w700
                                          : FontWeight.w500,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          )),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: theme.cardDecoration,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '7-DAY COMPLETION',
                    style: GoogleFonts.manrope(
                      color: theme.textSub,
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.2,
                    ),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    height: 88,
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: List.generate(7, (i) {
                        final d = now.subtract(Duration(days: 6 - i));
                        final key = FamilyService.todayDateKey(d);
                        final pct = byDate[key] ?? 0;
                        final frac = pct == 0 ? 0.06 : (pct / 100.0).clamp(0.1, 1.0);
                        return Expanded(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              Text(
                                pct > 0 ? '$pct%' : '-',
                                style: GoogleFonts.manrope(
                                  color: theme.textSub,
                                  fontSize: 10,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Expanded(
                                child: Align(
                                  alignment: Alignment.bottomCenter,
                                  child: FractionallySizedBox(
                                    heightFactor: frac,
                                    child: Container(
                                      width: 18,
                                      decoration: BoxDecoration(
                                        color: pct == 0
                                            ? theme.surfaceVariant
                                            : AppStatsColors.mint,
                                        borderRadius: BorderRadius.circular(6),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                shortDays[d.weekday - 1],
                                style: GoogleFonts.manrope(
                                  color: theme.textSub,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        );
                      }),
                    ),
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _metricCard(
      AppTheme theme, String label, String value, Color accent) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: theme.cardDecoration,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: GoogleFonts.manrope(
              color: theme.textSub,
              fontSize: 10,
              fontWeight: FontWeight.w800,
              letterSpacing: 1.1,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            value,
            style: GoogleFonts.epilogue(
              color: accent,
              fontSize: 22,
              fontWeight: FontWeight.w900,
            ),
          ),
        ],
      ),
    );
  }
}

class _LimitsTab extends StatefulWidget {
  final FamilyLink link;
  final List<UsageAppEntry> knownApps;

  const _LimitsTab({required this.link, required this.knownApps});

  @override
  State<_LimitsTab> createState() => _LimitsTabState();
}

class _LimitsTabState extends State<_LimitsTab> {
  ({Color color, IconData icon}) _appVisualFor(UsageAppEntry app) {
    final lower = '${app.category} ${app.label} ${app.package}'.toLowerCase();
    if (lower.contains('video') ||
        lower.contains('youtube') ||
        lower.contains('netflix') ||
        lower.contains('reels')) {
      return (color: const Color(0xFFFF5E5B), icon: Icons.play_circle_fill_rounded);
    }
    if (lower.contains('social') ||
        lower.contains('instagram') ||
        lower.contains('whatsapp') ||
        lower.contains('snapchat') ||
        lower.contains('facebook')) {
      return (color: const Color(0xFFB388FF), icon: Icons.forum_rounded);
    }
    if (lower.contains('game') || lower.contains('pubg') || lower.contains('play')) {
      return (color: const Color(0xFF4ADE80), icon: Icons.sports_esports_rounded);
    }
    if (lower.contains('audio') || lower.contains('music') || lower.contains('spotify')) {
      return (color: const Color(0xFF38BDF8), icon: Icons.music_note_rounded);
    }
    if (lower.contains('prod') || lower.contains('docs') || lower.contains('study')) {
      return (color: const Color(0xFFFFB43C), icon: Icons.work_rounded);
    }
    return (color: const Color(0xFFFF906A), icon: Icons.apps_rounded);
  }

  Future<void> _showAddOrEditLimitDialog({ParentAppLimit? existing}) async {
    final theme = ThemeService.instance.current;
    final pkgCtrl = TextEditingController(text: existing?.packageName ?? '');
    final searchCtrl = TextEditingController();
    int dailyMinutes = existing?.dailyMinutes ?? 30;
    int maxOpens = existing?.maxOpens ?? 6;
    bool blocked = existing?.blocked ?? false;
    String? selectedPkg = existing?.packageName;
    String query = '';

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) {
          final filteredApps = widget.knownApps.where((a) {
            if (query.isEmpty) return true;
            final q = query.toLowerCase();
            return a.label.toLowerCase().contains(q) ||
                a.package.toLowerCase().contains(q);
          }).toList();

          return DraggableScrollableSheet(
            initialChildSize: existing == null ? 0.86 : 0.62,
            minChildSize: 0.48,
            maxChildSize: 0.94,
            expand: false,
            builder: (_, scrollCtrl) => Container(
              decoration: BoxDecoration(
                color: theme.surface,
                borderRadius:
                    const BorderRadius.vertical(top: Radius.circular(28)),
                border: Border(top: BorderSide(color: theme.hairline)),
              ),
              padding: EdgeInsets.fromLTRB(
                20,
                12,
                20,
                MediaQuery.of(ctx).viewInsets.bottom + 20,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: theme.textSub.withOpacity(0.35),
                        borderRadius: BorderRadius.circular(999),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: theme.accent.withOpacity(0.14),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(
                          Icons.shield_rounded,
                          color: theme.accent,
                          size: 22,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              existing != null
                                  ? 'Edit App Limit'
                                  : 'Control ${widget.link.childName}\'s Apps',
                              style: GoogleFonts.epilogue(
                                color: theme.text,
                                fontSize: 18,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                            Text(
                              'Synced automatically when their phone is online',
                              style: GoogleFonts.manrope(
                                color: theme.textSub,
                                fontSize: 11.5,
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        onPressed: () => Navigator.of(ctx).pop(),
                        icon: Icon(Icons.close_rounded, color: theme.textSub),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Expanded(
                    child: ListView(
                      controller: scrollCtrl,
                      children: [
                        if (existing == null && widget.knownApps.isNotEmpty) ...[
                          TextField(
                            controller: searchCtrl,
                            style: GoogleFonts.manrope(
                              color: theme.text,
                              fontSize: 13.5,
                            ),
                            onChanged: (v) =>
                                setSheetState(() => query = v.trim()),
                            decoration: InputDecoration(
                              hintText:
                                  'Search ${widget.link.childName}\'s apps...',
                              hintStyle: GoogleFonts.manrope(
                                color: theme.textSub,
                                fontSize: 13,
                              ),
                              prefixIcon: Icon(
                                Icons.search_rounded,
                                color: theme.accent,
                                size: 20,
                              ),
                              filled: true,
                              fillColor: theme.cardBg,
                              isDense: true,
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 12,
                              ),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(14),
                                borderSide: BorderSide(color: theme.hairline),
                              ),
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(14),
                                borderSide: BorderSide(color: theme.hairline),
                              ),
                            ),
                          ),
                          const SizedBox(height: 10),
                          ...filteredApps.map((a) {
                            final visual = _appVisualFor(a);
                            final isSelected = selectedPkg == a.package;
                            return Container(
                              margin: const EdgeInsets.only(bottom: 8),
                              decoration: BoxDecoration(
                                color: isSelected
                                    ? visual.color.withOpacity(0.12)
                                    : theme.cardBg,
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(
                                  color: isSelected
                                      ? visual.color
                                      : theme.hairline,
                                  width: isSelected ? 1.4 : 1.0,
                                ),
                              ),
                              child: Material(
                                color: Colors.transparent,
                                borderRadius: BorderRadius.circular(16),
                                child: InkWell(
                                  borderRadius: BorderRadius.circular(16),
                                  onTap: () {
                                    setSheetState(() {
                                      selectedPkg = a.package;
                                      pkgCtrl.text = a.package;
                                    });
                                  },
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 11,
                                    ),
                                    child: Row(
                                      children: [
                                        Container(
                                          width: 42,
                                          height: 42,
                                          decoration: BoxDecoration(
                                            color: visual.color.withOpacity(0.18),
                                            borderRadius:
                                                BorderRadius.circular(12),
                                            border: Border.all(
                                              color:
                                                  visual.color.withOpacity(0.4),
                                            ),
                                          ),
                                          child: Icon(
                                            visual.icon,
                                            color: visual.color,
                                            size: 22,
                                          ),
                                        ),
                                        const SizedBox(width: 12),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                a.label,
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: GoogleFonts.manrope(
                                                  color: theme.text,
                                                  fontSize: 14,
                                                  fontWeight: FontWeight.w800,
                                                ),
                                              ),
                                              Text(
                                                '${a.minutes}m used · ${a.opens} opens · ${a.category}',
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: GoogleFonts.manrope(
                                                  color: theme.textSub,
                                                  fontSize: 11.5,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                        Icon(
                                          isSelected
                                              ? Icons.check_circle_rounded
                                              : Icons.radio_button_unchecked_rounded,
                                          color: isSelected
                                              ? visual.color
                                              : theme.textSub.withOpacity(0.5),
                                          size: 22,
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            );
                          }),
                          const SizedBox(height: 10),
                        ],
                        TextField(
                          controller: pkgCtrl,
                          readOnly: existing != null,
                          style: GoogleFonts.manrope(
                            color: theme.text,
                            fontSize: 13,
                          ),
                          decoration: InputDecoration(
                            labelText: 'App package name',
                            hintText: 'com.instagram.android',
                            labelStyle:
                                GoogleFonts.manrope(color: theme.textSub),
                            filled: true,
                            fillColor: theme.cardBg,
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                              borderSide: BorderSide(color: theme.hairline),
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                              borderSide: BorderSide(color: theme.hairline),
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),
                        Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: theme.cardBg,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: theme.hairline),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    'Daily time limit',
                                    style: GoogleFonts.manrope(
                                      color: theme.text,
                                      fontWeight: FontWeight.w700,
                                      fontSize: 13.5,
                                    ),
                                  ),
                                  Text(
                                    '$dailyMinutes min',
                                    style: GoogleFonts.epilogue(
                                      color: theme.accent,
                                      fontWeight: FontWeight.w900,
                                      fontSize: 15,
                                    ),
                                  ),
                                ],
                              ),
                              Slider(
                                value: dailyMinutes.toDouble().clamp(5, 240),
                                min: 5,
                                max: 240,
                                divisions: 47,
                                activeColor: theme.accent,
                                onChanged: (v) => setSheetState(
                                    () => dailyMinutes = v.round()),
                              ),
                              const SizedBox(height: 6),
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    'Max opens per day',
                                    style: GoogleFonts.manrope(
                                      color: theme.text,
                                      fontWeight: FontWeight.w700,
                                      fontSize: 13.5,
                                    ),
                                  ),
                                  Text(
                                    '$maxOpens opens',
                                    style: GoogleFonts.epilogue(
                                      color: theme.accent,
                                      fontWeight: FontWeight.w900,
                                      fontSize: 15,
                                    ),
                                  ),
                                ],
                              ),
                              Slider(
                                value: maxOpens.toDouble().clamp(1, 30),
                                min: 1,
                                max: 30,
                                divisions: 29,
                                activeColor: theme.accent,
                                onChanged: (v) =>
                                    setSheetState(() => maxOpens = v.round()),
                              ),
                              const Divider(),
                              SwitchListTile.adaptive(
                                contentPadding: EdgeInsets.zero,
                                activeColor: AppStatsColors.rose,
                                title: Text(
                                  'Always block this app',
                                  style: GoogleFonts.manrope(
                                    color: theme.text,
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                subtitle: Text(
                                  'Blocks immediately regardless of time used',
                                  style: GoogleFonts.manrope(
                                    color: theme.textSub,
                                    fontSize: 11.5,
                                  ),
                                ),
                                value: blocked,
                                onChanged: (v) =>
                                    setSheetState(() => blocked = v),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: theme.accent,
                        foregroundColor: theme.onAccent,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      onPressed: () async {
                        final pkg = pkgCtrl.text.trim();
                        if (pkg.isEmpty) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content:
                                  Text('Select an app or enter a package name.'),
                            ),
                          );
                          return;
                        }
                        Navigator.of(ctx).pop();
                        await FamilyService.instance.setChildAppLimit(
                          widget.link.id,
                          pkg,
                          dailyMinutes: dailyMinutes,
                          maxOpens: maxOpens,
                          blocked: blocked,
                        );
                      },
                      child: Text(
                        blocked
                            ? 'Block This App'
                            : 'Save Limit ($dailyMinutes min/day)',
                        style: GoogleFonts.manrope(
                          fontWeight: FontWeight.w900,
                          fontSize: 14,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Future<void> _showStudyHoursDialog(StudySettings current) async {
    final theme = ThemeService.instance.current;
    bool enabled = current.enabled;
    String start = current.start;
    String end = current.end;
    final selectedPkgs = current.blockedPackages.toSet();

    TimeOfDay parseTod(String hhmm) {
      final parts = hhmm.split(':');
      final h = int.tryParse(parts.elementAtOrNull(0) ?? '') ?? 18;
      final m = int.tryParse(parts.elementAtOrNull(1) ?? '') ?? 0;
      return TimeOfDay(hour: h.clamp(0, 23), minute: m.clamp(0, 59));
    }

    String fmtTod(TimeOfDay t) =>
        '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          backgroundColor: theme.cardBg,
          title: Text(
            'Study Hours',
            style: GoogleFonts.epilogue(
              color: theme.text,
              fontWeight: FontWeight.w800,
            ),
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SwitchListTile.adaptive(
                  contentPadding: EdgeInsets.zero,
                  activeColor: theme.accent,
                  title: Text(
                    'Enable study hours',
                    style: GoogleFonts.manrope(
                      color: theme.text,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  value: enabled,
                  onChanged: (v) => setDialogState(() => enabled = v),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () async {
                          final picked = await showTimePicker(
                            context: ctx,
                            initialTime: parseTod(start),
                          );
                          if (picked != null) {
                            setDialogState(() => start = fmtTod(picked));
                          }
                        },
                        child: Text('Start: $start',
                            style: GoogleFonts.manrope(color: theme.text)),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () async {
                          final picked = await showTimePicker(
                            context: ctx,
                            initialTime: parseTod(end),
                          );
                          if (picked != null) {
                            setDialogState(() => end = fmtTod(picked));
                          }
                        },
                        child: Text('End: $end',
                            style: GoogleFonts.manrope(color: theme.text)),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  'Apps blocked during study hours:',
                  style: GoogleFonts.manrope(
                    color: theme.textSub,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 6),
                if (widget.knownApps.isEmpty)
                  Text(
                    'No apps detected yet.',
                    style: GoogleFonts.manrope(
                        color: theme.textSub, fontSize: 12),
                  )
                else
                  ...widget.knownApps.map((a) => CheckboxListTile(
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                        activeColor: theme.accent,
                        title: Text(a.label,
                            style: GoogleFonts.manrope(
                                color: theme.text, fontSize: 13)),
                        value: selectedPkgs.contains(a.package),
                        onChanged: (checked) {
                          setDialogState(() {
                            if (checked == true) {
                              selectedPkgs.add(a.package);
                            } else {
                              selectedPkgs.remove(a.package);
                            }
                          });
                        },
                      )),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: Text('Cancel',
                  style: GoogleFonts.manrope(color: theme.textSub)),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: theme.accent,
                foregroundColor: theme.onAccent,
              ),
              onPressed: () async {
                Navigator.of(ctx).pop();
                await FamilyService.instance.setStudySettings(
                  widget.link.id,
                  StudySettings(
                    enabled: enabled,
                    start: start,
                    end: end,
                    blockedPackages: selectedPkgs.toList(),
                  ),
                );
              },
              child: Text('Save',
                  style: GoogleFonts.manrope(fontWeight: FontWeight.w800)),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = ThemeService.instance.current;
    final family = FamilyService.instance;

    return StreamBuilder<List<ParentAppLimit>>(
      stream: family.watchLimits(widget.link.id),
      builder: (context, limitsSnap) {
        return StreamBuilder<StudySettings>(
          stream: family.watchStudySettings(widget.link.id),
          builder: (context, studySnap) {
            return StreamBuilder<LimitsAck?>(
              stream: family.watchLimitsAck(widget.link.id),
              builder: (context, ackSnap) {
                final limits = limitsSnap.data ?? const <ParentAppLimit>[];
                final study = studySnap.data ?? const StudySettings();
                final ack = ackSnap.data;
                final labelsByPkg = {
                  for (final a in widget.knownApps) a.package: a.label,
                };

                Widget buildSyncPill(bool applied) {
                  final color =
                      applied ? AppStatsColors.mint : AppStatsColors.yellow;
                  return Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                    decoration: BoxDecoration(
                      color: color.withOpacity(0.14),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      applied ? 'Applied' : 'Waiting for device',
                      style: GoogleFonts.manrope(
                        color: color,
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  );
                }

                return ListView(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 36),
                  children: [
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: theme.cardDecoration,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: Text(
                                  'STUDY HOURS',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: GoogleFonts.manrope(
                                    color: theme.textSub,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: 1.2,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              TextButton(
                                onPressed: () => _showStudyHoursDialog(study),
                                child: Text(
                                  'Configure',
                                  style: GoogleFonts.manrope(
                                    color: theme.accent,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      study.enabled
                                          ? '${study.start} – ${study.end}'
                                          : 'Not active',
                                      style: GoogleFonts.epilogue(
                                        color: study.enabled
                                            ? theme.text
                                            : theme.textSub,
                                        fontSize: 17,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      study.enabled
                                          ? '${study.blockedPackages.length} apps blocked automatically'
                                          : 'Tap Configure to set daily study hours',
                                      style: theme.caption,
                                    ),
                                  ],
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 10, vertical: 4),
                                decoration: BoxDecoration(
                                  color: (study.enabled
                                          ? AppStatsColors.mint
                                          : theme.surfaceHigh)
                                      .withOpacity(study.enabled ? 0.16 : 1),
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: Text(
                                  study.enabled ? 'ON' : 'OFF',
                                  style: GoogleFonts.manrope(
                                    color: study.enabled
                                        ? AppStatsColors.mint
                                        : theme.textSub,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          if (study.enabled) ...[
                            const SizedBox(height: 8),
                            buildSyncPill(ack?.studyEnabled == true),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: theme.cardDecoration,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Text(
                              'APP LIMITS',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: GoogleFonts.manrope(
                                color: theme.textSub,
                                fontSize: 11,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 1.2,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          ElevatedButton.icon(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: theme.accent,
                              foregroundColor: theme.onAccent,
                              elevation: 0,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 12, vertical: 8),
                            ),
                            onPressed: () => _showAddOrEditLimitDialog(),
                            icon: const Icon(Icons.add_rounded, size: 16),
                            label: Text('Add limit',
                                style: GoogleFonts.manrope(
                                    fontWeight: FontWeight.w800, fontSize: 12)),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      if (limits.isEmpty)
                        Text(
                          'No app limits set yet. Changes sync straight to ${widget.link.childName}\'s Shield.',
                          style: GoogleFonts.manrope(
                              color: theme.textSub, fontSize: 13),
                        )
                      else
                        ...limits.map((lim) {
                          final displayLabel =
                              labelsByPkg[lim.packageName] ?? lim.packageName;
                          final badgeLetter = displayLabel.isNotEmpty
                              ? displayLabel[0].toUpperCase()
                              : '?';
                          return Container(
                            margin: const EdgeInsets.only(bottom: 8),
                            padding: const EdgeInsets.symmetric(
                                horizontal: 12, vertical: 10),
                            decoration: BoxDecoration(
                              color: theme.surfaceHigh,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Row(
                              children: [
                                Container(
                                  width: 34,
                                  height: 34,
                                  alignment: Alignment.center,
                                  decoration: BoxDecoration(
                                    color: theme.surface,
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Text(
                                    badgeLetter,
                                    style: GoogleFonts.epilogue(
                                      color: lim.blocked
                                          ? AppStatsColors.rose
                                          : theme.accent,
                                      fontWeight: FontWeight.w900,
                                      fontSize: 14,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        displayLabel,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: GoogleFonts.manrope(
                                          color: theme.text,
                                          fontWeight: FontWeight.w700,
                                          fontSize: 13.5,
                                        ),
                                      ),
                                      const SizedBox(height: 1),
                                      Text(
                                        lim.blocked
                                            ? 'Always blocked'
                                            : '${lim.dailyMinutes}m / day · ${lim.maxOpens} opens',
                                        style: GoogleFonts.manrope(
                                          color: lim.blocked
                                              ? AppStatsColors.rose
                                              : theme.textSub,
                                          fontSize: 12,
                                          fontWeight: lim.blocked
                                              ? FontWeight.w700
                                              : FontWeight.w500,
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      buildSyncPill(
                                        FamilyService.isLimitAppliedByAck(
                                          lim,
                                          ack,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                IconButton(
                                  visualDensity: VisualDensity.compact,
                                  icon: Icon(Icons.edit_outlined,
                                      color: theme.accent, size: 18),
                                  onPressed: () =>
                                      _showAddOrEditLimitDialog(existing: lim),
                                ),
                                IconButton(
                                  visualDensity: VisualDensity.compact,
                                  icon: const Icon(Icons.delete_outline_rounded,
                                      color: AppStatsColors.rose, size: 18),
                                  onPressed: () => family.deleteChildAppLimit(
                                    widget.link.id,
                                    lim.packageName,
                                  ),
                                ),
                              ],
                            ),
                          );
                        }),
                    ],
                  ),
                ),
              ],
            );
              },
            );
          },
        );
      },
    );
  }
}
