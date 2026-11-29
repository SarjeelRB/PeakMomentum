import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import '../services/family_service.dart';
import '../services/theme_service.dart';
import '../services/habit_storage_service.dart';
import '../services/shield_service.dart';

class FamilyScreen extends StatefulWidget {
  const FamilyScreen({super.key});

  @override
  State<FamilyScreen> createState() => _FamilyScreenState();
}

class _FamilyScreenState extends State<FamilyScreen> {
  int _tabIndex = 0; // 0 = Child view (My code), 1 = Parent Guardian Dashboard
  final _codeController = TextEditingController(text: 'PEAK-88');
  final _messageController = TextEditingController();
  bool _isSyncing = false;

  @override
  void initState() {
    super.initState();
    FamilyService.instance.checkIncomingKudos();
    // Auto load default child data if available
    FamilyService.instance.connectToChild(_codeController.text.trim());
  }

  Future<void> _syncMyProgress() async {
    setState(() => _isSyncing = true);
    final habits = await HabitStorageService.loadHabits();
    final streak = await HabitStorageService.loadStreak();
    final doneCount = habits.where((h) => h.done).length;
    final shield = ShieldService.instance;

    final ok = await FamilyService.instance.syncChildProgress(
      childName: 'Alex',
      streak: streak,
      score: 88,
      focusMins: 45,
      habitsDone: doneCount,
      totalHabits: habits.length,
      blockedAttempts: shield.blockedAttempts,
    );

    setState(() => _isSyncing = false);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(ok ? '✓ Child wins synced with Parent Link!' : 'Sync failed. Server offline?'),
          backgroundColor: ok ? const Color(0xFF22C55E) : Colors.red,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = ThemeService.instance.current;

    return AnimatedBuilder(
      animation: Listenable.merge([ThemeService.instance, FamilyService.instance]),
      builder: (context, _) {
        final family = FamilyService.instance;

        return Scaffold(
          backgroundColor: theme.bg,
          appBar: AppBar(
            backgroundColor: Colors.transparent,
            elevation: 0,
            leading: IconButton(
              icon: Icon(Icons.arrow_back, color: theme.text),
              onPressed: () => Navigator.pop(context),
            ),
            title: Text(
              'FAMILY LINK & OVERSIGHT',
              style: GoogleFonts.epilogue(
                fontSize: 15,
                fontWeight: FontWeight.w900,
                letterSpacing: 2.0,
                color: theme.text,
              ),
            ),
          ),
          body: ListView(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
            children: [
              // Segmented Role Switcher: Child Device vs Parent Dashboard
              Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: theme.cardBg,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: theme.border.withOpacity(0.4)),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: GestureDetector(
                        onTap: () => setState(() => _tabIndex = 0),
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          decoration: BoxDecoration(
                            color: _tabIndex == 0 ? theme.primary : Colors.transparent,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            '📱 CHILD DEVICE',
                            style: GoogleFonts.manrope(
                              fontSize: 12,
                              fontWeight: FontWeight.w900,
                              color: _tabIndex == 0 ? theme.primaryDark : theme.textSub,
                            ),
                          ),
                        ),
                      ),
                    ),
                    Expanded(
                      child: GestureDetector(
                        onTap: () => setState(() => _tabIndex = 1),
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          decoration: BoxDecoration(
                            color: _tabIndex == 1 ? theme.primary : Colors.transparent,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            '👨‍👩‍👧 PARENT DASHBOARD',
                            style: GoogleFonts.manrope(
                              fontSize: 12,
                              fontWeight: FontWeight.w900,
                              color: _tabIndex == 1 ? theme.primaryDark : theme.textSub,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 20),

              // TAB 0: Child Device View
              if (_tabIndex == 0) ...[
                _buildChildShareCard(theme, family),
                const SizedBox(height: 20),
                _buildIncomingKudosCard(theme, family),
              ] else ...[
                // TAB 1: Parent Dashboard View
                _buildParentConnectCard(theme, family),
                const SizedBox(height: 20),
                if (family.pairedChild != null)
                  _buildChildProgressScorecard(theme, family.pairedChild!, family)
                else
                  _buildNoChildCard(theme),
              ],

              const SizedBox(height: 28),
            ],
          ),
        );
      },
    );
  }

  // ── Child Share Card ──
  Widget _buildChildShareCard(dynamic theme, FamilyService family) {
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: theme.cardBg,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: theme.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: theme.primary.withOpacity(0.15),
                  shape: BoxShape.circle,
                ),
                child: const Text('🔗', style: TextStyle(fontSize: 20)),
              ),
              const SizedBox(width: 12),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Your Family Link Code',
                    style: GoogleFonts.epilogue(
                      fontSize: 16,
                      fontWeight: FontWeight.w900,
                      color: theme.text,
                    ),
                  ),
                  Text(
                    'Give this code to your parent to connect',
                    style: GoogleFonts.manrope(fontSize: 11, color: theme.textSub),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 20),

          // Big Code Display
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            decoration: BoxDecoration(
              color: theme.surfaceVariant,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: theme.primary.withOpacity(0.3)),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  family.myCode,
                  style: GoogleFonts.epilogue(
                    fontSize: 24,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 4.0,
                    color: theme.primary,
                  ),
                ),
                ElevatedButton.icon(
                  onPressed: () {
                    Clipboard.setData(ClipboardData(text: family.myCode));
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('✓ Code copied to clipboard!'), duration: Duration(seconds: 1)),
                    );
                  },
                  icon: const Icon(Icons.copy, size: 14),
                  label: const Text('Copy'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: theme.primary,
                    foregroundColor: theme.primaryDark,
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    elevation: 0,
                    textStyle: GoogleFonts.manrope(fontSize: 11, fontWeight: FontWeight.bold),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),

          // Sync Progress Button
          SizedBox(
            width: double.infinity,
            height: 48,
            child: ElevatedButton.icon(
              onPressed: _isSyncing ? null : _syncMyProgress,
              icon: _isSyncing
                  ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
                  : const Icon(Icons.cloud_upload_outlined, size: 18),
              label: Text(
                _isSyncing ? 'SYNCING WINS...' : 'SYNC MY WINS TO PARENT LINK 🚀',
                style: GoogleFonts.manrope(fontWeight: FontWeight.w900, fontSize: 12),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: theme.surfaceVariant,
                foregroundColor: theme.primary,
                elevation: 0,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ── Incoming Kudos Card ──
  Widget _buildIncomingKudosCard(dynamic theme, FamilyService family) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: theme.cardBg,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: theme.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'PARENT ENCOURAGEMENTS 💌',
                style: GoogleFonts.manrope(
                  fontSize: 11,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1.5,
                  color: theme.textSub,
                ),
              ),
              IconButton(
                icon: Icon(Icons.refresh, size: 18, color: theme.primary),
                onPressed: () => family.checkIncomingKudos(),
              ),
            ],
          ),
          const SizedBox(height: 8),
          if (family.incomingKudos.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 16),
              child: Center(
                child: Text(
                  'No messages yet. Complete a focus session to earn a high-five!',
                  style: GoogleFonts.manrope(fontSize: 12, color: theme.textSub),
                  textAlign: TextAlign.center,
                ),
              ),
            )
          else
            ...family.incomingKudos.map(
              (msg) => Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: theme.surfaceVariant,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: theme.primary.withOpacity(0.2)),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('👏', style: TextStyle(fontSize: 22)),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                msg.sender,
                                style: GoogleFonts.manrope(fontWeight: FontWeight.w900, fontSize: 13, color: theme.primary),
                              ),
                              Text(
                                msg.timestamp,
                                style: GoogleFonts.manrope(fontSize: 10, color: theme.textSub),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(
                            msg.text,
                            style: GoogleFonts.manrope(fontSize: 13, color: theme.text, height: 1.3),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  // ── Parent Connect Card ──
  Widget _buildParentConnectCard(dynamic theme, FamilyService family) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: theme.cardBg,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: theme.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'CONNECT TO CHILD DEVICE',
            style: GoogleFonts.manrope(fontSize: 11, fontWeight: FontWeight.w900, letterSpacing: 1.5, color: theme.textSub),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _codeController,
                  textCapitalization: TextCapitalization.characters,
                  decoration: InputDecoration(
                    hintText: 'Enter Family Code (e.g. PEAK-88)',
                    hintStyle: TextStyle(color: theme.textSub, fontSize: 13),
                    filled: true,
                    fillColor: theme.surfaceVariant,
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  ),
                  style: GoogleFonts.epilogue(fontWeight: FontWeight.w900, fontSize: 16, letterSpacing: 2.0, color: theme.text),
                ),
              ),
              const SizedBox(width: 10),
              SizedBox(
                height: 48,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: theme.primary,
                    foregroundColor: theme.primaryDark,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    elevation: 0,
                  ),
                  onPressed: family.isLoading
                      ? null
                      : () async {
                          final code = _codeController.text.trim();
                          final ok = await family.connectToChild(code);
                          if (!ok && mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('Could not find child with that code.'), backgroundColor: Colors.red),
                            );
                          }
                        },
                  child: family.isLoading
                      ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
                      : const Text('Connect', style: TextStyle(fontWeight: FontWeight.w900)),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ── Child Progress Scorecard (What Parent Sees) ──
  Widget _buildChildProgressScorecard(dynamic theme, ChildSnapshot child, FamilyService family) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Hero Scorecard
        Container(
          padding: const EdgeInsets.all(22),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [theme.cardBg, theme.cardHighBg],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: theme.primary.withOpacity(0.4)),
            boxShadow: [
              BoxShadow(color: theme.primary.withOpacity(0.1), blurRadius: 16, spreadRadius: 2),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: theme.primary.withOpacity(0.2),
                          shape: BoxShape.circle,
                          border: Border.all(color: theme.primary, width: 2),
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          child.childName.substring(0, 1).toUpperCase(),
                          style: GoogleFonts.epilogue(fontWeight: FontWeight.w900, fontSize: 18, color: theme.primary),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            child.childName,
                            style: GoogleFonts.epilogue(fontSize: 18, fontWeight: FontWeight.w900, color: theme.text),
                          ),
                          Text(
                            'Family Link · Code: ${child.code}',
                            style: GoogleFonts.manrope(fontSize: 11, color: theme.textSub),
                          ),
                        ],
                      ),
                    ],
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: const Color(0xFF22C55E).withOpacity(0.15),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      'ACTIVE FOCUS 🟢',
                      style: GoogleFonts.manrope(fontSize: 10, fontWeight: FontWeight.w900, color: const Color(0xFF22C55E)),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 22),

              // 4 Key Oversight Tiles
              Row(
                children: [
                  _buildOversightTile('⏱️ ${child.focusMins}m', 'Focus Time Today', theme),
                  const SizedBox(width: 10),
                  _buildOversightTile('✅ ${child.habitsDone}/${child.totalHabits}', 'Habits Completed', theme),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  _buildOversightTile('🔥 ${child.streak} Days', 'Winning Streak', theme),
                  const SizedBox(width: 10),
                  _buildOversightTile('🛡️ ${child.blockedAttempts}', 'Impulses Resisted', theme),
                ],
              ),
            ],
          ),
        ),

        const SizedBox(height: 20),

        // Send Parent High-Five / Kudos Card
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: theme.cardBg,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: theme.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'SEND REWARD & HIGH-FIVE 👏',
                style: GoogleFonts.manrope(fontSize: 11, fontWeight: FontWeight.w900, letterSpacing: 1.5, color: theme.textSub),
              ),
              const SizedBox(height: 12),

              // Quick chip messages
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    _buildKudosChip('🌟 Proud of your focus!', child.code, family, theme),
                    _buildKudosChip('🚀 Keep crushing it!', child.code, family, theme),
                    _buildKudosChip('🎮 Weekend gaming pass unlocked!', child.code, family, theme),
                  ],
                ),
              ),
              const SizedBox(height: 14),

              // Custom message input
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _messageController,
                      decoration: InputDecoration(
                        hintText: 'Type encouragement or reward...',
                        hintStyle: TextStyle(color: theme.textSub, fontSize: 13),
                        filled: true,
                        fillColor: theme.surfaceVariant,
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
                        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                      ),
                      style: GoogleFonts.manrope(fontSize: 13, color: theme.text),
                    ),
                  ),
                  const SizedBox(width: 10),
                  IconButton(
                    onPressed: () async {
                      final text = _messageController.text.trim();
                      if (text.isNotEmpty) {
                        await family.sendEncouragement(code: child.code, message: text, sender: 'Parent');
                        _messageController.clear();
                        if (mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('✓ High-Five sent to child!'), duration: Duration(seconds: 1)),
                          );
                        }
                      }
                    },
                    icon: Icon(Icons.send, color: theme.primary),
                    style: IconButton.styleFrom(
                      backgroundColor: theme.surfaceVariant,
                      padding: const EdgeInsets.all(12),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildOversightTile(String title, String subtitle, dynamic theme) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: theme.surfaceVariant,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: GoogleFonts.epilogue(fontSize: 16, fontWeight: FontWeight.w900, color: theme.text),
            ),
            const SizedBox(height: 2),
            Text(
              subtitle,
              style: GoogleFonts.manrope(fontSize: 11, color: theme.textSub),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildKudosChip(String text, String code, FamilyService family, dynamic theme) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ActionChip(
        backgroundColor: theme.surfaceVariant,
        label: Text(text, style: GoogleFonts.manrope(fontSize: 11, fontWeight: FontWeight.bold, color: theme.primary)),
        onPressed: () async {
          await family.sendEncouragement(code: code, message: text, sender: 'Parent');
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text('Sent: "$text" 👏'), duration: const Duration(seconds: 1)),
            );
          }
        },
      ),
    );
  }

  Widget _buildNoChildCard(dynamic theme) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: theme.cardBg,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: theme.border),
      ),
      child: Center(
        child: Column(
          children: [
            const Text('🔍', style: TextStyle(fontSize: 36)),
            const SizedBox(height: 10),
            Text(
              'No Child Paired Yet',
              style: GoogleFonts.epilogue(fontWeight: FontWeight.w900, fontSize: 16, color: theme.text),
            ),
            const SizedBox(height: 6),
            Text(
              'Type your child\'s code above (try "PEAK-88") to view their live focus and study wins.',
              textAlign: TextAlign.center,
              style: GoogleFonts.manrope(fontSize: 12, color: theme.textSub),
            ),
          ],
        ),
      ),
    );
  }
}
