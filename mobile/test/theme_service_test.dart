import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:peakmomentum/services/theme_service.dart';
import 'package:peakmomentum/widgets/theme_sheet.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await ThemeService.instance.init();
  });

  group('AppTheme', () {
    test('defaults to Orange with 3 distinct themes', () {
      expect(ThemeService.instance.current.id, 'orange');
      expect(ThemeService.instance.current.name, 'Orange');
      expect(AppTheme.all.map((t) => t.name).toList(), [
        'Orange',
        'White',
        'Green',
      ]);

      final bgs = AppTheme.all.map((t) => t.background.toARGB32()).toSet();
      final accents = AppTheme.all.map((t) => t.accent.toARGB32()).toSet();
      expect(bgs.length, 3);
      expect(accents.length, 3);
      expect(AppTheme.white.isDark, isFalse);
      expect(AppTheme.orange.isDark, isTrue);
      expect(AppTheme.green.isDark, isTrue);
    });

    test('maps legacy saved theme IDs cleanly', () {
      expect(AppTheme.fromId('dark').id, 'orange');
      expect(AppTheme.fromId('light').id, 'white');
      expect(AppTheme.fromId('black').id, 'orange');
      expect(AppTheme.fromId('midnight').id, 'orange');
      expect(AppTheme.fromId('emerald').id, 'green');
      expect(AppTheme.fromId('aura').id, 'orange');
      expect(AppTheme.fromId('unknown').id, 'orange');
    });
  });

  group('ThemeService', () {
    test('switches themes, notifies listeners, and persists canonical id', () async {
      int notifications = 0;
      void listener() => notifications++;
      ThemeService.instance.addListener(listener);
      addTearDown(() => ThemeService.instance.removeListener(listener));

      await ThemeService.instance.setTheme('green');
      expect(ThemeService.instance.current.id, 'green');
      expect(notifications, 1);

      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString('pm-theme'), 'green');

      await ThemeService.instance.setTheme('light');
      expect(ThemeService.instance.current.id, 'white');
      expect(prefs.getString('pm-theme'), 'white');
    });
  });

  group('ThemeSheet', () {
    testWidgets('previews on tap and applies only when APPLY is tapped', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => ElevatedButton(
                onPressed: () => ThemeSheet.show(context),
                child: const Text('OPEN'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('OPEN'));
      await tester.pumpAndSettle();

      // Tap Green swatch — should NOT mutate ThemeService until APPLY is pressed
      await tester.tap(find.text('Green'));
      await tester.pumpAndSettle();
      expect(ThemeService.instance.current.id, 'orange');
      expect(find.text('APPLY GREEN'), findsOneWidget);

      // Tap APPLY GREEN — should persist and close
      await tester.tap(find.text('APPLY GREEN'));
      await tester.pumpAndSettle();
      expect(ThemeService.instance.current.id, 'green');
    });
  });
}
