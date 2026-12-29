import 'package:flutter/material.dart';
import '../config/countries.dart';
import '../services/rivals_service.dart';
import '../services/theme_service.dart';

Future<bool> showRivalsOptInScreen(BuildContext context) async {
  final result = await Navigator.of(context).push<bool>(
    MaterialPageRoute(builder: (_) => const RivalsOptInScreen()),
  );
  return result == true;
}

/// Optional privacy-safe country picker (no phone number required).
/// Returns the selected 2-letter ISO code, `''` if cleared, or `null` if dismissed.
Future<String?> showCountryPickerSheet(
  BuildContext context, {
  String? currentCode,
}) async {
  final theme = ThemeService.instance.current;
  final selected = normalizeCountryCode(currentCode);

  return showModalBottomSheet<String>(
    context: context,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    builder: (ctx) {
      String query = '';
      return StatefulBuilder(
        builder: (ctx, setSheetState) {
          final q = query.trim().toLowerCase();
          final filtered = q.isEmpty
              ? countryOptions
              : countryOptions
                  .where((c) =>
                      c.name.toLowerCase().contains(q) ||
                      c.code.toLowerCase().contains(q))
                  .toList();
          return Container(
            height: MediaQuery.sizeOf(ctx).height * 0.72,
            decoration: BoxDecoration(
              color: theme.surface,
              borderRadius:
                  const BorderRadius.vertical(top: Radius.circular(24)),
              border: Border(top: BorderSide(color: theme.hairline)),
            ),
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 38,
                    height: 4,
                    decoration: BoxDecoration(
                      color: theme.textSecondary.withOpacity(0.32),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Text('Select country', style: theme.title),
                const SizedBox(height: 4),
                Text(
                  'Used only to filter Global Legends by country. No phone number is needed.',
                  style: theme.caption,
                ),
                const SizedBox(height: 12),
                TextField(
                  autofocus: false,
                  style: theme.body,
                  onChanged: (v) => setSheetState(() => query = v),
                  decoration: const InputDecoration(
                    hintText: 'Search country...',
                    prefixIcon: Icon(Icons.search_rounded),
                  ),
                ),
                const SizedBox(height: 8),
                if (selected != null)
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton(
                      onPressed: () => Navigator.pop(ctx, ''),
                      child: Text(
                        'Clear country',
                        style: theme.caption.copyWith(color: theme.danger),
                      ),
                    ),
                  ),
                Expanded(
                  child: ListView.builder(
                    itemCount: filtered.length,
                    itemBuilder: (_, i) {
                      final c = filtered[i];
                      final isSelected = c.code == selected;
                      return ListTile(
                        dense: true,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        tileColor: isSelected
                            ? theme.accent.withOpacity(0.12)
                            : Colors.transparent,
                        leading:
                            Text(c.flag, style: const TextStyle(fontSize: 22)),
                        title: Text(
                          c.name,
                          style: theme.bodyStrong.copyWith(
                            color: isSelected ? theme.accent : theme.text,
                          ),
                        ),
                        trailing: isSelected
                            ? Icon(Icons.check_rounded, color: theme.accent)
                            : Text(c.code, style: theme.caption),
                        onTap: () => Navigator.pop(ctx, c.code),
                      );
                    },
                  ),
                ),
              ],
            ),
          );
        },
      );
    },
  );
}

class RivalsOptInScreen extends StatefulWidget {
  const RivalsOptInScreen({super.key});

  @override
  State<RivalsOptInScreen> createState() => _RivalsOptInScreenState();
}

class _RivalsOptInScreenState extends State<RivalsOptInScreen> {
  final _usernameCtrl = TextEditingController();
  bool _showOnLeaderboards = false; // Off by default
  String? _countryCode;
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
    _countryCode = rivals.countryCode;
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
        countryCode: _countryCode,
        updateCountry: true,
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
    final country = findCountry(_countryCode);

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
                _shareRow(Icons.military_tech_outlined, 'Level, streak & badges',
                    AppStatsColors.level, theme),
                _shareRow(Icons.bolt_rounded, 'Weekly Momentum points & tier',
                    AppStatsColors.yellow, theme),
                _shareRow(Icons.public_rounded, 'Optional country (for filtering)',
                    AppStatsColors.sky, theme),
                const SizedBox(height: 6),
                Text(
                  'Your email, phone number, and real name are never requested or shared. You can change visibility or delete your public profile any time in Settings.',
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
                InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: () async {
                    final picked = await showCountryPickerSheet(
                      context,
                      currentCode: _countryCode,
                    );
                    if (picked == null || !mounted) return;
                    setState(() => _countryCode = picked.isEmpty ? null : picked);
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 12),
                    decoration: BoxDecoration(
                      color: theme.surfaceHigh,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      children: [
                        Text(
                          country?.flag ?? '🌍',
                          style: const TextStyle(fontSize: 20),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                country?.name ?? 'Country (optional)',
                                style: theme.bodyStrong.copyWith(fontSize: 13.5),
                              ),
                              Text(
                                'Filter Global Legends by your country',
                                style: theme.caption.copyWith(fontSize: 11),
                              ),
                            ],
                          ),
                        ),
                        Icon(Icons.chevron_right_rounded,
                            color: theme.textSecondary),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                SwitchListTile.adaptive(
                  contentPadding: EdgeInsets.zero,
                  activeColor: theme.accent,
                  title: Text('Show me on leaderboards', style: theme.bodyStrong),
                  subtitle: Text(
                    _showOnLeaderboards
                        ? 'Others can see your level, streak, badges, and weekly points'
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
