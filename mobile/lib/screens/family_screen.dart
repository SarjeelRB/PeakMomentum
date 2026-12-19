import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import '../services/family_service.dart';
import '../services/theme_service.dart';

class FamilyScreen extends StatefulWidget {
  const FamilyScreen({super.key});

  @override
  State<FamilyScreen> createState() => _FamilyScreenState();
}

class _FamilyScreenState extends State<FamilyScreen> {
  int _tabIndex = 0; // 0 = Child, 1 = Parent
  final _codeController = TextEditingController();

  @override
  void dispose() {
    _codeController.dispose();
    super.dispose();
  }

  Future<void> _handleLookupInvite() async {
    final family = FamilyService.instance;
    final invite = await family.lookupInvite(_codeController.text);
    if (!mounted || invite == null) return;
    _showConsentSheet(invite);
  }

  void _showConsentSheet(FamilyInvite invite) {
    final theme = ThemeService.instance.current;
    bool allowTracking = false;
    bool allowRemoteLimits = false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) {
          return Container(
            decoration: BoxDecoration(
              color: theme.cardBg,
              borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
              border: Border(top: BorderSide(color: theme.border.withOpacity(0.5))),
            ),
            padding: EdgeInsets.only(
              top: 24,
              left: 24,
              right: 24,
              bottom: MediaQuery.of(ctx).viewInsets.bottom + 24,
            ),
            child: SafeArea(
              top: false,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(
                      child: Container(
                        width: 40,
                        height: 4,
                        margin: const EdgeInsets.only(bottom: 18),
                        decoration: BoxDecoration(
                          color: theme.textSub.withOpacity(0.3),
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                    Text(
                      'FAMILY LINK CONSENT',
                      style: GoogleFonts.manrope(
                        color: theme.primary,
                        fontSize: 11,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 1.8,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Choose What You Share',
                      style: GoogleFonts.epilogue(
                        color: theme.text,
                        fontSize: 22,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      'Invite ${invite.code} is valid. Both permissions start OFF and you can change them or leave the family anytime.',
                      style: GoogleFonts.manrope(
                        color: theme.textSub,
                        fontSize: 13,
                        height: 1.45,
                      ),
                    ),
                    const SizedBox(height: 18),
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: theme.surfaceVariant,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Column(
                        children: [
                          SwitchListTile.adaptive(
                            contentPadding: EdgeInsets.zero,
                            activeColor: theme.primary,
                            title: Text(
                              'Share my activity',
                              style: GoogleFonts.manrope(
                                color: theme.text,
                                fontWeight: FontWeight.w800,
                                fontSize: 14,
                              ),
                            ),
                            subtitle: Text(
                              'Parent can see today\'s streak, habits completed, focus minutes, and blocked attempts.',
                              style: GoogleFonts.manrope(
                                color: theme.textSub,
                                fontSize: 12,
                              ),
                            ),
                            value: allowTracking,
                            onChanged: (v) =>
                                setModalState(() => allowTracking = v),
                          ),
                          Divider(color: theme.border.withOpacity(0.3)),
                          SwitchListTile.adaptive(
                            contentPadding: EdgeInsets.zero,
                            activeColor: theme.primary,
                            title: Text(
                              'Allow limits',
                              style: GoogleFonts.manrope(
                                color: theme.text,
                                fontWeight: FontWeight.w800,
                                fontSize: 14,
                              ),
                            ),
                            subtitle: Text(
                              'Parent can set daily app limits, open caps, and app blocks on this device via PeakShield.',
                              style: GoogleFonts.manrope(
                                color: theme.textSub,
                                fontSize: 12,
                              ),
                            ),
                            value: allowRemoteLimits,
                            onChanged: (v) =>
                                setModalState(() => allowRemoteLimits = v),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),
                    SizedBox(
                      width: double.infinity,
                      height: 50,
                      child: ElevatedButton(
                        onPressed: () async {
                          Navigator.pop(ctx);
                          final ok = await FamilyService.instance.joinFamily(
                            invite: invite,
                            allowTracking: allowTracking,
                            allowRemoteLimits: allowRemoteLimits,
                          );
                          if (!mounted) return;
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                ok
                                    ? 'Joined family! Family Link is now active.'
                                    : (FamilyService.instance.error ??
                                        'Could not join family.'),
                              ),
                              backgroundColor:
                                  ok ? const Color(0xFF22C55E) : Colors.red,
                            ),
                          );
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: theme.primary,
                          foregroundColor: theme.primaryDark,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        child: Text(
                          'JOIN FAMILY',
                          style: GoogleFonts.manrope(
                            fontWeight: FontWeight.w900,
                            letterSpacing: 1.2,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  void _showLimitEditorSheet(String childUid, {ChildAppLimit? existing}) {
    final theme = ThemeService.instance.current;
    final pkgCtrl = TextEditingController(text: existing?.packageName ?? '');
    final minsCtrl = TextEditingController(
      text: existing != null && existing.dailyMinutes > 0
          ? existing.dailyMinutes.toString()
          : '30',
    );
    final opensCtrl = TextEditingController(
      text: existing != null && existing.maxOpens > 0
          ? existing.maxOpens.toString()
          : '5',
    );
    bool blocked = existing?.blocked ?? false;

    const presets = [
      {'label': 'Instagram', 'pkg': 'com.instagram.android'},
      {'label': 'YouTube', 'pkg': 'com.google.android.youtube'},
      {'label': 'TikTok', 'pkg': 'com.zhiliaoapp.musically'},
    ];

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) {
          return Container(
            decoration: BoxDecoration(
              color: theme.cardBg,
              borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
              border: Border(top: BorderSide(color: theme.border.withOpacity(0.5))),
            ),
            padding: EdgeInsets.only(
              top: 24,
              left: 24,
              right: 24,
              bottom: MediaQuery.of(ctx).viewInsets.bottom + 24,
            ),
            child: SafeArea(
              top: false,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      existing == null ? 'SET APP LIMIT' : 'EDIT APP LIMIT',
                      style: GoogleFonts.manrope(
                        color: theme.primary,
                        fontSize: 11,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 1.5,
                      ),
                    ),
                    const SizedBox(height: 12),
                    if (existing == null) ...[
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: presets.map((p) {
                          return ActionChip(
                            label: Text(p['label']!),
                            backgroundColor: theme.surfaceVariant,
                            labelStyle: GoogleFonts.manrope(
                              color: theme.text,
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                            ),
                            onPressed: () =>
                                setModalState(() => pkgCtrl.text = p['pkg']!),
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 12),
                    ],
                    TextField(
                      controller: pkgCtrl,
                      enabled: existing == null,
                      style: GoogleFonts.manrope(
                        color: theme.text,
                        fontWeight: FontWeight.w700,
                        fontSize: 13,
                      ),
                      decoration: InputDecoration(
                        labelText: 'Android Package Name',
                        hintText: 'e.g. com.instagram.android',
                        labelStyle: TextStyle(color: theme.textSub),
                        hintStyle: TextStyle(color: theme.textSub.withOpacity(0.5)),
                        filled: true,
                        fillColor: theme.surfaceVariant,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: minsCtrl,
                            keyboardType: TextInputType.number,
                            style: GoogleFonts.manrope(
                              color: theme.text,
                              fontWeight: FontWeight.w700,
                            ),
                            decoration: InputDecoration(
                              labelText: 'Daily Minutes',
                              labelStyle: TextStyle(color: theme.textSub),
                              filled: true,
                              fillColor: theme.surfaceVariant,
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: BorderSide.none,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: TextField(
                            controller: opensCtrl,
                            keyboardType: TextInputType.number,
                            style: GoogleFonts.manrope(
                              color: theme.text,
                              fontWeight: FontWeight.w700,
                            ),
                            decoration: InputDecoration(
                              labelText: 'Max Opens',
                              labelStyle: TextStyle(color: theme.textSub),
                              filled: true,
                              fillColor: theme.surfaceVariant,
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: BorderSide.none,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    SwitchListTile.adaptive(
                      contentPadding: EdgeInsets.zero,
                      activeColor: Colors.redAccent,
                      title: Text(
                        'Block app completely',
                        style: GoogleFonts.manrope(
                          color: theme.text,
                          fontWeight: FontWeight.w800,
                          fontSize: 14,
                        ),
                      ),
                      value: blocked,
                      onChanged: (v) => setModalState(() => blocked = v),
                    ),
                    const SizedBox(height: 16),
                    SizedBox(
                      width: double.infinity,
                      height: 48,
                      child: ElevatedButton(
                        onPressed: () async {
                          final pkg = pkgCtrl.text.trim();
                          if (pkg.isEmpty) return;
                          final mins = int.tryParse(minsCtrl.text.trim()) ?? 0;
                          final opens = int.tryParse(opensCtrl.text.trim()) ?? 0;
                          Navigator.pop(ctx);
                          final ok = await FamilyService.instance.setChildLimit(
                            childUid: childUid,
                            packageName: pkg,
                            dailyMinutes: mins,
                            maxOpens: opens,
                            blocked: blocked,
                          );
                          if (!mounted) return;
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                ok
                                    ? 'Saved limit for $pkg'
                                    : (FamilyService.instance.error ??
                                        'Failed to save limit'),
                              ),
                              backgroundColor:
                                  ok ? const Color(0xFF22C55E) : Colors.red,
                            ),
                          );
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: theme.primary,
                          foregroundColor: theme.primaryDark,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        child: Text(
                          'SAVE LIMIT',
                          style: GoogleFonts.manrope(
                            fontWeight: FontWeight.w900,
                            letterSpacing: 1.2,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Future<void> _confirmLeaveFamily() async {
    final theme = ThemeService.instance.current;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: theme.cardBg,
        title: Text(
          'Leave Family?',
          style: GoogleFonts.epilogue(
            color: theme.text,
            fontWeight: FontWeight.w900,
          ),
        ),
        content: Text(
          'You will be disconnected from this family group and stop sharing stats or receiving remote limits.',
          style: GoogleFonts.manrope(color: theme.textSub, fontSize: 13),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text('Cancel', style: TextStyle(color: theme.textSub)),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text(
              'Leave',
              style: TextStyle(color: Colors.redAccent, fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await FamilyService.instance.leaveFamily();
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
              'FAMILY LINK',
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
              if (family.error != null) ...[
                Container(
                  margin: const EdgeInsets.only(bottom: 14),
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  decoration: BoxDecoration(
                    color: Colors.redAccent.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: Colors.redAccent.withOpacity(0.4)),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.error_outline, color: Colors.redAccent, size: 18),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          family.error!,
                          style: GoogleFonts.manrope(
                            color: theme.text,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      IconButton(
                        icon: Icon(Icons.close, size: 16, color: theme.textSub),
                        onPressed: family.clearError,
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(),
                      ),
                    ],
                  ),
                ),
              ],
              if (!family.isInFamily) ...[
                _buildRoleSwitcher(theme),
                const SizedBox(height: 20),
                if (_tabIndex == 0)
                  _buildChildJoinCard(theme, family)
                else
                  _buildParentCreateCard(theme, family),
              ] else if (family.isChildLinked) ...[
                _buildChildActiveView(theme, family),
              ] else ...[
                _buildParentDashboard(theme, family),
              ],
              const SizedBox(height: 40),
            ],
          ),
        );
      },
    );
  }

  Widget _buildRoleSwitcher(AppTheme theme) {
    return Container(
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
                  'CHILD DEVICE',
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
                  'PARENT DASHBOARD',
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
    );
  }

  Widget _buildChildJoinCard(AppTheme theme, FamilyService family) {
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: theme.cardBg,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: theme.border.withOpacity(0.4)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'JOIN A FAMILY',
            style: GoogleFonts.manrope(
              color: theme.primary,
              fontSize: 10,
              fontWeight: FontWeight.w900,
              letterSpacing: 1.5,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Enter Invite Code',
            style: GoogleFonts.epilogue(
              color: theme.text,
              fontSize: 20,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Ask your parent to generate an 8-character invite code. Nothing is shared until you review and approve permissions.',
            style: GoogleFonts.manrope(
              color: theme.textSub,
              fontSize: 12,
              height: 1.45,
            ),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _codeController,
            textCapitalization: TextCapitalization.characters,
            maxLength: 8,
            style: GoogleFonts.epilogue(
              color: theme.text,
              fontWeight: FontWeight.w900,
              letterSpacing: 3,
              fontSize: 18,
            ),
            decoration: InputDecoration(
              counterText: '',
              hintText: 'XXXXXXXX',
              hintStyle: GoogleFonts.epilogue(
                color: theme.textSub.withOpacity(0.4),
                letterSpacing: 3,
              ),
              filled: true,
              fillColor: theme.surfaceVariant,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide.none,
              ),
            ),
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            height: 48,
            child: ElevatedButton(
              onPressed: family.isLoading ? null : _handleLookupInvite,
              style: ElevatedButton.styleFrom(
                backgroundColor: theme.primary,
                foregroundColor: theme.primaryDark,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              child: family.isLoading
                  ? SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.2,
                        color: theme.primaryDark,
                      ),
                    )
                  : Text(
                      'CONTINUE',
                      style: GoogleFonts.manrope(
                        fontWeight: FontWeight.w900,
                        letterSpacing: 1.2,
                      ),
                    ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildParentCreateCard(AppTheme theme, FamilyService family) {
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: theme.cardBg,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: theme.border.withOpacity(0.4)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'PARENT OVERSIGHT',
            style: GoogleFonts.manrope(
              color: theme.primary,
              fontSize: 10,
              fontWeight: FontWeight.w900,
              letterSpacing: 1.5,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Create Your Family Group',
            style: GoogleFonts.epilogue(
              color: theme.text,
              fontSize: 20,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Create a family to invite a child device, view their daily progress (with their consent), and manage PeakShield limits.',
            style: GoogleFonts.manrope(
              color: theme.textSub,
              fontSize: 12,
              height: 1.45,
            ),
          ),
          const SizedBox(height: 18),
          SizedBox(
            width: double.infinity,
            height: 48,
            child: ElevatedButton(
              onPressed: family.isLoading ? null : () => family.createFamily(),
              style: ElevatedButton.styleFrom(
                backgroundColor: theme.primary,
                foregroundColor: theme.primaryDark,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              child: family.isLoading
                  ? SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.2,
                        color: theme.primaryDark,
                      ),
                    )
                  : Text(
                      'CREATE FAMILY',
                      style: GoogleFonts.manrope(
                        fontWeight: FontWeight.w900,
                        letterSpacing: 1.2,
                      ),
                    ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildChildActiveView(AppTheme theme, FamilyService family) {
    final perms = family.myPermissions;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: theme.primary.withOpacity(0.14),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: theme.primary.withOpacity(0.4)),
          ),
          child: Row(
            children: [
              Icon(Icons.verified_user_rounded, color: theme.primary, size: 22),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Family Link active',
                      style: GoogleFonts.epilogue(
                        color: theme.text,
                        fontWeight: FontWeight.w900,
                        fontSize: 14,
                      ),
                    ),
                    Text(
                      'You control what is shared with your parent at all times.',
                      style: GoogleFonts.manrope(
                        color: theme.textSub,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: theme.cardBg,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: theme.border.withOpacity(0.4)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'PRIVACY & PERMISSIONS',
                style: GoogleFonts.manrope(
                  color: theme.primary,
                  fontSize: 10,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1.5,
                ),
              ),
              const SizedBox(height: 10),
              SwitchListTile.adaptive(
                contentPadding: EdgeInsets.zero,
                activeColor: theme.primary,
                title: Text(
                  'Share my activity',
                  style: GoogleFonts.manrope(
                    color: theme.text,
                    fontWeight: FontWeight.w800,
                    fontSize: 14,
                  ),
                ),
                subtitle: Text(
                  'Syncs today\'s streak, habits, focus minutes, and blocked attempts.',
                  style: GoogleFonts.manrope(color: theme.textSub, fontSize: 12),
                ),
                value: perms.allowTracking,
                onChanged: family.isLoading
                    ? null
                    : (v) => family.updateChildPermissions(allowTracking: v),
              ),
              Divider(color: theme.border.withOpacity(0.3)),
              SwitchListTile.adaptive(
                contentPadding: EdgeInsets.zero,
                activeColor: theme.primary,
                title: Text(
                  'Allow limits',
                  style: GoogleFonts.manrope(
                    color: theme.text,
                    fontWeight: FontWeight.w800,
                    fontSize: 14,
                  ),
                ),
                subtitle: Text(
                  'Applies parent-configured app limits via PeakShield.',
                  style: GoogleFonts.manrope(color: theme.textSub, fontSize: 12),
                ),
                value: perms.allowRemoteLimits,
                onChanged: family.isLoading
                    ? null
                    : (v) => family.updateChildPermissions(allowRemoteLimits: v),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        if (perms.allowTracking)
          SizedBox(
            width: double.infinity,
            height: 46,
            child: OutlinedButton.icon(
              onPressed: () async {
                await family.syncChildStatsIfAllowed();
                if (!mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Today\'s stats synced to Family Link.'),
                    backgroundColor: Color(0xFF22C55E),
                  ),
                );
              },
              icon: Icon(Icons.sync, color: theme.primary, size: 18),
              label: Text(
                'SYNC TODAY\'S STATS',
                style: GoogleFonts.manrope(
                  color: theme.text,
                  fontWeight: FontWeight.w800,
                  fontSize: 12,
                ),
              ),
              style: OutlinedButton.styleFrom(
                side: BorderSide(color: theme.border),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
            ),
          ),
        const SizedBox(height: 12),
        SizedBox(
          width: double.infinity,
          height: 46,
          child: TextButton(
            onPressed: family.isLoading ? null : _confirmLeaveFamily,
            child: Text(
              'LEAVE FAMILY',
              style: GoogleFonts.manrope(
                color: Colors.redAccent,
                fontWeight: FontWeight.w900,
                letterSpacing: 1.0,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildParentDashboard(AppTheme theme, FamilyService family) {
    final invite = family.latestInvite;
    final children = family.children;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Invite Child Card
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: theme.cardBg,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: theme.border.withOpacity(0.4)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'INVITE CHILD',
                style: GoogleFonts.manrope(
                  color: theme.primary,
                  fontSize: 10,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1.5,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Generate a single-use 24h code for your child to join.',
                style: GoogleFonts.manrope(color: theme.textSub, fontSize: 12),
              ),
              if (invite != null) ...[
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                  decoration: BoxDecoration(
                    color: theme.surfaceVariant,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: theme.primary.withOpacity(0.4)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              invite.code,
                              style: GoogleFonts.epilogue(
                                color: theme.primary,
                                fontSize: 24,
                                fontWeight: FontWeight.w900,
                                letterSpacing: 3,
                              ),
                            ),
                          ),
                          IconButton(
                            tooltip: 'Copy code',
                            icon: Icon(Icons.copy_rounded, color: theme.text, size: 20),
                            onPressed: () {
                              Clipboard.setData(ClipboardData(text: invite.code));
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(content: Text('Invite code copied!')),
                              );
                            },
                          ),
                          IconButton(
                            tooltip: 'Copy share message',
                            icon: Icon(Icons.share_rounded, color: theme.primary, size: 20),
                            onPressed: () {
                              final msg =
                                  'Join my PeakMomentum Family Link with code: ${invite.code} (expires in 24 hours).';
                              Clipboard.setData(ClipboardData(text: msg));
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text('Share message copied to clipboard!'),
                                ),
                              );
                            },
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Expires: ${_formatExpiry(invite.expiresAt)}',
                        style: GoogleFonts.manrope(
                          color: theme.textSub,
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 14),
              SizedBox(
                width: double.infinity,
                height: 46,
                child: ElevatedButton(
                  onPressed: family.isLoading ? null : () => family.generateInvite(),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: theme.primary,
                    foregroundColor: theme.primaryDark,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: Text(
                    invite == null ? 'INVITE CHILD' : 'GENERATE NEW CODE',
                    style: GoogleFonts.manrope(
                      fontWeight: FontWeight.w900,
                      letterSpacing: 1.1,
                      fontSize: 12,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),

        const SizedBox(height: 20),

        Text(
          'LINKED CHILDREN',
          style: GoogleFonts.manrope(
            color: theme.textSub,
            fontSize: 11,
            fontWeight: FontWeight.w900,
            letterSpacing: 1.6,
          ),
        ),
        const SizedBox(height: 10),

        if (children.isEmpty)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: theme.cardBg,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: theme.border.withOpacity(0.3)),
            ),
            child: Column(
              children: [
                Icon(Icons.family_restroom_rounded, color: theme.textSub, size: 32),
                const SizedBox(height: 10),
                Text(
                  'No children linked yet',
                  style: GoogleFonts.epilogue(
                    color: theme.text,
                    fontWeight: FontWeight.w800,
                    fontSize: 15,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Generate an invite code above and enter it on your child\'s device.',
                  textAlign: TextAlign.center,
                  style: GoogleFonts.manrope(color: theme.textSub, fontSize: 12),
                ),
              ],
            ),
          )
        else
          ...children.map((child) => _buildChildCard(theme, family, child)),

        const SizedBox(height: 16),
        Center(
          child: TextButton(
            onPressed: family.isLoading ? null : _confirmLeaveFamily,
            child: Text(
              'LEAVE FAMILY',
              style: GoogleFonts.manrope(
                color: Colors.redAccent,
                fontWeight: FontWeight.w900,
                fontSize: 12,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildChildCard(
    AppTheme theme,
    FamilyService family,
    FamilyMember child,
  ) {
    final stats = family.statsForChild(child.uid);
    final limits = family.limitsForChild(child.uid);

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: theme.cardBg,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: theme.border.withOpacity(0.4)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 18,
                backgroundColor: theme.primary.withOpacity(0.2),
                child: Text(
                  child.displayName.isNotEmpty
                      ? child.displayName[0].toUpperCase()
                      : 'C',
                  style: GoogleFonts.epilogue(
                    color: theme.primary,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  child.displayName,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.epilogue(
                    color: theme.text,
                    fontWeight: FontWeight.w900,
                    fontSize: 17,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // Today's Stats section
          if (!child.permissions.allowTracking)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: theme.surfaceVariant,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                'Tracking off by child',
                style: GoogleFonts.manrope(
                  color: theme.textSub,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            )
          else if (stats == null)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: theme.surfaceVariant,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                'No stats synced yet for today.',
                style: GoogleFonts.manrope(
                  color: theme.textSub,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            )
          else
            Row(
              children: [
                _statPill(theme, '${stats.streak}d', 'Streak'),
                const SizedBox(width: 8),
                _statPill(
                    theme, '${stats.habitsDone}/${stats.habitsTotal}', 'Habits'),
                const SizedBox(width: 8),
                _statPill(theme, '${stats.focusMins}m', 'Focus'),
                const SizedBox(width: 8),
                _statPill(theme, '${stats.blockedAttempts}', 'Blocked'),
              ],
            ),

          const SizedBox(height: 16),

          // Remote Limits section
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'APP LIMITS',
                style: GoogleFonts.manrope(
                  color: theme.textSub,
                  fontSize: 10,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1.4,
                ),
              ),
              if (child.permissions.allowRemoteLimits)
                TextButton.icon(
                  onPressed: () => _showLimitEditorSheet(child.uid),
                  icon: Icon(Icons.add, size: 16, color: theme.primary),
                  label: Text(
                    'ADD LIMIT',
                    style: GoogleFonts.manrope(
                      color: theme.primary,
                      fontSize: 11,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
            ],
          ),
          if (!child.permissions.allowRemoteLimits)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: theme.surfaceVariant,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                'Remote limits off by child',
                style: GoogleFonts.manrope(
                  color: theme.textSub,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            )
          else if (limits.isEmpty)
            Text(
              'No remote limits configured.',
              style: GoogleFonts.manrope(color: theme.textSub, fontSize: 12),
            )
          else
            ...limits.map(
              (lim) => Container(
                margin: const EdgeInsets.only(top: 8),
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                decoration: BoxDecoration(
                  color: theme.surfaceVariant,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            lim.packageName,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.manrope(
                              color: theme.text,
                              fontWeight: FontWeight.w800,
                              fontSize: 12,
                            ),
                          ),
                          Text(
                            lim.blocked
                                ? 'Blocked'
                                : '${lim.dailyMinutes}m/day · ${lim.maxOpens} opens',
                            style: GoogleFonts.manrope(
                              color: lim.blocked ? Colors.redAccent : theme.textSub,
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      icon: Icon(Icons.edit_outlined, size: 18, color: theme.textSub),
                      onPressed: () =>
                          _showLimitEditorSheet(child.uid, existing: lim),
                    ),
                    IconButton(
                      icon: const Icon(Icons.delete_outline,
                          size: 18, color: Colors.redAccent),
                      onPressed: () => family.deleteChildLimit(
                        childUid: child.uid,
                        packageName: lim.packageName,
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

  Widget _statPill(AppTheme theme, String value, String label) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
        decoration: BoxDecoration(
          color: theme.surfaceVariant,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          children: [
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                value,
                style: GoogleFonts.epilogue(
                  color: theme.text,
                  fontWeight: FontWeight.w900,
                  fontSize: 15,
                ),
              ),
            ),
            const SizedBox(height: 2),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                label,
                style: GoogleFonts.manrope(
                  color: theme.textSub,
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _formatExpiry(DateTime dt) {
    final local = dt.toLocal();
    final hh = local.hour.toString().padLeft(2, '0');
    final mm = local.minute.toString().padLeft(2, '0');
    return '${local.year}-${local.month.toString().padLeft(2, '0')}-${local.day.toString().padLeft(2, '0')} $hh:$mm';
  }
}
