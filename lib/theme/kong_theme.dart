import 'package:material_ui/material_ui.dart';

class KongColors {
  // Light — calm rice-paper minimalist palette
  static const Color lightBg = Color(0xFFFAF9F6);
  static const Color lightSurface = Color(0xFFFFFFFF);
  static const Color lightSurfaceAlt = Color(0xFFF2F0EA);
  static const Color lightInk = Color(0xFF1C1C1A);
  static const Color lightMuted = Color(0xFF72716A);
  static const Color lightDivider = Color(0xFFE6E3DB);

  // Dark — quiet ink-stone palette
  static const Color darkBg = Color(0xFF121312);
  static const Color darkSurface = Color(0xFF1B1D1B);
  static const Color darkSurfaceAlt = Color(0xFF242624);
  static const Color darkInk = Color(0xFFEDEBE4);
  static const Color darkMuted = Color(0xFF9A988F);
  static const Color darkDivider = Color(0xFF2B2D2A);

  // Accents — restrained mineral tones
  static const Color primaryLight = Color(0xFF2F4F4F);
  static const Color primaryDark = Color(0xFF8FB8B3);
  static const Color correct = Color(0xFF3E7052);
  static const Color correctDark = Color(0xFF77B28C);
  static const Color wrong = Color(0xFFB3473B);
  static const Color wrongDark = Color(0xFFE07A6E);
}

class KongTheme {
  static ThemeData light() {
    final colorScheme = ColorScheme.fromSeed(
      seedColor: KongColors.primaryLight,
      brightness: Brightness.light,
      primary: KongColors.primaryLight,
      onPrimary: Colors.white,
      surface: KongColors.lightSurface,
      onSurface: KongColors.lightInk,
      outlineVariant: KongColors.lightDivider,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: KongColors.lightBg,
      dividerColor: KongColors.lightDivider,
      appBarTheme: const AppBarTheme(
        backgroundColor: KongColors.lightBg,
        foregroundColor: KongColors.lightInk,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: true,
      ),
      cardTheme: CardThemeData(
        color: KongColors.lightSurface,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: const BorderSide(color: KongColors.lightDivider, width: 1),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: KongColors.lightBg,
        surfaceTintColor: Colors.transparent,
        indicatorColor: KongColors.primaryLight.withValues(alpha: 0.12),
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return TextStyle(
            fontSize: 12,
            fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
            color: selected ? KongColors.primaryLight : KongColors.lightMuted,
          );
        }),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return IconThemeData(
            size: 22,
            color: selected ? KongColors.primaryLight : KongColors.lightMuted,
          );
        }),
      ),
    );
  }

  static ThemeData dark() {
    final colorScheme = ColorScheme.fromSeed(
      seedColor: KongColors.primaryDark,
      brightness: Brightness.dark,
      primary: KongColors.primaryDark,
      onPrimary: const Color(0xFF10201E),
      surface: KongColors.darkSurface,
      onSurface: KongColors.darkInk,
      outlineVariant: KongColors.darkDivider,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: KongColors.darkBg,
      dividerColor: KongColors.darkDivider,
      appBarTheme: const AppBarTheme(
        backgroundColor: KongColors.darkBg,
        foregroundColor: KongColors.darkInk,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: true,
      ),
      cardTheme: CardThemeData(
        color: KongColors.darkSurface,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: const BorderSide(color: KongColors.darkDivider, width: 1),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: KongColors.darkBg,
        surfaceTintColor: Colors.transparent,
        indicatorColor: KongColors.primaryDark.withValues(alpha: 0.16),
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return TextStyle(
            fontSize: 12,
            fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
            color: selected ? KongColors.primaryDark : KongColors.darkMuted,
          );
        }),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return IconThemeData(
            size: 22,
            color: selected ? KongColors.primaryDark : KongColors.darkMuted,
          );
        }),
      ),
    );
  }

  static Color muted(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark
          ? KongColors.darkMuted
          : KongColors.lightMuted;

  static Color surfaceAlt(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark
          ? KongColors.darkSurfaceAlt
          : KongColors.lightSurfaceAlt;

  static Color correctColor(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark
          ? KongColors.correctDark
          : KongColors.correct;

  static Color wrongColor(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark
          ? KongColors.wrongDark
          : KongColors.wrong;
}
