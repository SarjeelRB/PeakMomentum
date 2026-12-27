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

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  await AuthService.instance.init();
  final prefs = await SharedPreferences.getInstance();
  await prefs.remove('pm-gemini-key');
  await prefs.remove('pm_gemini_key');
  await ThemeService.instance.init();
  await LocaleService.instance.init();
  await AppSettingsService.instance.init();
  await SyncService.init();
  await ShieldService.instance.init();
  await FamilyService.instance.init();
  await RivalsService.instance.init();
  await NotificationService.instance.init();
  runApp(const PeakMomentumApp());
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
