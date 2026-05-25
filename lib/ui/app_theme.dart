import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'app_style_mode.dart';
import '../utils/constants.dart';

class AppRadii {
  static const double sm = 12;
  static const double md = 16;
  static const double lg = 20;
  static const double xl = 28;

  const AppRadii._();
}

class AppGradients {
  static const LinearGradient primary = LinearGradient(
    colors: [AppColors.primary, AppColors.accentBlue],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient card = LinearGradient(
    colors: [AppColors.surface2, AppColors.surface3],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient accent = LinearGradient(
    colors: [AppColors.accentBlue, AppColors.primary],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  const AppGradients._();
}

class AppChromeTheme extends ThemeExtension<AppChromeTheme> {
  final AppStyleMode styleMode;
  final Color shellBackground;
  final Color pageBackground;
  final Color appBarBackground;
  final Color appBarBorder;
  final Color appBarActionBackground;
  final Color appBarActionBorder;
  final Color navBackground;
  final Color navBorder;
  final Color navSelected;
  final Color navUnselected;
  final Color cardBackground;
  final Color cardBackgroundAlt;
  final Color cardBorder;
  final Color subtleSurface;
  final Color subtleSurfaceBorder;
  final Color sectionAction;
  final Color mutedText;
  final Color primaryAccent;
  final Color primaryAccentStrong;
  final Color toastBackground;
  final Color toastBorder;
  final Color favoriteSpotOuterStart;
  final Color favoriteSpotOuterEnd;
  final Color favoriteSpotActionBackground;
  final Color favoriteSpotActionBorder;
  final Color favoriteSpotShadow;
  final List<Color> primaryGradientColors;

  const AppChromeTheme({
    required this.styleMode,
    required this.shellBackground,
    required this.pageBackground,
    required this.appBarBackground,
    required this.appBarBorder,
    required this.appBarActionBackground,
    required this.appBarActionBorder,
    required this.navBackground,
    required this.navBorder,
    required this.navSelected,
    required this.navUnselected,
    required this.cardBackground,
    required this.cardBackgroundAlt,
    required this.cardBorder,
    required this.subtleSurface,
    required this.subtleSurfaceBorder,
    required this.sectionAction,
    required this.mutedText,
    required this.primaryAccent,
    required this.primaryAccentStrong,
    required this.toastBackground,
    required this.toastBorder,
    required this.favoriteSpotOuterStart,
    required this.favoriteSpotOuterEnd,
    required this.favoriteSpotActionBackground,
    required this.favoriteSpotActionBorder,
    required this.favoriteSpotShadow,
    required this.primaryGradientColors,
  });

  LinearGradient get primaryGradient => LinearGradient(
        colors: primaryGradientColors,
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      );

  static AppChromeTheme home() => const AppChromeTheme(
        styleMode: AppStyleMode.homeBlue,
        shellBackground: Color(0xFF749EFE),
        pageBackground: Color(0xFF749EFE),
        appBarBackground: Color(0xFF749EFE),
        appBarBorder: Color(0x33FFFFFF),
        appBarActionBackground: Color(0x22FFFFFF),
        appBarActionBorder: Color(0x2EFFFFFF),
        navBackground: Color(0xEE0F172A),
        navBorder: Color(0x19FFFFFF),
        navSelected: Color(0xFF5B8DEF),
        navUnselected: Color(0xFFB9C8F5),
        cardBackground: Color(0xFF1F2B48),
        cardBackgroundAlt: Color(0xFF16233F),
        cardBorder: Color(0x24FFFFFF),
        subtleSurface: Color(0x141B2B4D),
        subtleSurfaceBorder: Color(0x28FFFFFF),
        sectionAction: Color(0xFFFFFFFF),
        mutedText: Color(0xFFDDE7FF),
        primaryAccent: Color(0xFF5B8DEF),
        primaryAccentStrong: Color(0xFF7AA4FF),
        toastBackground: Color(0xFF5B8DEF),
        toastBorder: Color(0x2AFFFFFF),
        favoriteSpotOuterStart: Color(0xB85B8DEF),
        favoriteSpotOuterEnd: Color(0xA63D6FD6),
        favoriteSpotActionBackground: Color(0xFF16233F),
        favoriteSpotActionBorder: Color(0x24FFFFFF),
        favoriteSpotShadow: Color(0x5A1E3A8A),
        primaryGradientColors: [Color(0xFF7AA4FF), Color(0xFF5B8DEF)],
      );

  static AppChromeTheme forecast() => const AppChromeTheme(
        styleMode: AppStyleMode.forecastNavy,
        shellBackground: Color(0xFF0F172A),
        pageBackground: Color(0xFF0F172A),
        appBarBackground: Color(0xFF0F172A),
        appBarBorder: Color(0xFF1E293B),
        appBarActionBackground: Color(0xFF6B95FF),
        appBarActionBorder: Color(0x80FFFFFF),
        navBackground: Color(0xEE0B1121),
        navBorder: Color(0xFF1E293B),
        navSelected: Color(0xFF6B95FF),
        navUnselected: Color(0xFF94A3B8),
        cardBackground: Color(0xFF1F2B48),
        cardBackgroundAlt: Color(0xFF0B1121),
        cardBorder: Color(0xFF334155),
        subtleSurface: Color(0x99111827),
        subtleSurfaceBorder: Color(0xFF334155),
        sectionAction: Color(0xFF7AA4FF),
        mutedText: Color(0xFF94A3B8),
        primaryAccent: Color(0xFF7AA4FF),
        primaryAccentStrong: Color(0xFF6B95FF),
        toastBackground: Color(0xFF6B95FF),
        toastBorder: Color(0x4DFFFFFF),
        favoriteSpotOuterStart: Color(0xCC1F2B48),
        favoriteSpotOuterEnd: Color(0xCC0B1121),
        favoriteSpotActionBackground: Color(0xFF0B1121),
        favoriteSpotActionBorder: Color(0xFF334155),
        favoriteSpotShadow: Color(0x4D020617),
        primaryGradientColors: [Color(0xFF7AA4FF), Color(0xFF6B95FF)],
      );

  @override
  ThemeExtension<AppChromeTheme> copyWith({
    AppStyleMode? styleMode,
    Color? shellBackground,
    Color? pageBackground,
    Color? appBarBackground,
    Color? appBarBorder,
    Color? appBarActionBackground,
    Color? appBarActionBorder,
    Color? navBackground,
    Color? navBorder,
    Color? navSelected,
    Color? navUnselected,
    Color? cardBackground,
    Color? cardBackgroundAlt,
    Color? cardBorder,
    Color? subtleSurface,
    Color? subtleSurfaceBorder,
    Color? sectionAction,
    Color? mutedText,
    Color? primaryAccent,
    Color? primaryAccentStrong,
    Color? toastBackground,
    Color? toastBorder,
    Color? favoriteSpotOuterStart,
    Color? favoriteSpotOuterEnd,
    Color? favoriteSpotActionBackground,
    Color? favoriteSpotActionBorder,
    Color? favoriteSpotShadow,
    List<Color>? primaryGradientColors,
  }) {
    return AppChromeTheme(
      styleMode: styleMode ?? this.styleMode,
      shellBackground: shellBackground ?? this.shellBackground,
      pageBackground: pageBackground ?? this.pageBackground,
      appBarBackground: appBarBackground ?? this.appBarBackground,
      appBarBorder: appBarBorder ?? this.appBarBorder,
      appBarActionBackground: appBarActionBackground ?? this.appBarActionBackground,
      appBarActionBorder: appBarActionBorder ?? this.appBarActionBorder,
      navBackground: navBackground ?? this.navBackground,
      navBorder: navBorder ?? this.navBorder,
      navSelected: navSelected ?? this.navSelected,
      navUnselected: navUnselected ?? this.navUnselected,
      cardBackground: cardBackground ?? this.cardBackground,
      cardBackgroundAlt: cardBackgroundAlt ?? this.cardBackgroundAlt,
      cardBorder: cardBorder ?? this.cardBorder,
      subtleSurface: subtleSurface ?? this.subtleSurface,
      subtleSurfaceBorder: subtleSurfaceBorder ?? this.subtleSurfaceBorder,
      sectionAction: sectionAction ?? this.sectionAction,
      mutedText: mutedText ?? this.mutedText,
      primaryAccent: primaryAccent ?? this.primaryAccent,
      primaryAccentStrong: primaryAccentStrong ?? this.primaryAccentStrong,
      toastBackground: toastBackground ?? this.toastBackground,
      toastBorder: toastBorder ?? this.toastBorder,
      favoriteSpotOuterStart: favoriteSpotOuterStart ?? this.favoriteSpotOuterStart,
      favoriteSpotOuterEnd: favoriteSpotOuterEnd ?? this.favoriteSpotOuterEnd,
      favoriteSpotActionBackground:
          favoriteSpotActionBackground ?? this.favoriteSpotActionBackground,
      favoriteSpotActionBorder:
          favoriteSpotActionBorder ?? this.favoriteSpotActionBorder,
      favoriteSpotShadow: favoriteSpotShadow ?? this.favoriteSpotShadow,
      primaryGradientColors: primaryGradientColors ?? this.primaryGradientColors,
    );
  }

  @override
  ThemeExtension<AppChromeTheme> lerp(
    covariant ThemeExtension<AppChromeTheme>? other,
    double t,
  ) {
    if (other is! AppChromeTheme) return this;
    return AppChromeTheme(
      styleMode: t < 0.5 ? styleMode : other.styleMode,
      shellBackground: Color.lerp(shellBackground, other.shellBackground, t)!,
      pageBackground: Color.lerp(pageBackground, other.pageBackground, t)!,
      appBarBackground: Color.lerp(appBarBackground, other.appBarBackground, t)!,
      appBarBorder: Color.lerp(appBarBorder, other.appBarBorder, t)!,
      appBarActionBackground:
          Color.lerp(appBarActionBackground, other.appBarActionBackground, t)!,
      appBarActionBorder:
          Color.lerp(appBarActionBorder, other.appBarActionBorder, t)!,
      navBackground: Color.lerp(navBackground, other.navBackground, t)!,
      navBorder: Color.lerp(navBorder, other.navBorder, t)!,
      navSelected: Color.lerp(navSelected, other.navSelected, t)!,
      navUnselected: Color.lerp(navUnselected, other.navUnselected, t)!,
      cardBackground: Color.lerp(cardBackground, other.cardBackground, t)!,
      cardBackgroundAlt: Color.lerp(cardBackgroundAlt, other.cardBackgroundAlt, t)!,
      cardBorder: Color.lerp(cardBorder, other.cardBorder, t)!,
      subtleSurface: Color.lerp(subtleSurface, other.subtleSurface, t)!,
      subtleSurfaceBorder:
          Color.lerp(subtleSurfaceBorder, other.subtleSurfaceBorder, t)!,
      sectionAction: Color.lerp(sectionAction, other.sectionAction, t)!,
      mutedText: Color.lerp(mutedText, other.mutedText, t)!,
      primaryAccent: Color.lerp(primaryAccent, other.primaryAccent, t)!,
      primaryAccentStrong:
          Color.lerp(primaryAccentStrong, other.primaryAccentStrong, t)!,
      toastBackground: Color.lerp(toastBackground, other.toastBackground, t)!,
      toastBorder: Color.lerp(toastBorder, other.toastBorder, t)!,
      favoriteSpotOuterStart:
          Color.lerp(favoriteSpotOuterStart, other.favoriteSpotOuterStart, t)!,
      favoriteSpotOuterEnd:
          Color.lerp(favoriteSpotOuterEnd, other.favoriteSpotOuterEnd, t)!,
      favoriteSpotActionBackground: Color.lerp(
        favoriteSpotActionBackground,
        other.favoriteSpotActionBackground,
        t,
      )!,
      favoriteSpotActionBorder:
          Color.lerp(favoriteSpotActionBorder, other.favoriteSpotActionBorder, t)!,
      favoriteSpotShadow:
          Color.lerp(favoriteSpotShadow, other.favoriteSpotShadow, t)!,
      primaryGradientColors: t < 0.5 ? primaryGradientColors : other.primaryGradientColors,
    );
  }
}

extension AppChromeThemeX on BuildContext {
  AppChromeTheme get chrome =>
      Theme.of(this).extension<AppChromeTheme>() ?? AppChromeTheme.home();
}

ThemeData buildAppTheme({required AppStyleMode styleMode}) {
  final chrome = styleMode == AppStyleMode.homeBlue
      ? AppChromeTheme.home()
      : AppChromeTheme.forecast();
  final scheme =
      ColorScheme.fromSeed(
        seedColor: chrome.primaryAccent,
        brightness: Brightness.dark,
      ).copyWith(
        primary: chrome.primaryAccent,
        secondary: chrome.primaryAccentStrong,
        surface: chrome.cardBackgroundAlt,
      );

  final base = ThemeData(
    brightness: Brightness.dark,
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: chrome.pageBackground,
    dividerColor: AppColors.divider,
  );

  final textTheme = GoogleFonts.interTextTheme(base.textTheme).copyWith(
    titleLarge: GoogleFonts.inter(fontWeight: FontWeight.w900),
    titleMedium: GoogleFonts.inter(fontWeight: FontWeight.w800),
    titleSmall: GoogleFonts.inter(fontWeight: FontWeight.w700),
    bodyMedium: GoogleFonts.inter(fontWeight: FontWeight.w500),
    labelLarge: GoogleFonts.inter(fontWeight: FontWeight.w700),
    labelSmall: GoogleFonts.inter(fontWeight: FontWeight.w700),
  );

  return base.copyWith(
    textTheme: textTheme.apply(
      bodyColor: AppColors.textPrimary,
      displayColor: AppColors.textPrimary,
    ),
    pageTransitionsTheme: const PageTransitionsTheme(
      builders: <TargetPlatform, PageTransitionsBuilder>{
        TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
        TargetPlatform.android: CupertinoPageTransitionsBuilder(),
        TargetPlatform.macOS: CupertinoPageTransitionsBuilder(),
      },
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: chrome.appBarBackground,
      surfaceTintColor: Colors.transparent,
      foregroundColor: Colors.white,
      elevation: 0,
      shadowColor: chrome.favoriteSpotShadow,
      scrolledUnderElevation: 0,
      centerTitle: true,
      toolbarHeight: 52,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          bottom: Radius.circular(AppRadii.xl),
        ),
        side: BorderSide(color: chrome.appBarBorder),
      ),
      titleTextStyle: textTheme.titleMedium?.copyWith(
        color: Colors.white,
      ),
    ),
    cardTheme: CardThemeData(
      color: chrome.cardBackground,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadii.lg),
        side: BorderSide(color: chrome.cardBorder),
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: chrome.toastBackground,
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadii.md),
        side: BorderSide(color: chrome.toastBorder),
      ),
      contentTextStyle: textTheme.bodyMedium?.copyWith(
        fontWeight: FontWeight.w700,
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: chrome.cardBackgroundAlt,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadii.md),
        borderSide: BorderSide.none,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadii.md),
        borderSide: BorderSide(color: chrome.cardBorder),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadii.md),
        borderSide: BorderSide(
          color: chrome.primaryAccent.withValues(alpha: 0.95),
          width: 1.2,
        ),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadii.md),
        ),
        textStyle: textTheme.labelLarge,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadii.md),
        ),
        side: BorderSide(color: AppColors.surface4.withValues(alpha: 0.95)),
        textStyle: textTheme.labelLarge,
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        textStyle: textTheme.labelLarge,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadii.md),
        ),
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: chrome.navBackground,
      indicatorColor: chrome.navSelected.withValues(alpha: 0.2),
      labelTextStyle: WidgetStatePropertyAll(
        textTheme.labelSmall?.copyWith(
          color: chrome.navUnselected,
          fontWeight: FontWeight.w700,
        ),
      ),
    ),
    extensions: [chrome],
  );
}
