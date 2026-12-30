import 'package:flutter/material.dart';
import '../screens/main_shell.dart';
import '../screens/screen_time_screen.dart';
import '../screens/settings_screen.dart';
import '../services/habit_storage_service.dart';
import '../services/locale_service.dart';
import '../services/theme_service.dart';
import '../services/voice_command_service.dart';

/// Launches on-tap voice listening (requesting mic permission only when tapped),
/// executes open-screen or complete-habit commands, and invokes [onFallbackText]
/// when the transcript isn't a recognized app command.
Future<void> triggerVoiceCommandFlow(
  BuildContext context, {
  Future<void> Function()? onHabitsUpdated,
  void Function(String transcript)? onFallbackText,
}) async {
  final theme = ThemeService.instance.current;
  final localeTag = VoiceCommandService.localeTagFor(
    LocaleService.instance.locale.languageCode,
  );
  if (!VoiceCommandService.isSupported) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Text('Voice commands are available on Android devices.'),
        backgroundColor: theme.danger,
      ),
    );
    return;
  }

  final transcript = await showModalBottomSheet<String?>(
    context: context,
    isDismissible: false,
    enableDrag: false,
    backgroundColor: Colors.transparent,
    builder: (ctx) => _PeakVoiceSheet(localeTag: localeTag),
  );

  if (transcript == null || transcript.isEmpty || !context.mounted) return;

  final habits = await HabitStorageService.loadHabits();
  final command = VoiceCommandService.parseCommand(transcript, habits);

  if (!context.mounted) return;

  switch (command) {
    case OpenScreenCommand(:final target):
      switch (target) {
        case VoiceScreenTarget.habits:
          MainShell.switchToTab(0);
          break;
        case VoiceScreenTarget.progress:
          MainShell.switchToTab(1);
          break;
        case VoiceScreenTarget.focus:
          MainShell.switchToTab(2);
          break;
        case VoiceScreenTarget.achievements:
          MainShell.switchToTab(3);
          break;
        case VoiceScreenTarget.coach:
          MainShell.switchToTab(4);
          break;
        case VoiceScreenTarget.screenTime:
          Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => const ScreenTimeScreen()),
          );
          break;
        case VoiceScreenTarget.settings:
          Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => const SettingsScreen()),
          );
          break;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Opened ${target.name}'),
          backgroundColor: theme.accent,
        ),
      );
      break;
    case CompleteHabitCommand(:final habit):
      await VoiceCommandService.completeHabit(habit);
      if (onHabitsUpdated != null) {
        await onHabitsUpdated();
      }
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Marked "${habit.name}" done'),
          backgroundColor: theme.accent,
        ),
      );
      break;
    case UnknownVoiceCommand(:final transcript):
      if (onFallbackText != null) {
        onFallbackText(transcript);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Heard "$transcript". Try "Open Focus" or "Mark <habit> done".',
            ),
            backgroundColor: theme.surfaceHigh,
          ),
        );
      }
      break;
  }
}

class _PeakVoiceSheet extends StatefulWidget {
  final String localeTag;

  const _PeakVoiceSheet({required this.localeTag});

  @override
  State<_PeakVoiceSheet> createState() => _PeakVoiceSheetState();
}

class _PeakVoiceSheetState extends State<_PeakVoiceSheet> {
  String _status = 'Listening...';
  String _partial = '';
  double _rms = 0.0;
  bool _closing = false;
  String? _error;

  String get _localeLabel {
    switch (widget.localeTag) {
      case 'hi-IN':
        return 'HI';
      case 'kn-IN':
        return 'KN';
      default:
        return 'EN';
    }
  }

  @override
  void initState() {
    super.initState();
    _startListening();
  }

  Future<void> _startListening() async {
    try {
      final result = await VoiceCommandService.listenOnce(
        localeTag: widget.localeTag,
        onEvent: (event) {
          if (!mounted || _closing) return;
          setState(() {
            switch (event.type) {
              case 'ready':
                _status = 'Listening...';
                break;
              case 'speaking':
                _status = 'PeakMomentum is listening...';
                break;
              case 'rms':
                // Normalize Android rmsdB (~0..10) to 0..1 glow factor.
                _rms = ((event.rms + 2.0) / 12.0).clamp(0.0, 1.0);
                break;
              case 'partial':
                if (event.text != null && event.text!.trim().isNotEmpty) {
                  _partial = event.text!.trim();
                }
                break;
              case 'end':
                _status = 'Finishing up...';
                _rms = 0.0;
                break;
            }
          });
        },
      );
      if (!mounted || _closing) return;
      _closing = true;
      Navigator.of(context).pop(result);
    } on VoiceListenException catch (e) {
      if (!mounted || _closing) return;
      if (e.code == 'cancelled') {
        _closing = true;
        Navigator.of(context).pop(null);
        return;
      }
      setState(() {
        _error = e.message;
        _rms = 0.0;
        _status = 'Tap retry to speak again';
      });
    }
  }

  Future<void> _cancel() async {
    if (_closing) return;
    _closing = true;
    await VoiceCommandService.cancelListening();
    if (mounted) Navigator.of(context).pop(null);
  }

  Future<void> _done() async {
    if (_closing) return;
    setState(() {
      _status = 'Finishing up...';
      _rms = 0.0;
    });
    await VoiceCommandService.stopListening();
  }

  @override
  Widget build(BuildContext context) {
    final theme = ThemeService.instance.current;
    final outerSize = 96.0 + (_rms * 34.0);
    final midSize = 78.0 + (_rms * 18.0);

    return SafeArea(
      top: false,
      child: Container(
        margin: const EdgeInsets.fromLTRB(12, 0, 12, 12),
        padding: const EdgeInsets.fromLTRB(22, 16, 22, 22),
        decoration: BoxDecoration(
          color: theme.surface,
          borderRadius: BorderRadius.circular(28),
          border: Border.all(
            color: theme.accent.withOpacity(0.32),
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.45),
              blurRadius: 24,
              offset: const Offset(0, -4),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 38,
              height: 4,
              decoration: BoxDecoration(
                color: theme.hairline,
                borderRadius: BorderRadius.circular(999),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Icon(Icons.bolt_rounded, color: theme.accent, size: 20),
                const SizedBox(width: 6),
                Text(
                  'PeakMomentum Voice',
                  style: theme.bodyStrong.copyWith(
                    color: theme.text,
                    fontSize: 15,
                  ),
                ),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: theme.accent.withOpacity(0.14),
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(color: theme.accent.withOpacity(0.3)),
                  ),
                  child: Text(
                    _localeLabel,
                    style: theme.caption.copyWith(
                      color: theme.accent,
                      fontWeight: FontWeight.w800,
                      fontSize: 10.5,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),
            SizedBox(
              height: 132,
              child: Center(
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 90),
                  width: outerSize,
                  height: outerSize,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: (_error != null ? theme.danger : theme.accent)
                        .withOpacity(0.12 + (_rms * 0.14)),
                  ),
                  child: Center(
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 90),
                      width: midSize,
                      height: midSize,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: (_error != null ? theme.danger : theme.accent)
                            .withOpacity(0.22 + (_rms * 0.16)),
                      ),
                      child: Center(
                        child: Container(
                          width: 62,
                          height: 62,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: _error != null ? theme.danger : theme.accent,
                            boxShadow: [
                              BoxShadow(
                                color: (_error != null
                                        ? theme.danger
                                        : theme.accent)
                                    .withOpacity(0.42),
                                blurRadius: 18,
                              ),
                            ],
                          ),
                          child: Icon(
                            _error != null
                                ? Icons.mic_off_rounded
                                : Icons.mic_rounded,
                            color: Colors.black,
                            size: 30,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 14),
            Text(
              _error ?? (_partial.isNotEmpty ? '"$_partial"' : _status),
              textAlign: TextAlign.center,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style: _partial.isNotEmpty && _error == null
                  ? theme.title.copyWith(fontSize: 18, color: theme.text)
                  : theme.body.copyWith(
                      color: _error != null ? theme.danger : theme.textSecondary,
                      fontSize: 14,
                    ),
            ),
            if (_partial.isEmpty && _error == null) ...[
              const SizedBox(height: 6),
              Text(
                'Try "Ask coach..." · "Open Focus" · "Mark running done"',
                textAlign: TextAlign.center,
                style: theme.caption.copyWith(
                  color: theme.textSecondary.withOpacity(0.75),
                  fontSize: 11.5,
                ),
              ),
            ],
            const SizedBox(height: 22),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: _cancel,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: theme.textSecondary,
                      side: BorderSide(color: theme.hairline),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                    child: const Text('Cancel'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: ElevatedButton(
                    onPressed: _error != null
                        ? () {
                            setState(() {
                              _error = null;
                              _partial = '';
                              _status = 'Listening...';
                            });
                            _startListening();
                          }
                        : _done,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: theme.accent,
                      foregroundColor: Colors.black,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                    child: Text(
                      _error != null ? 'Retry' : 'Done',
                      style: const TextStyle(fontWeight: FontWeight.w800),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
