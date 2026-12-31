import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import '../services/theme_service.dart';

class AppSpacing {
  AppSpacing._();

  static const double cardRadius = 16.0;
  static const double cardPadding = 16.0;
  static const double cardGap = 12.0;
  static const double pagePadding = 16.0;
  static const double inputRadius = 12.0;
  static const Duration animDuration = Duration(milliseconds: 300);
}

class AppStatsColors {
  AppStatsColors._();

  static const Color coral = Color(0xFFFF8F6B);
  static const Color yellow = Color(0xFFFFC857);
  static const Color rose = Color(0xFFF76C8A);
  static const Color lilac = Color(0xFFE4A0F7);
  static const Color mint = Color(0xFF5EE6A8);
  static const Color sky = Color(0xFF6CC5FF);

  static const Color streak = coral;
  static const Color focusTime = yellow;
  static const Color completion = rose;
  static const Color level = lilac;
  static const Color badges = mint;

  static const LinearGradient headingGradient = LinearGradient(
    colors: [coral, rose, lilac],
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
  );
}

class GradientText extends StatelessWidget {
  final String text;
  final TextStyle style;
  final Gradient? gradient;
  final TextAlign? textAlign;
  final int? maxLines;
  final TextOverflow? overflow;

  const GradientText(
    this.text, {
    super.key,
    required this.style,
    this.gradient,
    this.textAlign,
    this.maxLines,
    this.overflow,
  });

  @override
  Widget build(BuildContext context) {
    final activeGradient = gradient;
    if (activeGradient == null) {
      return Text(
        text,
        style: style.copyWith(color: ThemeService.instance.current.accent),
        textAlign: textAlign,
        maxLines: maxLines,
        overflow: overflow,
      );
    }
    return ShaderMask(
      blendMode: BlendMode.srcIn,
      shaderCallback: (bounds) => activeGradient.createShader(
        Rect.fromLTWH(0, 0, bounds.width, bounds.height),
      ),
      child: Text(
        text,
        style: style.copyWith(color: Colors.white),
        textAlign: textAlign,
        maxLines: maxLines,
        overflow: overflow,
      ),
    );
  }
}

class GradientHeading extends StatelessWidget {
  final String prefix;
  final String highlighted;
  final String suffix;
  final TextStyle style;
  final Color baseColor;

  const GradientHeading({
    super.key,
    this.prefix = '',
    required this.highlighted,
    this.suffix = '',
    required this.style,
    required this.baseColor,
  });

  @override
  Widget build(BuildContext context) {
    return Text.rich(
      TextSpan(
        style: style.copyWith(color: baseColor),
        children: [
          if (prefix.isNotEmpty) TextSpan(text: prefix),
          WidgetSpan(
            alignment: PlaceholderAlignment.baseline,
            baseline: TextBaseline.alphabetic,
            child: GradientText(highlighted, style: style),
          ),
          if (suffix.isNotEmpty) TextSpan(text: suffix),
        ],
      ),
    );
  }
}

class AppTheme {
  final String id;
  final String name;
  final Color background;
  final Color surface;
  final Color surfaceHigh;
  final Color hairline;
  final Color text;
  final Color textSecondary;
  final Color accent;
  final Color onAccent;
  final Color success;
  final Color warning;
  final Color danger;
  final bool isDark;

  const AppTheme({
    required this.id,
    required this.name,
    required this.background,
    required this.surface,
    required this.surfaceHigh,
    required this.hairline,
    required this.text,
    required this.textSecondary,
    required this.accent,
    required this.onAccent,
    required this.success,
    required this.warning,
    required this.danger,
    required this.isDark,
  });

  // Compatibility getters for existing call sites while migrating
  Color get bg => background;
  Color get cardBg => surface;
  Color get cardHighBg => surfaceHigh;
  Color get surfaceVariant => surfaceHigh;
  Color get border => hairline;
  Color get primary => accent;
  Color get primaryDark => onAccent;
  Color get textSub => textSecondary;
  Color get secondary => danger;
  Color get tertiary => warning;

  LinearGradient get headingGradient => LinearGradient(
        colors: [accent, accent],
        begin: Alignment.centerLeft,
        end: Alignment.centerRight,
      );

  SystemUiOverlayStyle get systemOverlayStyle => isDark
      ? SystemUiOverlayStyle.light.copyWith(
          statusBarColor: Colors.transparent,
          systemNavigationBarColor: surface,
          systemNavigationBarIconBrightness: Brightness.light,
        )
      : SystemUiOverlayStyle.dark.copyWith(
          statusBarColor: Colors.transparent,
          systemNavigationBarColor: surface,
          systemNavigationBarIconBrightness: Brightness.dark,
        );

  static const orange = AppTheme(
    id: 'orange',
    name: 'Orange',
    background: Color(0xFF0E0E10),
    surface: Color(0xFF17171A),
    surfaceHigh: Color(0xFF1F1F23),
    hairline: Color(0xFF2A2A2F),
    text: Color(0xFFF2F2F3),
    textSecondary: Color(0xFFA8A8B0),
    accent: Color(0xFFFF906A),
    onAccent: Color(0xFF3A1205),
    success: Color(0xFF4ADE80),
    warning: Color(0xFFFBBF24),
    danger: Color(0xFFF87171),
    isDark: true,
  );

  static const white = AppTheme(
    id: 'white',
    name: 'White',
    background: Color(0xFFF6F6F8),
    surface: Color(0xFFFFFFFF),
    surfaceHigh: Color(0xFFEFEFF2),
    hairline: Color(0xFFE2E2E7),
    text: Color(0xFF111114),
    textSecondary: Color(0xFF5E5E68),
    accent: Color(0xFFD95B32),
    onAccent: Color(0xFFFFFFFF),
    success: Color(0xFF16A34A),
    warning: Color(0xFFD97706),
    danger: Color(0xFFDC2626),
    isDark: false,
  );

  static const green = AppTheme(
    id: 'green',
    name: 'Green',
    background: Color(0xFF060D08),
    surface: Color(0xFF0C170F),
    surfaceHigh: Color(0xFF122317),
    hairline: Color(0xFF1F3A26),
    text: Color(0xFFF2FBF4),
    textSecondary: Color(0xFF8AA892),
    accent: Color(0xFF3FE06D),
    onAccent: Color(0xFF04210E),
    success: Color(0xFF4ADE80),
    warning: Color(0xFFFBBF24),
    danger: Color(0xFFF87171),
    isDark: true,
  );

  // Backward-compatible aliases
  static const dark = orange;
  static const light = white;

  static const List<AppTheme> all = [orange, white, green];

  static AppTheme fromId(String id) {
    switch (id) {
      case 'white':
      case 'light':
        return white;
      case 'green':
      case 'emerald':
        return green;
      case 'orange':
      case 'dark':
      case 'black':
      case 'midnight':
      default:
        return orange;
    }
  }

  // Typography scale: display 28/700, title 20/600, body 15/400, caption 12/500
  TextStyle get display => GoogleFonts.epilogue(
        fontSize: 28,
        fontWeight: FontWeight.w700,
        letterSpacing: 0,
        color: text,
        height: 1.2,
      );

  TextStyle get title => GoogleFonts.epilogue(
        fontSize: 20,
        fontWeight: FontWeight.w600,
        letterSpacing: 0,
        color: text,
        height: 1.25,
      );

  TextStyle get body => GoogleFonts.manrope(
        fontSize: 15,
        fontWeight: FontWeight.w400,
        letterSpacing: 0,
        color: text,
        height: 1.45,
      );

  TextStyle get bodyStrong => GoogleFonts.manrope(
        fontSize: 15,
        fontWeight: FontWeight.w600,
        letterSpacing: 0,
        color: text,
        height: 1.4,
      );

  TextStyle get caption => GoogleFonts.manrope(
        fontSize: 12,
        fontWeight: FontWeight.w500,
        letterSpacing: 0,
        color: textSecondary,
        height: 1.35,
      );

  TextStyle get overline => GoogleFonts.manrope(
        fontSize: 11,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.6,
        color: textSecondary,
      );

  BoxDecoration get cardDecoration => BoxDecoration(
        color: surface,
        borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
      );

  BoxDecoration get highCardDecoration => BoxDecoration(
        color: surfaceHigh,
        borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
      );

  ThemeData toThemeData() {
    final colorScheme = ColorScheme(
      brightness: isDark ? Brightness.dark : Brightness.light,
      primary: accent,
      onPrimary: onAccent,
      secondary: accent,
      onSecondary: onAccent,
      surface: surface,
      onSurface: text,
      surfaceContainerHighest: surfaceHigh,
      outline: hairline,
      error: danger,
      onError: Colors.white,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: isDark ? Brightness.dark : Brightness.light,
      scaffoldBackgroundColor: background,
      primaryColor: accent,
      cardColor: surface,
      dividerColor: hairline,
      colorScheme: colorScheme,
      fontFamily: GoogleFonts.manrope().fontFamily,
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          TargetPlatform.android: CupertinoPageTransitionsBuilder(),
          TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
        },
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: background,
        foregroundColor: text,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: title,
        systemOverlayStyle: systemOverlayStyle,
      ),
      cardTheme: CardThemeData(
        color: surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
        ),
      ),
      dividerTheme: DividerThemeData(
        color: hairline,
        thickness: 1,
        space: 1,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: surfaceHigh,
        hintStyle: caption.copyWith(fontSize: 14),
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppSpacing.inputRadius),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppSpacing.inputRadius),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppSpacing.inputRadius),
          borderSide: BorderSide(color: accent, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppSpacing.inputRadius),
          borderSide: BorderSide(color: danger, width: 1.2),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppSpacing.inputRadius),
          borderSide: BorderSide(color: danger, width: 1.5),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: surface,
        elevation: 0,
        height: 68,
        indicatorColor: accent.withOpacity(0.15),
        indicatorShape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
        ),
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        iconTheme: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return IconThemeData(color: accent, size: 22);
          }
          return IconThemeData(color: textSecondary, size: 22);
        }),
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return caption.copyWith(
              color: accent,
              fontWeight: FontWeight.w600,
              fontSize: 11,
            );
          }
          return caption.copyWith(
            color: textSecondary,
            fontWeight: FontWeight.w500,
            fontSize: 11,
          );
        }),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: accent,
          foregroundColor: onAccent,
          elevation: 0,
          textStyle: bodyStrong,
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 13),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: text,
          side: BorderSide(color: hairline),
          textStyle: bodyStrong,
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 13),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: surfaceHigh,
        contentTextStyle: body.copyWith(fontSize: 13.5),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
      ),
    );
  }
}
