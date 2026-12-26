import 'package:flutter_test/flutter_test.dart';
import 'package:peakmomentum/models/habit.dart';
import 'package:peakmomentum/services/voice_command_service.dart';

void main() {
  const habits = [
    Habit(id: 1, name: 'Morning Run', target: 5, unit: 'KM'),
    Habit(id: 2, name: 'Evening Reading', target: 20, unit: 'PGS'),
    Habit(id: 3, name: 'Meditation', target: 10, unit: 'MIN'),
  ];

  test('parseCommand recognizes open screen commands', () {
    final focus = VoiceCommandService.parseCommand('Open focus page', habits);
    expect(focus, isA<OpenScreenCommand>());
    expect((focus as OpenScreenCommand).target, VoiceScreenTarget.focus);

    final st = VoiceCommandService.parseCommand('show screen time', habits);
    expect((st as OpenScreenCommand).target, VoiceScreenTarget.screenTime);

    final ach = VoiceCommandService.parseCommand('go to achievements', habits);
    expect((ach as OpenScreenCommand).target, VoiceScreenTarget.achievements);

    final coach = VoiceCommandService.parseCommand('open Peak AI', habits);
    expect((coach as OpenScreenCommand).target, VoiceScreenTarget.coach);

    final settings = VoiceCommandService.parseCommand('open settings', habits);
    expect((settings as OpenScreenCommand).target, VoiceScreenTarget.settings);
  });

  test('parseCommand recognizes mark habit done commands', () {
    final cmd1 = VoiceCommandService.parseCommand('mark morning run done', habits);
    expect(cmd1, isA<CompleteHabitCommand>());
    expect((cmd1 as CompleteHabitCommand).habit.id, 1);

    final cmd2 = VoiceCommandService.parseCommand('I completed my meditation', habits);
    expect(cmd2, isA<CompleteHabitCommand>());
    expect((cmd2 as CompleteHabitCommand).habit.id, 3);

    final cmd3 = VoiceCommandService.parseCommand('complete reading', habits);
    expect(cmd3, isA<CompleteHabitCommand>());
    expect((cmd3 as CompleteHabitCommand).habit.id, 2);
  });

  test('parseCommand returns UnknownVoiceCommand for general chat text', () {
    final cmd = VoiceCommandService.parseCommand('How can I stay motivated today?', habits);
    expect(cmd, isA<UnknownVoiceCommand>());
    expect((cmd as UnknownVoiceCommand).transcript, 'How can I stay motivated today?');
  });

  test('localeTagFor maps en/hi/kn to Indian locale tags', () {
    expect(VoiceCommandService.localeTagFor('en'), 'en-IN');
    expect(VoiceCommandService.localeTagFor('hi'), 'hi-IN');
    expect(VoiceCommandService.localeTagFor('kn'), 'kn-IN');
    expect(VoiceCommandService.localeTagFor('fr'), 'en-IN');
  });

  test('parseCommand recognizes Hindi and Kannada commands with Unicode preserved', () {
    final hiFocus = VoiceCommandService.parseCommand('फोकस खोलो', habits);
    expect(hiFocus, isA<OpenScreenCommand>());
    expect((hiFocus as OpenScreenCommand).target, VoiceScreenTarget.focus);

    final knProgress = VoiceCommandService.parseCommand('ಪ್ರಗತಿ ತೋರಿಸು', habits);
    expect(knProgress, isA<OpenScreenCommand>());
    expect((knProgress as OpenScreenCommand).target, VoiceScreenTarget.progress);

    final hiHabit = VoiceCommandService.parseCommand(
      'योग हो गया',
      const [Habit(id: 9, name: 'योग', target: 15, unit: 'MIN')],
    );
    expect(hiHabit, isA<CompleteHabitCommand>());
    expect((hiHabit as CompleteHabitCommand).habit.id, 9);

    final knHabit = VoiceCommandService.parseCommand(
      'ಧ್ಯಾನ ಮುಗಿಯಿತು',
      const [Habit(id: 10, name: 'ಧ್ಯಾನ', target: 10, unit: 'MIN')],
    );
    expect(knHabit, isA<CompleteHabitCommand>());
    expect((knHabit as CompleteHabitCommand).habit.id, 10);
  });
}
