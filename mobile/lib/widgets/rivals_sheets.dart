import 'package:flutter/material.dart';
import '../services/rivals_service.dart';
import '../services/theme_service.dart';

Future<bool> showRivalsOptInScreen(BuildContext context) async {
  final result = await Navigator.of(context).push<bool>(
    MaterialPageRoute(builder: (_) => const RivalsOptInScreen()),
  );
  return result == true;
}

class RivalsOptInScreen extends StatefulWidget {
  const RivalsOptInScreen({super.key});

  @override
  State<RivalsOptInScreen> createState() => _RivalsOptInScreenState();
}

class _RivalsOptInScreenState extends State<RivalsOptInScreen> {
  final _usernameCtrl = TextEditingController();
  bool _showOnLeaderboards = false; // Off by default
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final rivals = RivalsService.instance;
    if (rivals.username != null && rivals.username!.isNotEmpty) {
      _usernameCtrl.text = rivals.username!;
    }
    _showOnLeaderboards = rivals.hasOptedIn ? rivals.showOnLeaderboards : false;
  }

  @override
  void dispose() {
    _usernameCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await RivalsService.instance.claimUsernameAndSetVisibility(
        rawUsername: _usernameCtrl.text,
        showOnLeaderboards: _showOnLeaderboards,
      );
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } on RivalsException catch (e) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = e.message;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = 'Something went wrong. Please try again.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = ThemeService.instance.current;

    return Scaffold(
      backgroundColor: theme.background,
      appBar: AppBar(
        backgroundColor: theme.background,
        elevation: 0,
        iconTheme: IconThemeData(color: theme.text),
        title: Text('Rivals', style: theme.title),
      ),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.pagePadding),
        children: [
          Text('COMPETE WITH FRIENDS', style: theme.overline),
          const SizedBox(height: 6),
          GradientHeading(
            prefix: 'Join ',
            highlighted: 'Momentum Arena',
            style: theme.display,
            baseColor: theme.text,
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(AppSpacing.cardPadding),
            decoration: theme.cardDecoration,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('What is shared', style: theme.bodyStrong),
                const SizedBox(height: 8),
                _shareRow(Icons.alternate_email_rounded, 'Your chosen username',
                    AppStatsColors.coral, theme),
                _shareRow(Icons.military_tech_outlined, 'Level & current streak',
                    AppStatsColors.level, theme),
                _shareRow(Icons.bolt_rounded, 'Weekly Momentum points & tier',
                    AppStatsColors.yellow, theme),
                const SizedBox(height: 6),
                Text(
                  'Your email and real name are never shared. You can change your username, turn off visibility, or delete your public profile any time in Settings.',
                  style: theme.caption,
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.cardGap),
          Container(
            padding: const EdgeInsets.all(AppSpacing.cardPadding),
            decoration: theme.cardDecoration,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Choose a username', style: theme.bodyStrong),
                const SizedBox(height: 4),
                Text(
                  '3–20 lowercase characters (a–z, 0–9, _)',
                  style: theme.caption,
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _usernameCtrl,
                  autocorrect: false,
                  enableSuggestions: false,
                  textInputAction: TextInputAction.done,
                  style: theme.body,
                  onChanged: (_) {
                    if (_error != null) setState(() => _error = null);
                  },
                  decoration: const InputDecoration(
                    hintText: 'e.g. peak_runner',
                    prefixText: '@',
                  ),
                ),
                const SizedBox(height: 14),
                SwitchListTile.adaptive(
                  contentPadding: EdgeInsets.zero,
                  activeColor: theme.accent,
                  title: Text('Show me on leaderboards', style: theme.bodyStrong),
                  subtitle: Text(
                    _showOnLeaderboards
                        ? 'Friends can see your level, streak, and weekly points'
                        : 'Off by default — your stats stay private',
                    style: theme.caption,
                  ),
                  value: _showOnLeaderboards,
                  onChanged: (val) =>
                      setState(() => _showOnLeaderboards = val),
                ),
                if (_error != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    _error!,
                    style: theme.caption.copyWith(color: theme.danger),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 20),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: _saving ? null : _submit,
              child: _saving
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('Save & continue'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _shareRow(
      IconData icon, String label, Color color, AppTheme theme) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          Icon(icon, size: 17, color: color),
          const SizedBox(width: 10),
          Expanded(
            child: Text(label, style: theme.body.copyWith(fontSize: 13.5)),
          ),
        ],
      ),
    );
  }
}

Future<bool> showAddFriendSheet(BuildContext context) async {
  final theme = ThemeService.instance.current;
  final ctrl = TextEditingController();
  bool loading = false;
  String? error;

  final added = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setSheetState) {
        return Padding(
          padding: EdgeInsets.only(
            left: 16,
            right: 16,
            top: 16,
            bottom: MediaQuery.of(ctx).viewInsets.bottom + 20,
          ),
          child: Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: theme.surface,
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: theme.hairline),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Add a friend', style: theme.title),
                const SizedBox(height: 6),
                Text(
                  'Enter their Rivals username to compare weekly points.',
                  style: theme.caption,
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: ctrl,
                  autocorrect: false,
                  enableSuggestions: false,
                  style: theme.body,
                  onChanged: (_) {
                    if (error != null) setSheetState(() => error = null);
                  },
                  decoration: const InputDecoration(
                    hintText: 'username',
                    prefixText: '@',
                  ),
                ),
                if (error != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    error!,
                    style: theme.caption.copyWith(color: theme.danger),
                  ),
                ],
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: loading
                        ? null
                        : () async {
                            setSheetState(() {
                              loading = true;
                              error = null;
                            });
                            try {
                              await RivalsService.instance
                                  .addFriendByUsername(ctrl.text);
                              if (ctx.mounted) Navigator.pop(ctx, true);
                            } on RivalsException catch (e) {
                              setSheetState(() {
                                loading = false;
                                error = e.message;
                              });
                            } catch (_) {
                              setSheetState(() {
                                loading = false;
                                error = 'Could not add friend. Try again.';
                              });
                            }
                          },
                    child: loading
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Text('Add friend'),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    ),
  );
  ctrl.dispose();
  return added == true;
}
