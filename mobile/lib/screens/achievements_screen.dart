import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../services/theme_service.dart';
import '../widgets/brand_header.dart';
import 'settings_screen.dart';

class BadgeItem {
  final String title;
  final String desc;
  final String icon;
  final bool isUnlocked;

  BadgeItem({
    required this.title,
    required this.desc,
    required this.icon,
    required this.isUnlocked,
  });
}

class LeaguePlayer {
  final String name;
  final int streak;
  final bool isYou;
  final int rank;

  LeaguePlayer({
    required this.name,
    required this.streak,
    required this.isYou,
    required this.rank,
  });
}

class GlobalLegend {
  final String name;
  final String level;
  final String rank;
  final Color accentColor;

  GlobalLegend({
    required this.name,
    required this.level,
    required this.rank,
    required this.accentColor,
  });
}

class AchievementsScreen extends StatelessWidget {
  const AchievementsScreen({super.key});

  void _showBadgeDialog(BuildContext context, BadgeItem badge, AppTheme theme) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: theme.cardBg,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                color: badge.isUnlocked ? theme.primary.withOpacity(0.18) : theme.surfaceVariant,
                shape: BoxShape.circle,
                border: Border.all(color: badge.isUnlocked ? theme.primary : Colors.transparent, width: 2),
              ),
              alignment: Alignment.center,
              child: Text(badge.icon, style: const TextStyle(fontSize: 32)),
            ),
            const SizedBox(height: 16),
            Text(badge.title, style: GoogleFonts.epilogue(fontSize: 20, fontWeight: FontWeight.w900, color: theme.text)),
            const SizedBox(height: 6),
            Text(
              badge.desc,
              textAlign: TextAlign.center,
              style: GoogleFonts.manrope(fontSize: 13, color: theme.textSub),
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: badge.isUnlocked ? theme.primary.withOpacity(0.15) : theme.surfaceVariant,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                badge.isUnlocked ? '✓ UNLOCKED' : '🔒 LOCKED',
                style: GoogleFonts.manrope(
                  fontSize: 11,
                  fontWeight: FontWeight.w900,
                  color: badge.isUnlocked ? theme.primary : theme.textSub,
                ),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text('CLOSE', style: TextStyle(color: theme.primary, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final List<BadgeItem> badges = [
      BadgeItem(title: 'Streak Lord', desc: '7 day streak', icon: '🔥', isUnlocked: true),
      BadgeItem(title: 'Habit King', desc: '21 day streak', icon: '👑', isUnlocked: false),
      BadgeItem(title: 'Diamond Mind', desc: '30 day streak', icon: '💎', isUnlocked: false),
      BadgeItem(title: 'Elite Mode', desc: '45 day streak', icon: '🚀', isUnlocked: true),
      BadgeItem(title: 'Focus Beast', desc: '10h focus/week', icon: '⚡', isUnlocked: true),
      BadgeItem(title: 'Deep Worker', desc: '50h total focus', icon: '🧠', isUnlocked: false),
      BadgeItem(title: 'Century', desc: '100 habits done', icon: '✅', isUnlocked: false),
      BadgeItem(title: 'Perfect Week', desc: '7 days 100%', icon: '🌟', isUnlocked: false),
      BadgeItem(title: 'Shielded', desc: '30 blocks', icon: '🛡️', isUnlocked: true),
    ];

    final List<LeaguePlayer> league = [
      LeaguePlayer(name: 'You', streak: 12, isYou: true, rank: 1),
      LeaguePlayer(name: 'Sarah', streak: 10, isYou: false, rank: 2),
      LeaguePlayer(name: 'Marcus', streak: 8, isYou: false, rank: 3),
      LeaguePlayer(name: 'Elena', streak: 6, isYou: false, rank: 4),
      LeaguePlayer(name: 'David', streak: 4, isYou: false, rank: 5),
    ];

    return AnimatedBuilder(
      animation: ThemeService.instance,
      builder: (context, _) {
        final theme = ThemeService.instance.current;

        final List<GlobalLegend> legends = [
          GlobalLegend(name: 'Sara', level: 'Level 8', rank: '#1', accentColor: theme.primary),
          GlobalLegend(name: 'John', level: 'Level 7', rank: '#2', accentColor: theme.secondary),
          GlobalLegend(name: 'Alex', level: 'Level 6', rank: '#3', accentColor: theme.tertiary),
        ];

        return Scaffold(
          backgroundColor: theme.bg,
          appBar: AppBar(
            title: const BrandHeaderTitle(),
            backgroundColor: Colors.transparent,
            elevation: 0,
            actions: [
              BrandPmAvatarButton(
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const SettingsScreen()),
                  );
                },
              ),
            ],
          ),
          body: ListView(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
            children: [
              Text(
                'MOMENTUM IDENTITY',
                style: GoogleFonts.manrope(
                  color: theme.textSub,
                  fontSize: 11,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1.5,
                ),
              ),
              const SizedBox(height: 4),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Your',
                    style: GoogleFonts.epilogue(
                      fontSize: 44,
                      fontWeight: FontWeight.w900,
                      height: 1.05,
                      letterSpacing: -1.5,
                      color: theme.text,
                    ),
                  ),
                  Text(
                    'Achievements',
                    style: GoogleFonts.epilogue(
                      fontSize: 44,
                      fontWeight: FontWeight.w900,
                      height: 1.05,
                      letterSpacing: -1.5,
                      color: theme.primary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // Quote Card with primary accent
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                decoration: BoxDecoration(
                  color: theme.primary.withOpacity(0.06),
                  borderRadius: const BorderRadius.horizontal(right: Radius.circular(12)),
                  border: Border(
                    left: BorderSide(color: theme.primary, width: 3),
                  ),
                ),
                child: Text(
                  '"Victory is not a single event. It is a compounding daily habit."',
                  style: GoogleFonts.manrope(
                    fontSize: 12,
                    fontStyle: FontStyle.italic,
                    fontWeight: FontWeight.w600,
                    color: theme.textSub,
                    height: 1.5,
                  ),
                ),
              ),
              const SizedBox(height: 20),

              // Momentum Score Hero Card
              Container(
                padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 20),
                decoration: BoxDecoration(
                  color: theme.cardBg,
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: theme.primary.withOpacity(0.3)),
                  boxShadow: [
                    BoxShadow(color: theme.primary.withOpacity(0.08), blurRadius: 24, spreadRadius: 2),
                  ],
                ),
                child: Column(
                  children: [
                    Text(
                      'MOMENTUM SCORE',
                      style: GoogleFonts.manrope(color: theme.textSub, fontSize: 10, fontWeight: FontWeight.w900, letterSpacing: 1.5),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      '84',
                      style: GoogleFonts.epilogue(fontSize: 64, fontWeight: FontWeight.w900, color: theme.primary, height: 1.0),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'DISCIPLINED BUILDER',
                      style: GoogleFonts.manrope(color: theme.text.withOpacity(0.7), fontSize: 11, fontWeight: FontWeight.bold, letterSpacing: 2.0),
                    ),
                    const SizedBox(height: 18),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: LinearProgressIndicator(
                        value: 0.84,
                        minHeight: 8,
                        backgroundColor: theme.surfaceVariant,
                        valueColor: AlwaysStoppedAnimation<Color>(theme.primary),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('+12 pts this week', style: GoogleFonts.manrope(color: theme.primary, fontSize: 11, fontWeight: FontWeight.bold)),
                        Text('Next tier at 90', style: GoogleFonts.manrope(color: theme.textSub, fontSize: 11)),
                      ],
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 14),

              // 3 Stats row
              Row(
                children: [
                  _buildMiniCard('12d', 'Streak', theme.primary, theme),
                  const SizedBox(width: 10),
                  _buildMiniCard('3/6', 'Badges', theme.secondary, theme),
                  const SizedBox(width: 10),
                  _buildMiniCard('L2', 'Level', theme.tertiary, theme),
                ],
              ),

              const SizedBox(height: 24),

              // Level Forge
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: theme.cardBg,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: theme.border.withOpacity(0.3)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('LEVEL FORGE', style: GoogleFonts.manrope(fontSize: 10, fontWeight: FontWeight.w900, color: theme.textSub, letterSpacing: 1.2)),
                        const SizedBox(height: 4),
                        Text('Level 2', style: GoogleFonts.epilogue(fontSize: 26, fontWeight: FontWeight.w900, color: theme.primary)),
                      ],
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text('NEXT', style: GoogleFonts.manrope(fontSize: 10, fontWeight: FontWeight.w900, color: theme.textSub)),
                        const SizedBox(height: 4),
                        Text('Level 3', style: GoogleFonts.epilogue(fontSize: 22, fontWeight: FontWeight.w900, color: theme.text)),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text('Levels unlock as streak milestones are cleared.', style: GoogleFonts.manrope(fontSize: 11, color: theme.textSub)),
                const SizedBox(height: 14),
                ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: LinearProgressIndicator(
                    value: 0.65,
                    minHeight: 8,
                    backgroundColor: theme.surfaceVariant,
                    valueColor: AlwaysStoppedAnimation<Color>(theme.primary),
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('12 / 14 streak days', style: GoogleFonts.manrope(color: theme.primary, fontSize: 11, fontWeight: FontWeight.bold)),
                    Text('2 days to next level', style: GoogleFonts.manrope(color: theme.textSub, fontSize: 11)),
                  ],
                ),
              ],
            ),
          ),

          const SizedBox(height: 24),

          // ── YOUR RIVAL SECTION ──
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: theme.cardBg,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: theme.border.withOpacity(0.3)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('YOUR RIVAL', style: GoogleFonts.manrope(fontSize: 11, fontWeight: FontWeight.w900, color: theme.textSub, letterSpacing: 1.2)),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        color: theme.primary,
                        shape: BoxShape.circle,
                      ),
                      alignment: Alignment.center,
                      child: Text('A', style: GoogleFonts.epilogue(fontWeight: FontWeight.w900, color: theme.primaryDark, fontSize: 18)),
                    ),
                    const SizedBox(width: 14),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Aman', style: GoogleFonts.manrope(fontWeight: FontWeight.w900, fontSize: 15, color: theme.text)),
                        const SizedBox(height: 2),
                        Text('Level 2 · 🔥 10 streak', style: GoogleFonts.manrope(fontSize: 12, color: theme.textSub)),
                      ],
                    ),
                    const Spacer(),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text('+2', style: GoogleFonts.epilogue(fontWeight: FontWeight.w900, fontSize: 16, color: theme.primary)),
                        Text('ahead', style: GoogleFonts.manrope(fontSize: 11, color: theme.textSub)),
                      ],
                    ),
                  ],
                ),
              ],
            ),
          ),

          const SizedBox(height: 28),

          // ── MOMENTUM ARENA (LEAGUE) ──
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: theme.cardBg,
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: theme.primary.withOpacity(0.35)),
              boxShadow: [
                BoxShadow(color: theme.primary.withOpacity(0.06), blurRadius: 20),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('YOUR LEAGUE', style: GoogleFonts.manrope(fontSize: 11, fontWeight: FontWeight.w900, color: theme.textSub, letterSpacing: 1.2)),
                const SizedBox(height: 4),
                Text('Momentum Arena', style: GoogleFonts.epilogue(fontSize: 24, fontWeight: FontWeight.w900, color: theme.text)),
                const SizedBox(height: 20),

                // Podium (2nd, 1st, 3rd)
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    // 2nd Place: Sarah
                    _buildPodiumUser(name: 'Sarah', streak: 10, place: 2, height: 44, isYou: false, theme: theme),
                    // 1st Place: You
                    _buildPodiumUser(name: 'You', streak: 12, place: 1, height: 56, isYou: true, theme: theme),
                    // 3rd Place: Marcus
                    _buildPodiumUser(name: 'Marcus', streak: 8, place: 3, height: 40, isYou: false, theme: theme),
                  ],
                ),

                const SizedBox(height: 24),

                // League Table List
                Column(
                  children: league.map((player) {
                    return Container(
                      margin: const EdgeInsets.only(bottom: 8),
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                      decoration: BoxDecoration(
                        color: player.isYou ? theme.primary.withOpacity(0.12) : theme.surfaceVariant,
                        borderRadius: BorderRadius.circular(14),
                        border: player.isYou ? Border.all(color: theme.primary.withOpacity(0.4)) : null,
                      ),
                      child: Row(
                        children: [
                          Text(
                            '#${player.rank}',
                            style: GoogleFonts.manrope(
                              fontWeight: FontWeight.w900,
                              fontSize: 12,
                              color: player.isYou ? theme.primary : theme.textSub,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Container(
                            width: 32,
                            height: 32,
                            decoration: BoxDecoration(
                              color: player.isYou ? theme.primary : theme.cardHighBg,
                              shape: BoxShape.circle,
                            ),
                            alignment: Alignment.center,
                            child: Text(
                              player.name[0],
                              style: TextStyle(
                                fontWeight: FontWeight.w900,
                                color: player.isYou ? theme.primaryDark : theme.text,
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Text(
                            player.name,
                            style: GoogleFonts.manrope(
                              fontWeight: FontWeight.w900,
                              fontSize: 14,
                              color: player.isYou ? theme.primary : theme.text,
                            ),
                          ),
                          const Spacer(),
                          Text(
                            '🔥 ${player.streak}',
                            style: GoogleFonts.manrope(
                              fontWeight: FontWeight.w900,
                              fontSize: 13,
                              color: player.isYou ? theme.primary : theme.textSub,
                            ),
                          ),
                        ],
                      ),
                    );
                  }).toList(),
                ),
              ],
            ),
          ),

          const SizedBox(height: 24),

          // ── GLOBAL LEGENDS ──
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: theme.cardBg,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: theme.border.withOpacity(0.3)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('GLOBAL LEGENDS', style: GoogleFonts.manrope(fontSize: 11, fontWeight: FontWeight.w900, color: theme.textSub, letterSpacing: 1.2)),
                const SizedBox(height: 4),
                Text('Top Momentum Players', style: GoogleFonts.epilogue(fontSize: 20, fontWeight: FontWeight.w900, color: theme.text)),
                const SizedBox(height: 16),
                Row(
                  children: legends.map((lg) {
                    return Expanded(
                      child: Container(
                        margin: const EdgeInsets.symmetric(horizontal: 4),
                        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
                        decoration: BoxDecoration(
                          color: theme.surfaceVariant,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: lg.accentColor.withOpacity(0.3)),
                        ),
                        child: Column(
                          children: [
                            Text(lg.rank, style: GoogleFonts.epilogue(fontWeight: FontWeight.w900, fontSize: 13, color: lg.accentColor)),
                            const SizedBox(height: 6),
                            Container(
                              width: 36,
                              height: 36,
                              decoration: BoxDecoration(
                                color: lg.accentColor.withOpacity(0.2),
                                shape: BoxShape.circle,
                              ),
                              alignment: Alignment.center,
                              child: Text(lg.name[0], style: TextStyle(fontWeight: FontWeight.w900, color: lg.accentColor)),
                            ),
                            const SizedBox(height: 6),
                            Text(lg.name, style: GoogleFonts.manrope(fontWeight: FontWeight.bold, fontSize: 13, color: theme.text)),
                            const SizedBox(height: 2),
                            Text(lg.level, style: GoogleFonts.manrope(fontSize: 10, color: theme.textSub)),
                          ],
                        ),
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 12),
                Text(
                  'Your League stays focused on same-level competition. Global Legends are here for long-term inspiration only.',
                  style: GoogleFonts.manrope(fontSize: 11, color: theme.textSub, height: 1.4),
                ),
              ],
            ),
          ),

          const SizedBox(height: 24),

          // Badges Grid (Interactive Dialog on tap)
          Text(
            'BADGE VAULT',
            style: GoogleFonts.manrope(color: theme.textSub, fontSize: 11, fontWeight: FontWeight.w900, letterSpacing: 1.2),
          ),
          const SizedBox(height: 12),

          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 3,
              crossAxisSpacing: 10,
              mainAxisSpacing: 10,
              childAspectRatio: 0.78,
            ),
            itemCount: badges.length,
            itemBuilder: (context, i) {
              final b = badges[i];
              return GestureDetector(
                onTap: () => _showBadgeDialog(context, b, theme),
                child: AnimatedOpacity(
                  duration: const Duration(milliseconds: 200),
                  opacity: b.isUnlocked ? 1.0 : 0.45,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
                    decoration: BoxDecoration(
                      color: b.isUnlocked ? theme.primary.withOpacity(0.12) : theme.surfaceVariant,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(
                        color: b.isUnlocked ? theme.primary.withOpacity(0.35) : theme.border.withOpacity(0.25),
                      ),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          b.icon,
                          style: const TextStyle(fontSize: 28),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          b.title,
                          style: GoogleFonts.manrope(
                            fontWeight: FontWeight.w900,
                            fontSize: 11.5,
                            color: theme.text,
                          ),
                          textAlign: TextAlign.center,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 3),
                        Text(
                          b.desc,
                          style: GoogleFonts.manrope(
                            fontSize: 9.5,
                            color: theme.textSub,
                          ),
                          textAlign: TextAlign.center,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        if (!b.isUnlocked) ...[
                          const SizedBox(height: 4),
                          Text(
                            '🔒 Locked',
                            style: GoogleFonts.manrope(
                              fontSize: 9,
                              fontWeight: FontWeight.w700,
                              color: theme.textSub,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              );
            },
          ),

          const SizedBox(height: 24),

          // AI Motivation Card
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: theme.cardBg,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: theme.primary.withOpacity(0.2)),
            ),
            child: Row(
              children: [
                Icon(Icons.auto_awesome, color: theme.primary, size: 24),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    "You're outperforming 85% of peers this week. Keep compounding your daily wins!",
                    style: GoogleFonts.manrope(
                      color: theme.textSub,
                      fontSize: 12,
                      height: 1.45,
                    ),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 40),
        ],
      ),
    );
      },
    );
  }

  Widget _buildPodiumUser({
    required String name,
    required int streak,
    required int place,
    required double height,
    required bool isYou,
    required AppTheme theme,
  }) {
    return Column(
      children: [
        Container(
          width: height,
          height: height,
          decoration: BoxDecoration(
            color: isYou ? theme.primary.withOpacity(0.2) : theme.surfaceVariant,
            shape: BoxShape.circle,
            border: isYou ? Border.all(color: theme.primary, width: 2) : null,
          ),
          alignment: Alignment.center,
          child: Text(
            name[0],
            style: GoogleFonts.epilogue(
              fontWeight: FontWeight.w900,
              color: isYou ? theme.primary : theme.text,
              fontSize: isYou ? 20 : 16,
            ),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          name,
          style: GoogleFonts.manrope(
            fontSize: 12,
            fontWeight: isYou ? FontWeight.w900 : FontWeight.bold,
            color: isYou ? theme.primary : theme.text,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          '🔥 $streak',
          style: GoogleFonts.manrope(fontSize: 11, color: theme.textSub),
        ),
      ],
    );
  }

  Widget _buildMiniCard(String val, String label, Color color, AppTheme theme) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
          color: theme.cardBg,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: theme.border.withOpacity(0.3)),
        ),
        child: Column(
          children: [
            Text(val, style: GoogleFonts.epilogue(fontSize: 22, fontWeight: FontWeight.w900, color: color)),
            const SizedBox(height: 4),
            Text(label.toUpperCase(), style: GoogleFonts.manrope(fontSize: 9, fontWeight: FontWeight.w900, color: theme.textSub, letterSpacing: 1.0)),
          ],
        ),
      ),
    );
  }
}
