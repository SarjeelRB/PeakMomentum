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
  String transcript;
  try {
    transcript = await VoiceCommandService.listenOnce(localeTag: localeTag);
  } on VoiceListenException catch (e) {
    if (e.code == 'cancelled' || !context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(e.message), backgroundColor: theme.danger),
    );
    return;
  }

  if (transcript.isEmpty || !context.mounted) return;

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
