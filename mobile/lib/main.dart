import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'firebase_options.dart';
import 'l10n/app_localizations.dart';
import 'services/app_settings_service.dart';
import 'services/auth_service.dart';
import 'services/locale_service.dart';
import 'services/theme_service.dart';
import 'services/shield_service.dart';
import 'services/family_service.dart';
import 'services/notification_service.dart';
import 'services/rivals_service.dart';
import 'services/sync_service.dart';
import 'screens/landing_screen.dart';
import 'screens/main_shell.dart';

void _warmUpBackgroundServices() {
  SharedPreferences.getInstance().then((prefs) {
    prefs.remove('pm-gemini-key');
    prefs.remove('pm_gemini_key');
  }).catchError((_) {});

  AppSettingsService.instance.init().catchError((_) {});
  SyncService.init().catchError((_) {});
  ShieldService.instance.init().catchError((_) {});
  FamilyService.instance.init().catchError((_) {});
  RivalsService.instance.init().catchError((_) {});
  NotificationService.instance.init().catchError((_) {});
}

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  // Only await the lightweight essentials required for an accurate first frame.
  await Future.wait([
    AuthService.instance.init(),
    ThemeService.instance.init(),
    LocaleService.instance.init(),
  ]);
  runApp(const PeakMomentumApp());
  // Kick off heavier platform, Firestore, and notification work without blocking UI.
  WidgetsBinding.instance.addPostFrameCallback((_) {
    _warmUpBackgroundServices();
  });
}

class PeakMomentumApp extends StatelessWidget {
  const PeakMomentumApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider<AuthService>.value(
      value: AuthService.instance,
      child: AnimatedBuilder(
        animation: Listenable.merge([
          ThemeService.instance,
          LocaleService.instance,
        ]),
        builder: (context, _) {
          final t = ThemeService.instance.current;
          final locale = LocaleService.instance.locale;

          return MaterialApp(
            title: 'PeakMomentum',
            theme: t.toThemeData(),
            locale: locale,
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: const [
              AppLocalizations.delegate,
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            builder: (context, child) => AnnotatedRegion<SystemUiOverlayStyle>(
              value: t.systemOverlayStyle,
              child: child ?? const SizedBox.shrink(),
            ),
            home: StreamBuilder<User?>(
              stream: AuthService.instance.authStateChanges,
              initialData: AuthService.instance.currentUser,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting &&
                    snapshot.data == null) {
                  return Scaffold(
                    backgroundColor: t.bg,
                    body: Center(
                      child: CircularProgressIndicator(color: t.primary),
                    ),
                  );
                }
                if (snapshot.data != null) {
                  return const MainShell();
                }
                return const LandingScreen();
              },
            ),
            routes: {
              '/landing': (_) => const LandingScreen(),
              '/app': (_) => AuthService.instance.currentUser != null
                  ? const MainShell()
                  : const LandingScreen(),
            },
            debugShowCheckedModeBanner: false,
          );
        },
      ),
    );
  }
}
