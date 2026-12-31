import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:peakmomentum/screens/screen_time_screen.dart';
import 'package:peakmomentum/services/shield_service.dart';
import 'package:peakmomentum/services/theme_service.dart';
import 'package:peakmomentum/widgets/usage_widgets.dart';

void main() {
  group('usage_widgets helpers', () {
    test('formatScreenTimeMinutes formats durations cleanly', () {
      expect(formatScreenTimeMinutes(-5), '0m');
      expect(formatScreenTimeMinutes(0), '0m');
      expect(formatScreenTimeMinutes(42), '42m');
      expect(formatScreenTimeMinutes(60), '1h');
      expect(formatScreenTimeMinutes(125), '2h 5m');
    });

    test('LocalUsageSummary handles empty map and missing data', () {
      final summary = LocalUsageSummary.fromMap(const {}, dateKey: '2026-12-26');
      expect(summary.hasData, isFalse);
      expect(summary.totalScreenMinutes, 0);
      expect(summary.apps, isEmpty);
      expect(summary.hourly.length, 24);
    });

    test('LocalUsageSummary sorts apps most used first and builds package lookup', () {
      final summary = LocalUsageSummary.fromMap(
        {
          'totalScreenMinutes': 120,
          'pickups': 14,
          'lateNightMinutes': 10,
          'hourly': List.filled(24, 5),
          'apps': [
            {'package': 'com.b', 'label': 'Beta', 'minutes': 20, 'opens': 2},
            {'package': 'com.a', 'label': 'Alpha', 'minutes': 60, 'opens': 5},
            {'package': 'com.c', 'label': 'Gamma', 'minutes': 20, 'opens': 8},
          ],
        },
        dateKey: '2026-12-26',
      );

      expect(summary.hasData, isTrue);
      expect(summary.apps.map((a) => a.label).toList(), ['Alpha', 'Gamma', 'Beta']);
      expect(summary.minutesByPackage['com.a'], 60);
      expect(summary.minutesByPackage['com.b'], 20);
    });

    test('buildLast7DaysSlots returns 7 chronological days ending at anchor', () {
      final anchor = DateTime(2026, 12, 26, 15, 30);
      final slots = buildLast7DaysSlots(anchor);
      expect(slots.length, 7);
      expect(formatUsageDateKey(slots.first), '2026-12-20');
      expect(formatUsageDateKey(slots.last), '2026-12-26');
      expect(formatUsageDayLabel(slots.last, now: anchor), 'Today');
      expect(formatUsageDayLabel(slots[5], now: anchor), 'Yesterday');
    });
  });

  group('ScreenTimeSectionCard', () {
    testWidgets('shows Usage Access button when permission is missing', (tester) async {
      bool grantedTapped = false;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ScreenTimeSectionCard(
              theme: AppTheme.orange,
              isSupported: true,
              isLoading: false,
              hasUsageAccess: false,
              todaySummary: null,
              appIconsByPackage: const {},
              onShowAll: () {},
              onGrantAccess: () => grantedTapped = true,
            ),
          ),
        ),
      );

      expect(find.text('Grant Usage Access'), findsOneWidget);
      await tester.tap(find.text('Grant Usage Access'));
      expect(grantedTapped, isTrue);
    });

    testWidgets('shows empty state when granted with no usage data', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ScreenTimeSectionCard(
              theme: AppTheme.orange,
              isSupported: true,
              isLoading: false,
              hasUsageAccess: true,
              todaySummary: LocalUsageSummary.empty('2026-12-26'),
              appIconsByPackage: const {},
              onShowAll: () {},
              onGrantAccess: () {},
            ),
          ),
        ),
      );

      expect(find.text('No screen time recorded yet today.'), findsOneWidget);
    });

    testWidgets('shows total, top 5 apps only, and Show all action', (tester) async {
      bool showAllTapped = false;
      final summary = LocalUsageSummary.fromMap(
        {
          'totalScreenMinutes': 195,
          'pickups': 10,
          'apps': [
            for (int i = 1; i <= 7; i++)
              {
                'package': 'com.app.$i',
                'label': 'App $i',
                'minutes': (8 - i) * 10,
                'opens': i,
              },
          ],
        },
        dateKey: '2026-12-26',
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: ScreenTimeSectionCard(
                theme: AppTheme.orange,
                isSupported: true,
                isLoading: false,
                hasUsageAccess: true,
                todaySummary: summary,
                appIconsByPackage: const {},
                onShowAll: () => showAllTapped = true,
                onGrantAccess: () {},
              ),
            ),
          ),
        ),
      );

      expect(find.text('3h 15m'), findsOneWidget);
      expect(find.text('App 1'), findsOneWidget);
      expect(find.text('App 5'), findsOneWidget);
      expect(find.text('App 6'), findsNothing);
      expect(find.text('App 7'), findsNothing);

      await tester.tap(find.text('Show all'));
      expect(showAllTapped, isTrue);
    });

    testWidgets('shows unsupported message on non-Android platforms', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ScreenTimeSectionCard(
              theme: AppTheme.orange,
              isSupported: false,
              isLoading: false,
              hasUsageAccess: false,
              todaySummary: null,
              appIconsByPackage: const {},
              onShowAll: () {},
              onGrantAccess: () {},
            ),
          ),
        ),
      );

      expect(find.text('Screen time is available on Android devices.'), findsOneWidget);
    });
  });

  group('ScreenTimeScreen', () {
    testWidgets('prompts for Usage Access when missing and calls openSettings', (tester) async {
      bool openedSettings = false;

      await tester.pumpWidget(
        MaterialApp(
          home: ScreenTimeScreen(
            isSupportedOverride: true,
            checkUsageAccess: () async => false,
            openUsageSettings: () async => openedSettings = true,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Grant Usage Access'), findsOneWidget);
      await tester.tap(find.text('Grant Usage Access'));
      expect(openedSettings, isTrue);
    });

    testWidgets('renders 7-day chart, switches days on tap, and handles empty days', (tester) async {
      final anchor = DateTime(2026, 12, 26);
      final dataByDate = <String, Map<String, dynamic>>{
        '2026-12-26': {
          'totalScreenMinutes': 90,
          'pickups': 12,
          'lateNightMinutes': 15,
          'hourly': List.generate(24, (h) => h == 10 ? 30 : (h == 2 ? 15 : 0)),
          'apps': [
            {'package': 'com.yt', 'label': 'YouTube', 'minutes': 60, 'opens': 4},
            {'package': 'com.ig', 'label': 'Instagram', 'minutes': 30, 'opens': 6},
          ],
        },
        '2026-12-25': {
          'totalScreenMinutes': 45,
          'pickups': 5,
          'apps': [
            {'package': 'com.docs', 'label': 'Reader', 'minutes': 45, 'opens': 2},
          ],
        },
        // 2026-12-24 intentionally missing / empty
      };

      await tester.pumpWidget(
        MaterialApp(
          home: ScreenTimeScreen(
            isSupportedOverride: true,
            initialDate: anchor,
            checkUsageAccess: () async => true,
            loadInstalledApps: () async => const <InstalledAppInfo>[],
            loadUsageSummary: (day) async =>
                dataByDate[formatUsageDateKey(day)] ?? const {},
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Today selected by default
      expect(find.text('1h 30m'), findsWidgets);
      expect(find.text('YouTube'), findsOneWidget);
      expect(find.text('Instagram'), findsOneWidget);
      expect(find.text('12 pickups'), findsOneWidget);
      expect(find.text('Late night: 15m'), findsOneWidget);

      // Tap empty day (2026-12-24)
      await tester.tap(find.byKey(const ValueKey('usage_day_2026-12-24')));
      await tester.pumpAndSettle();
      expect(
        find.text('No screen time data recorded for Thu, Dec 24.'),
        findsOneWidget,
      );

      // Tap Yesterday (2026-12-25)
      await tester.tap(find.byKey(const ValueKey('usage_day_2026-12-25')));
      await tester.pumpAndSettle();
      expect(find.text('Reader'), findsOneWidget);
      expect(find.text('YouTube'), findsNothing);
    });
  });
}
