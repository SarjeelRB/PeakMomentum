import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:share_plus/share_plus.dart';
import '../services/family_service.dart';
import '../services/rivals_service.dart';
import '../services/shield_service.dart';
import '../services/theme_service.dart';
import '../widgets/rivals_sheets.dart';
import 'child_detail_screen.dart';

class FamilyScreen extends StatefulWidget {
  const FamilyScreen({super.key});

  @override
  State<FamilyScreen> createState() => _FamilyScreenState();
}

class _FamilyScreenState extends State<FamilyScreen>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    FamilyService.instance.syncTodayForActiveLinks();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      FamilyService.instance.syncTodayForActiveLinks();
    }
  }

  Future<void> _copyText(String text, String snackMessage) async {
    await Clipboard.setData(ClipboardData(text: text));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(snackMessage)),
    );
  }

  Future<void> _shareInvite(FamilyLink link) async {
    final msg = FamilyService.instance.buildInviteMessage(link);
    await SharePlus.instance.share(ShareParams(text: msg));
  }

  Future<void> _showInviteCodeCreatedDialog(FamilyLink link) async {
    final theme = ThemeService.instance.current;
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: theme.cardBg,
        title: Text(
          'Invite code ready',
          style: GoogleFonts.epilogue(
            color: theme.text,
            fontWeight: FontWeight.w800,
          ),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Give this code to ${link.childName} to enter inside PeakMomentum → Parent Dashboard & Child Pairing → Join with code.',
              style: GoogleFonts.manrope(
                color: theme.textSub,
                fontSize: 13,
                height: 1.45,
              ),
            ),
            const SizedBox(height: 14),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 12),
              decoration: BoxDecoration(
                color: theme.surfaceVariant,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                link.formattedCode,
                textAlign: TextAlign.center,
                style: GoogleFonts.epilogue(
                  color: theme.accent,
                  fontSize: 22,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 2.2,
                ),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.of(ctx).pop();
              _shareInvite(link);
            },
            child: Text(
              'Share',
              style: GoogleFonts.manrope(
                color: theme.textSub,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: theme.accent,
              foregroundColor: theme.onAccent,
            ),
            onPressed: () async {
              Navigator.of(ctx).pop();
              await _copyText(link.formattedCode, 'Invite code copied');
            },
            icon: const Icon(Icons.copy_rounded, size: 16),
            label: Text(
              'Copy code',
              style: GoogleFonts.manrope(fontWeight: FontWeight.w800),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _showCreateCodeDialog() async {
    final name = await showDialog<String>(
      context: context,
      builder: (_) => const _TextPromptDialog(
        title: 'Create invite code',
        labelText: 'Their name (e.g. Sameer)',
        confirmLabel: 'Create code',
        textCapitalization: TextCapitalization.words,
      ),
    );

    if (name == null || name.isEmpty || !mounted) return;
    final link = await FamilyService.instance.createInvite(name);
    if (link != null && mounted) {
      await _showInviteCodeCreatedDialog(link);
    }
  }

  Future<void> _showAddSomeoneDialog() async {
    final result = await showDialog<_InviteDialogResult>(
      context: context,
      builder: (_) => const _InviteByIdDialog(),
    );

    if (result == null || !mounted) return;
    if (result.useCodeInstead) {
      await _showCreateCodeDialog();
      return;
    }
    final username = result.username;
    if (username == null || username.isEmpty) return;

    final link = await FamilyService.instance.sendInviteByUsername(username);
    if (link != null && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Invite sent to @${link.invitedUsername} inside PeakMomentum!',
          ),
        ),
      );
    }
  }

  Future<void> _confirmDeclineIncoming(FamilyLink link) async {
    final theme = ThemeService.instance.current;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: theme.cardBg,
        title: Text(
          'Decline request?',
          style: GoogleFonts.epilogue(
            color: theme.text,
            fontWeight: FontWeight.w800,
          ),
        ),
        content: Text(
          '${link.parentName} will not see any of your usage or habits.',
          style: GoogleFonts.manrope(color: theme.textSub, height: 1.45),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child:
                Text('Cancel', style: GoogleFonts.manrope(color: theme.textSub)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppStatsColors.rose,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(
              'Decline',
              style: GoogleFonts.manrope(fontWeight: FontWeight.w800),
            ),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await FamilyService.instance.respondToInvite(link, allow: false);
    }
  }

  Future<void> _showJoinWithCodeDialog() async {
    final code = await showDialog<String>(
      context: context,
      builder: (_) => const _TextPromptDialog(
        title: 'Join with code',
        labelText: 'Invite code (e.g. ABCD-2345)',
        confirmLabel: 'Continue',
        textCapitalization: TextCapitalization.characters,
        letterSpacing: 1.5,
        boldInput: true,
      ),
    );

    if (code == null || code.isEmpty || !mounted) return;
    final link = await FamilyService.instance.lookupInvite(code);
    if (link != null && mounted) {
      await Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => _ConsentScreen(link: link)),
      );
    }
  }

  Future<void> _confirmStopAndLeave(FamilyLink link) async {
    final theme = ThemeService.instance.current;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: theme.cardBg,
        title: Text(
          'Stop sharing and leave?',
          style: GoogleFonts.epilogue(
            color: theme.text,
            fontWeight: FontWeight.w800,
          ),
        ),
        content: Text(
          'Sharing with ${link.parentName} will stop immediately and all usage, habit progress, and limit data for this link will be deleted.',
          style: GoogleFonts.manrope(color: theme.textSub, height: 1.45),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child:
                Text('Cancel', style: GoogleFonts.manrope(color: theme.textSub)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppStatsColors.rose,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text('Stop & Leave',
                style: GoogleFonts.manrope(fontWeight: FontWeight.w800)),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await FamilyService.instance.stopSharingAndLeave(link);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = ThemeService.instance.current;

    return AnimatedBuilder(
      animation: Listenable.merge([
        ThemeService.instance,
        FamilyService.instance,
        RivalsService.instance,
      ]),
      builder: (context, _) {
        final family = FamilyService.instance;
        final rivals = RivalsService.instance;
        final incomingInvites = family.incomingInvites;
        final parentLinks = family.parentLinks;
        final childLinks = family.childLinks;
        final myId = rivals.username;

        return Scaffold(
          backgroundColor: theme.bg,
          appBar: AppBar(
            backgroundColor: Colors.transparent,
            elevation: 0,
            leading: IconButton(
              icon: Icon(Icons.arrow_back_ios_new_rounded, color: theme.text),
              onPressed: () => Navigator.of(context).pop(),
            ),
            title: Text(
              'Family Link',
              style: GoogleFonts.epilogue(
                color: theme.text,
                fontSize: 20,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
            children: [
              if (family.error != null) ...[
                Container(
                  padding: const EdgeInsets.all(12),
                  margin: const EdgeInsets.only(bottom: 14),
                  decoration: BoxDecoration(
                    color: AppStatsColors.rose.withOpacity(0.14),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.error_outline_rounded,
                          color: AppStatsColors.rose, size: 18),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          family.error!,
                          style: GoogleFonts.manrope(
                            color: theme.text,
                            fontSize: 13,
                          ),
                        ),
                      ),
                      IconButton(
                        icon: Icon(Icons.close, color: theme.textSub, size: 18),
                        onPressed: family.clearError,
                      ),
                    ],
                  ),
                ),
              ],

              // ── YOUR PEAKMOMENT ID ──
              _buildMyIdCard(theme, myId),
              const SizedBox(height: 18),

              // ── INCOMING IN-APP REQUESTS ──
              if (incomingInvites.isNotEmpty) ...[
                Text(
                  'INCOMING REQUESTS',
                  style: GoogleFonts.manrope(
                    color: theme.accent,
                    fontSize: 11,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 1.4,
                  ),
                ),
                const SizedBox(height: 10),
                ...incomingInvites
                    .map((inv) => _buildIncomingInviteCard(theme, inv)),
                const SizedBox(height: 20),
              ],

              // ── SECTION 1: PEOPLE I LOOK AFTER ──
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      'PEOPLE I LOOK AFTER',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.manrope(
                        color: theme.textSub,
                        fontSize: 11,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 1.4,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: theme.accent,
                      foregroundColor: theme.onAccent,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 8),
                    ),
                    onPressed: family.isLoading ? null : _showAddSomeoneDialog,
                    icon: const Icon(Icons.person_add_alt_1_rounded, size: 16),
                    label: Text(
                      'Add someone',
                      style: GoogleFonts.manrope(
                        fontWeight: FontWeight.w800,
                        fontSize: 12,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              if (parentLinks.isEmpty)
                _emptySectionCard(
                  theme,
                  'No one added yet. Tap "Add someone" and enter their exact PeakMomentum ID to invite them right inside the app.',
                )
              else
                ...parentLinks
                    .map((link) => _buildParentLinkCard(theme, family, link)),

              const SizedBox(height: 24),

              // ── SECTION 2: PEOPLE WHO LOOK AFTER ME ──
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      'PEOPLE WHO LOOK AFTER ME',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.manrope(
                        color: theme.textSub,
                        fontSize: 11,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 1.4,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: theme.accent,
                      side: BorderSide(color: theme.accent),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 8),
                    ),
                    onPressed:
                        family.isLoading ? null : _showJoinWithCodeDialog,
                    icon: const Icon(Icons.vpn_key_rounded, size: 16),
                    label: Text(
                      'Join with code',
                      style: GoogleFonts.manrope(
                        fontWeight: FontWeight.w800,
                        fontSize: 12,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),

              if (family.activeChildLinks.isNotEmpty &&
                  family.needsUsageAccess) ...[
                Container(
                  padding: const EdgeInsets.all(14),
                  margin: const EdgeInsets.only(bottom: 12),
                  decoration: BoxDecoration(
                    color: AppStatsColors.yellow.withOpacity(0.14),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                        color: AppStatsColors.yellow.withOpacity(0.5)),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.privacy_tip_rounded,
                          color: AppStatsColors.yellow),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'Usage Access is needed to share your screen time.',
                          style: GoogleFonts.manrope(
                            color: theme.text,
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      TextButton(
                        onPressed: () => ShieldService.instance.openUsageSettings(),
                        child: Text(
                          'Allow usage access',
                          style: GoogleFonts.manrope(
                            color: theme.accent,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],

              if (childLinks.isEmpty)
                _emptySectionCard(
                  theme,
                  'No one is watching over this account. Tap "Join with code" if a parent sent you an invite.',
                )
              else
                ...childLinks
                    .map((link) => _buildChildLinkCard(theme, family, link)),
            ],
          ),
        );
      },
    );
  }

  Widget _buildMyIdCard(AppTheme theme, String? myId) {
    final hasId = myId != null && myId.isNotEmpty;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: theme.cardBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: (hasId ? theme.border : theme.accent).withOpacity(0.55),
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: theme.accent.withOpacity(0.14),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(
              Icons.alternate_email_rounded,
              color: theme.accent,
              size: 20,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'YOUR PEAKMOMENT ID',
                  style: GoogleFonts.manrope(
                    color: theme.textSub,
                    fontSize: 10,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 1.2,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  hasId
                      ? '@$myId'
                      : 'Set your ID so family can invite you in-app',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.manrope(
                    color: theme.text,
                    fontSize: hasId ? 15 : 12.5,
                    fontWeight: hasId ? FontWeight.w800 : FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          if (hasId)
            IconButton(
              tooltip: 'Copy ID',
              icon: Icon(Icons.copy_rounded, color: theme.accent, size: 18),
              onPressed: () => _copyText('@$myId', 'Copied @$myId'),
            ),
          TextButton(
            onPressed: () => showRivalsOptInScreen(context),
            child: Text(
              hasId ? 'Edit' : 'Set ID',
              style: GoogleFonts.manrope(
                color: theme.accent,
                fontWeight: FontWeight.w800,
                fontSize: 12,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildIncomingInviteCard(AppTheme theme, FamilyLink link) {
    final senderHandle =
        (link.parentUsername != null && link.parentUsername!.isNotEmpty)
            ? ' (@${link.parentUsername})'
            : '';
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.accent.withOpacity(0.1),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: theme.accent.withOpacity(0.6)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.notifications_active_rounded,
                  color: theme.accent, size: 20),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  '${link.parentName}$senderHandle',
                  style: GoogleFonts.epilogue(
                    color: theme.text,
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            '${link.parentName} wants to see your phone usage, habit progress, and set app limits for you. Nothing is shared until you tap Allow.',
            style: GoogleFonts.manrope(
              color: theme.textSub,
              fontSize: 13,
              height: 1.45,
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 10,
            runSpacing: 6,
            children: [
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: theme.accent,
                  foregroundColor: theme.onAccent,
                ),
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => _ConsentScreen(link: link)),
                ),
                icon: const Icon(Icons.verified_user_rounded, size: 16),
                label: Text(
                  'Review & Allow',
                  style: GoogleFonts.manrope(fontWeight: FontWeight.w800),
                ),
              ),
              TextButton(
                onPressed: () => _confirmDeclineIncoming(link),
                child: Text(
                  'Decline',
                  style: GoogleFonts.manrope(
                    color: AppStatsColors.rose,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildParentLinkCard(
      AppTheme theme, FamilyService family, FamilyLink link) {
    if (link.status == FamilyLinkStatus.pending) {
      final expired = link.isExpired;
      final isDirect = link.isDirectInvite;
      return Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: theme.cardBg,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: theme.border.withOpacity(0.5)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    link.childName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.epilogue(
                      color: theme.text,
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: (expired ? AppStatsColors.rose : theme.accent)
                        .withOpacity(0.16),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    expired
                        ? 'Invite expired'
                        : (isDirect ? 'Sent in-app' : 'Pending'),
                    style: GoogleFonts.manrope(
                      color: expired ? AppStatsColors.rose : theme.accent,
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              isDirect
                  ? (expired
                      ? 'Invite to ${link.childName} expired'
                      : 'Waiting for ${link.childName} to Allow in PeakMomentum')
                  : (expired
                      ? 'Invite expired · Code ${link.formattedCode}'
                      : 'Waiting for ${link.childName} to allow · Code ${link.formattedCode}'),
              style: GoogleFonts.manrope(color: theme.textSub, fontSize: 13),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 10,
              runSpacing: 6,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                if (expired)
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: theme.accent,
                      foregroundColor: theme.onAccent,
                    ),
                    onPressed: () async {
                      final newLink = await family.recreateInvite(link);
                      if (newLink != null && mounted) {
                        if (newLink.isDirectInvite) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                'Invite sent again to ${newLink.childName}!',
                              ),
                            ),
                          );
                        } else {
                          await _showInviteCodeCreatedDialog(newLink);
                        }
                      }
                    },
                    child: Text(isDirect ? 'Send again' : 'Create new',
                        style:
                            GoogleFonts.manrope(fontWeight: FontWeight.w800)),
                  )
                else if (!isDirect) ...[
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: theme.accent,
                      foregroundColor: theme.onAccent,
                    ),
                    onPressed: () => _copyText(
                      link.formattedCode,
                      'Invite code copied',
                    ),
                    icon: const Icon(Icons.copy_rounded, size: 15),
                    label: Text('Copy code',
                        style:
                            GoogleFonts.manrope(fontWeight: FontWeight.w800)),
                  ),
                  TextButton.icon(
                    onPressed: () => _shareInvite(link),
                    icon: Icon(Icons.share_rounded,
                        size: 15, color: theme.textSub),
                    label: Text('Share',
                        style: GoogleFonts.manrope(
                          color: theme.textSub,
                          fontWeight: FontWeight.w700,
                        )),
                  ),
                ],
                TextButton(
                  onPressed: () => family.cancelInvite(link),
                  child: Text(
                    'Cancel invite',
                    style: GoogleFonts.manrope(
                      color: AppStatsColors.rose,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      );
    }

    Color statusColor;
    String statusText;
    switch (link.status) {
      case FamilyLinkStatus.active:
        statusColor = AppStatsColors.mint;
        statusText = 'Active';
        break;
      case FamilyLinkStatus.paused:
        statusColor = AppStatsColors.yellow;
        statusText = 'Paused by ${link.childName}';
        break;
      case FamilyLinkStatus.declined:
        statusColor = AppStatsColors.rose;
        statusText = 'Declined';
        break;
      case FamilyLinkStatus.ended:
        statusColor = theme.textSub;
        statusText = 'Ended';
        break;
      case FamilyLinkStatus.pending:
        statusColor = theme.accent;
        statusText = 'Pending';
        break;
    }

    return InkWell(
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => ChildDetailScreen(link: link)),
      ),
      borderRadius: BorderRadius.circular(16),
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: theme.cardBg,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: theme.border.withOpacity(0.5)),
        ),
        child: Row(
          children: [
            CircleAvatar(
              radius: 20,
              backgroundColor: statusColor.withOpacity(0.18),
              child: Text(
                link.childName.isNotEmpty
                    ? link.childName[0].toUpperCase()
                    : '?',
                style: GoogleFonts.epilogue(
                  color: statusColor,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    link.childName,
                    style: GoogleFonts.epilogue(
                      color: theme.text,
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    statusText,
                    style: GoogleFonts.manrope(
                      color: statusColor,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
            Icon(Icons.chevron_right_rounded, color: theme.textSub),
          ],
        ),
      ),
    );
  }

  Widget _buildChildLinkCard(
      AppTheme theme, FamilyService family, FamilyLink link) {
    final isActive = link.status == FamilyLinkStatus.active;
    final perms = family.getChildPermissions(link.id);
    final parentLimits = family.enforcedLimits
        .where((e) => e.linkId == link.id)
        .toList();
    final parentStudies = family.enforcedStudyRules
        .where((e) => e.linkId == link.id)
        .toList();

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.cardBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: theme.border.withOpacity(0.5)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SwitchListTile.adaptive(
            contentPadding: EdgeInsets.zero,
            activeColor: AppStatsColors.mint,
            title: Text(
              'Sharing with ${link.parentName}',
              style: GoogleFonts.epilogue(
                color: theme.text,
                fontSize: 16,
                fontWeight: FontWeight.w800,
              ),
            ),
            subtitle: Text(
              isActive
                  ? 'Active · choose what ${link.parentName} can see or limit below'
                  : 'Paused · uploads stopped & parent sees nothing',
              style: GoogleFonts.manrope(
                color: isActive ? AppStatsColors.mint : AppStatsColors.yellow,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
            value: isActive,
            onChanged: (val) => family.toggleSharing(link, val),
          ),
          if (isActive) ...[
            const Divider(),
            Text(
              'PERMISSIONS FOR ${link.parentName.toUpperCase()}',
              style: GoogleFonts.manrope(
                color: theme.textSub,
                fontSize: 10,
                fontWeight: FontWeight.w800,
                letterSpacing: 1.1,
              ),
            ),
            SwitchListTile.adaptive(
              dense: true,
              contentPadding: EdgeInsets.zero,
              activeColor: AppStatsColors.mint,
              title: Text(
                'Screen time & usage',
                style: GoogleFonts.manrope(
                  color: theme.text,
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
              ),
              subtitle: Text(
                perms.shareUsage
                    ? 'Sharing daily screen time and app usage'
                    : 'Not shared with ${link.parentName}',
                style: GoogleFonts.manrope(
                  color: theme.textSub,
                  fontSize: 11,
                ),
              ),
              value: perms.shareUsage,
              onChanged: (val) =>
                  family.updateChildPermissions(link, shareUsage: val),
            ),
            SwitchListTile.adaptive(
              dense: true,
              contentPadding: EdgeInsets.zero,
              activeColor: AppStatsColors.mint,
              title: Text(
                'Habits & streaks',
                style: GoogleFonts.manrope(
                  color: theme.text,
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
              ),
              subtitle: Text(
                perms.shareHabits
                    ? 'Sharing completed habits and streaks'
                    : 'Not shared with ${link.parentName}',
                style: GoogleFonts.manrope(
                  color: theme.textSub,
                  fontSize: 11,
                ),
              ),
              value: perms.shareHabits,
              onChanged: (val) =>
                  family.updateChildPermissions(link, shareHabits: val),
            ),
            SwitchListTile.adaptive(
              dense: true,
              contentPadding: EdgeInsets.zero,
              activeColor: AppStatsColors.mint,
              title: Text(
                'App limits & blocking',
                style: GoogleFonts.manrope(
                  color: theme.text,
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
              ),
              subtitle: Text(
                perms.allowLimits
                    ? 'Enforced even if Control Apps is OFF'
                    : 'Off · parent app blocks are paused',
                style: GoogleFonts.manrope(
                  color: perms.allowLimits
                      ? AppStatsColors.mint
                      : AppStatsColors.yellow,
                  fontSize: 11,
                ),
              ),
              value: perms.allowLimits,
              onChanged: (val) =>
                  family.updateChildPermissions(link, allowLimits: val),
            ),
          ],
          if (isActive &&
              perms.allowLimits &&
              (parentLimits.isNotEmpty || parentStudies.isNotEmpty)) ...[
            const Divider(),
            Text(
              'LIMITS FROM ${link.parentName.toUpperCase()} (READ-ONLY)',
              style: GoogleFonts.manrope(
                color: theme.textSub,
                fontSize: 10,
                fontWeight: FontWeight.w800,
                letterSpacing: 1.1,
              ),
            ),
            const SizedBox(height: 6),
            ...parentStudies.map((s) => Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Text(
                    '• Study hours ${s.settings.start}–${s.settings.end} (${s.settings.blockedPackages.length} apps blocked)',
                    style: GoogleFonts.manrope(color: theme.text, fontSize: 12),
                  ),
                )),
            ...parentLimits.map((l) => Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Text(
                    l.limit.blocked
                        ? '• ${l.limit.packageName}: Always blocked'
                        : '• ${l.limit.packageName}: ${l.limit.dailyMinutes}m/day, ${l.limit.maxOpens} opens',
                    style: GoogleFonts.manrope(color: theme.text, fontSize: 12),
                  ),
                )),
          ],
          const SizedBox(height: 8),
          Row(
            children: [
              TextButton.icon(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) =>
                        _WhatIsSharedScreen(parentName: link.parentName),
                  ),
                ),
                icon: Icon(Icons.info_outline_rounded,
                    size: 16, color: theme.textSub),
                label: Text(
                  'What is shared',
                  style: GoogleFonts.manrope(
                    color: theme.text,
                    fontWeight: FontWeight.w700,
                    fontSize: 12,
                  ),
                ),
              ),
              const Spacer(),
              TextButton(
                onPressed: () => _confirmStopAndLeave(link),
                child: Text(
                  'Stop sharing and leave',
                  style: GoogleFonts.manrope(
                    color: AppStatsColors.rose,
                    fontWeight: FontWeight.w700,
                    fontSize: 12,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _emptySectionCard(AppTheme theme, String text) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.cardBg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: theme.border.withOpacity(0.4)),
      ),
      child: Text(
        text,
        style: GoogleFonts.manrope(
          color: theme.textSub,
          fontSize: 13,
          height: 1.45,
        ),
      ),
    );
  }
}

class _ConsentScreen extends StatefulWidget {
  final FamilyLink link;

  const _ConsentScreen({required this.link});

  @override
  State<_ConsentScreen> createState() => _ConsentScreenState();
}

class _ConsentScreenState extends State<_ConsentScreen> {
  bool _submitting = false;

  Future<void> _respond(bool allow) async {
    setState(() => _submitting = true);
    final ok = await FamilyService.instance
        .respondToInvite(widget.link, allow: allow);
    if (!mounted) return;
    setState(() => _submitting = false);
    if (ok) {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = ThemeService.instance.current;

    return Scaffold(
      backgroundColor: theme.bg,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.close_rounded, color: theme.text),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'FAMILY LINK CONSENT',
                style: GoogleFonts.manrope(
                  color: theme.accent,
                  fontSize: 11,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1.6,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                widget.link.parentUsername != null &&
                        widget.link.parentUsername!.isNotEmpty
                    ? '${widget.link.parentName} (@${widget.link.parentUsername}) wants to see:'
                    : '${widget.link.parentName} wants to see:',
                style: GoogleFonts.epilogue(
                  color: theme.text,
                  fontSize: 24,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 24),
              _consentItem(
                theme,
                Icons.phone_android_rounded,
                'Your screen time and app usage',
              ),
              const SizedBox(height: 14),
              _consentItem(
                theme,
                Icons.local_fire_department_rounded,
                'Your habit progress and streak',
              ),
              const SizedBox(height: 14),
              _consentItem(
                theme,
                Icons.timer_rounded,
                'Set app limits and study hours for you',
              ),
              const SizedBox(height: 24),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: theme.cardBg,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: theme.border.withOpacity(0.5)),
                ),
                child: Text(
                  'PeakMomentum never collects messages, screenshots, keystrokes, location, or browsing history. You can pause or stop sharing anytime with one switch.',
                  style: GoogleFonts.manrope(
                    color: theme.textSub,
                    fontSize: 12,
                    height: 1.5,
                  ),
                ),
              ),
              const Spacer(),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: theme.accent,
                    foregroundColor: theme.onAccent,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  onPressed: _submitting ? null : () => _respond(true),
                  child: _submitting
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Text(
                          'Allow',
                          style: GoogleFonts.manrope(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                ),
              ),
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                child: TextButton(
                  onPressed: _submitting ? null : () => _respond(false),
                  child: Text(
                    'Not now',
                    style: GoogleFonts.manrope(
                      color: theme.textSub,
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _consentItem(AppTheme theme, IconData icon, String text) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: theme.cardBg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: theme.border.withOpacity(0.5)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: theme.accent.withOpacity(0.15),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: theme.accent, size: 20),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Text(
              text,
              style: GoogleFonts.manrope(
                color: theme.text,
                fontSize: 14,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _WhatIsSharedScreen extends StatelessWidget {
  final String parentName;

  const _WhatIsSharedScreen({required this.parentName});

  @override
  Widget build(BuildContext context) {
    final theme = ThemeService.instance.current;
    return Scaffold(
      backgroundColor: theme.bg,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back_ios_new_rounded, color: theme.text),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Text(
          'What is shared',
          style: GoogleFonts.epilogue(
            color: theme.text,
            fontSize: 19,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'SHARED WITH $parentName (ONLY WHEN SWITCH IS ON)',
            style: GoogleFonts.manrope(
              color: AppStatsColors.mint,
              fontSize: 11,
              fontWeight: FontWeight.w900,
              letterSpacing: 1.2,
            ),
          ),
          const SizedBox(height: 10),
          _itemCard(theme, Icons.phone_android_rounded, AppStatsColors.mint,
              'Your screen time and app usage (daily totals, pickups, top apps)'),
          _itemCard(theme, Icons.local_fire_department_rounded,
              AppStatsColors.mint, 'Your habit progress, completion, and streak'),
          _itemCard(theme, Icons.timer_rounded, AppStatsColors.mint,
              'App limits and study hours set for your device'),
          const SizedBox(height: 20),
          Text(
            'NEVER COLLECTED',
            style: GoogleFonts.manrope(
              color: AppStatsColors.rose,
              fontSize: 11,
              fontWeight: FontWeight.w900,
              letterSpacing: 1.2,
            ),
          ),
          const SizedBox(height: 10),
          _itemCard(theme, Icons.chat_bubble_outline_rounded,
              AppStatsColors.rose, 'Messages or notifications'),
          _itemCard(theme, Icons.screenshot_rounded, AppStatsColors.rose,
              'Screenshots or screen recordings'),
          _itemCard(theme, Icons.keyboard_rounded, AppStatsColors.rose,
              'Keystrokes or passwords'),
          _itemCard(theme, Icons.location_off_rounded, AppStatsColors.rose,
              'Location or GPS history'),
          _itemCard(theme, Icons.public_off_rounded, AppStatsColors.rose,
              'Browsing history or search queries'),
        ],
      ),
    );
  }

  Widget _itemCard(
      AppTheme theme, IconData icon, Color color, String text) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: theme.cardBg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: theme.border.withOpacity(0.4)),
      ),
      child: Row(
        children: [
          Icon(icon, color: color, size: 20),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              text,
              style: GoogleFonts.manrope(
                color: theme.text,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _TextPromptDialog extends StatefulWidget {
  final String title;
  final String labelText;
  final String confirmLabel;
  final TextCapitalization textCapitalization;
  final double? letterSpacing;
  final bool boldInput;

  const _TextPromptDialog({
    required this.title,
    required this.labelText,
    required this.confirmLabel,
    this.textCapitalization = TextCapitalization.none,
    this.letterSpacing,
    this.boldInput = false,
  });

  @override
  State<_TextPromptDialog> createState() => _TextPromptDialogState();
}

class _TextPromptDialogState extends State<_TextPromptDialog> {
  final TextEditingController _ctrl = TextEditingController();

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = ThemeService.instance.current;
    return AlertDialog(
      backgroundColor: theme.cardBg,
      title: Text(
        widget.title,
        style: GoogleFonts.epilogue(
          color: theme.text,
          fontWeight: FontWeight.w800,
        ),
      ),
      content: TextField(
        controller: _ctrl,
        autofocus: true,
        textCapitalization: widget.textCapitalization,
        style: GoogleFonts.manrope(
          color: theme.text,
          fontWeight: widget.boldInput ? FontWeight.w800 : null,
          letterSpacing: widget.letterSpacing,
        ),
        decoration: InputDecoration(
          labelText: widget.labelText,
          labelStyle: GoogleFonts.manrope(color: theme.textSub),
          filled: true,
          fillColor: theme.surfaceVariant,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide.none,
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child:
              Text('Cancel', style: GoogleFonts.manrope(color: theme.textSub)),
        ),
        ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: theme.accent,
            foregroundColor: theme.onAccent,
          ),
          onPressed: () => Navigator.of(context).pop(_ctrl.text.trim()),
          child: Text(widget.confirmLabel,
              style: GoogleFonts.manrope(fontWeight: FontWeight.w800)),
        ),
      ],
    );
  }
}

class _InviteDialogResult {
  final String? username;
  final bool useCodeInstead;

  const _InviteDialogResult._({this.username, this.useCodeInstead = false});

  const _InviteDialogResult.username(String u) : this._(username: u);
  const _InviteDialogResult.useCode() : this._(useCodeInstead: true);
}

class _InviteByIdDialog extends StatefulWidget {
  const _InviteByIdDialog();

  @override
  State<_InviteByIdDialog> createState() => _InviteByIdDialogState();
}

class _InviteByIdDialogState extends State<_InviteByIdDialog> {
  final TextEditingController _ctrl = TextEditingController();

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = ThemeService.instance.current;
    return AlertDialog(
      backgroundColor: theme.cardBg,
      title: Text(
        'Add someone in-app',
        style: GoogleFonts.epilogue(
          color: theme.text,
          fontWeight: FontWeight.w800,
        ),
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Enter their exact PeakMomentum ID. They will get a request directly inside their PeakMomentum app — no WhatsApp or code needed.',
            style: GoogleFonts.manrope(
              color: theme.textSub,
              fontSize: 12.5,
              height: 1.45,
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _ctrl,
            autofocus: true,
            autocorrect: false,
            style: GoogleFonts.manrope(
              color: theme.text,
              fontWeight: FontWeight.w700,
            ),
            decoration: InputDecoration(
              prefixText: '@',
              prefixStyle: GoogleFonts.manrope(
                color: theme.accent,
                fontWeight: FontWeight.w900,
              ),
              labelText: 'PeakMomentum ID (e.g. sameer)',
              labelStyle: GoogleFonts.manrope(color: theme.textSub),
              filled: true,
              fillColor: theme.surfaceVariant,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide.none,
              ),
            ),
          ),
          const SizedBox(height: 6),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              style: TextButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 4),
              ),
              onPressed: () => Navigator.of(context)
                  .pop(const _InviteDialogResult.useCode()),
              icon: Icon(Icons.vpn_key_rounded, size: 15, color: theme.accent),
              label: Text(
                'Use invite code instead',
                style: GoogleFonts.manrope(
                  color: theme.accent,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child:
              Text('Cancel', style: GoogleFonts.manrope(color: theme.textSub)),
        ),
        ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: theme.accent,
            foregroundColor: theme.onAccent,
          ),
          onPressed: () => Navigator.of(context)
              .pop(_InviteDialogResult.username(_ctrl.text.trim())),
          child: Text('Send invite',
              style: GoogleFonts.manrope(fontWeight: FontWeight.w800)),
        ),
      ],
    );
  }
}
