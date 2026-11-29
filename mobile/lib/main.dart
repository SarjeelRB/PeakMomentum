import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'services/theme_service.dart';
import 'services/shield_service.dart';
import 'services/family_service.dart';
import 'screens/landing_screen.dart';
import 'screens/main_shell.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await ThemeService.instance.init();
  await ShieldService.instance.init();
  await FamilyService.instance.init();
  runApp(const PeakMomentumApp());
}

class PeakMomentumApp extends StatelessWidget {
  const PeakMomentumApp({super.key});

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: ThemeService.instance,
      builder: (context, _) {
        final t = ThemeService.instance.current;

        return MaterialApp(
          title: 'PeakMomentum',
          theme: ThemeData(
            brightness: t.isDark ? Brightness.dark : Brightness.light,
            scaffoldBackgroundColor: t.bg,
            primaryColor: t.primary,
            cardColor: t.cardBg,
            colorScheme: ColorScheme(
              brightness: t.isDark ? Brightness.dark : Brightness.light,
              primary: t.primary,
              onPrimary: t.primaryDark,
              secondary: t.secondary,
              onSecondary: Colors.white,
              surface: t.cardBg,
              onSurface: t.text,
              error: const Color(0xFFFF4D4D),
              onError: Colors.white,
            ),
            fontFamily: GoogleFonts.manrope().fontFamily,
          ),
          home: const LandingScreen(),
          routes: {
            '/landing': (_) => const LandingScreen(),
            '/app': (_) => const MainShell(),
          },
          debugShowCheckedModeBanner: false,
        );
      },
    );
  }
}
