import 'package:flutter/material.dart';

import '../features/events/domain/events.dart';

/// Brand tokens for Culture Route: Bosphorus teal and deep indigo with an
/// Iznik-tile coral accent, warm paper surfaces in light mode, and a night
/// on the water in dark mode.
@immutable
class CulturePalette extends ThemeExtension<CulturePalette> {
  const CulturePalette({
    required this.heroStart,
    required this.heroEnd,
    required this.onHero,
    required this.onHeroMuted,
    required this.accent,
    required this.onAccent,
    required this.access,
    required this.workshop,
    required this.film,
    required this.music,
    required this.exhibition,
  });

  final Color heroStart;
  final Color heroEnd;
  final Color onHero;
  final Color onHeroMuted;
  final Color accent;
  final Color onAccent;
  final Color access;
  final Color workshop;
  final Color film;
  final Color music;
  final Color exhibition;

  static const light = CulturePalette(
    heroStart: Color(0xff0f4c5c),
    heroEnd: Color(0xff2a3f7a),
    onHero: Colors.white,
    onHeroMuted: Color(0xffd3ecef),
    accent: Color(0xffd9573f),
    onAccent: Colors.white,
    access: Color(0xff1f7a5c),
    workshop: Color(0xffb5562f),
    film: Color(0xff2f5fb5),
    music: Color(0xff8a3f9e),
    exhibition: Color(0xff1f7a73),
  );

  static const dark = CulturePalette(
    heroStart: Color(0xff15606f),
    heroEnd: Color(0xff34509a),
    onHero: Colors.white,
    onHeroMuted: Color(0xffd3ecef),
    accent: Color(0xffff8e77),
    onAccent: Color(0xff3a0c02),
    access: Color(0xff7fdcb8),
    workshop: Color(0xffffab84),
    film: Color(0xff9dbcff),
    music: Color(0xffe3a6f2),
    exhibition: Color(0xff7fd8cf),
  );

  LinearGradient get hero => LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [heroStart, heroEnd],
  );

  Color category(Category category) => switch (category) {
    Category.workshop => workshop,
    Category.film => film,
    Category.music => music,
    Category.exhibition => exhibition,
  };

  @override
  CulturePalette copyWith({Color? accent, Color? access}) => CulturePalette(
    heroStart: heroStart,
    heroEnd: heroEnd,
    onHero: onHero,
    onHeroMuted: onHeroMuted,
    accent: accent ?? this.accent,
    onAccent: onAccent,
    access: access ?? this.access,
    workshop: workshop,
    film: film,
    music: music,
    exhibition: exhibition,
  );

  @override
  CulturePalette lerp(CulturePalette? other, double t) {
    if (other == null) return this;
    Color mix(Color a, Color b) => Color.lerp(a, b, t)!;
    return CulturePalette(
      heroStart: mix(heroStart, other.heroStart),
      heroEnd: mix(heroEnd, other.heroEnd),
      onHero: mix(onHero, other.onHero),
      onHeroMuted: mix(onHeroMuted, other.onHeroMuted),
      accent: mix(accent, other.accent),
      onAccent: mix(onAccent, other.onAccent),
      access: mix(access, other.access),
      workshop: mix(workshop, other.workshop),
      film: mix(film, other.film),
      music: mix(music, other.music),
      exhibition: mix(exhibition, other.exhibition),
    );
  }
}

extension CultureThemeContext on BuildContext {
  CulturePalette get culture =>
      Theme.of(this).extension<CulturePalette>() ?? CulturePalette.light;
}

ThemeData buildCultureTheme(Brightness brightness) {
  final light = brightness == Brightness.light;
  final colors =
      ColorScheme.fromSeed(
        seedColor: const Color(0xff1f6f78),
        brightness: brightness,
      ).copyWith(
        surface: light ? const Color(0xfffbf8f2) : const Color(0xff11181a),
        surfaceContainerLowest: light ? Colors.white : const Color(0xff0c1214),
        surfaceContainerLow: light
            ? const Color(0xfff5f1e8)
            : const Color(0xff172022),
        surfaceContainer: light
            ? const Color(0xfff0ebe0)
            : const Color(0xff1c2628),
        surfaceContainerHigh: light
            ? const Color(0xffeae4d8)
            : const Color(0xff242f31),
        surfaceContainerHighest: light
            ? const Color(0xffe3dccf)
            : const Color(0xff2d393b),
      );
  final radius = BorderRadius.circular(16);
  final base = ThemeData(
    useMaterial3: true,
    colorScheme: colors,
    brightness: brightness,
  );
  final text = base.textTheme.copyWith(
    headlineMedium: base.textTheme.headlineMedium?.copyWith(
      fontWeight: FontWeight.w800,
      letterSpacing: -0.8,
    ),
    headlineSmall: base.textTheme.headlineSmall?.copyWith(
      fontWeight: FontWeight.w800,
      letterSpacing: -0.5,
    ),
    titleLarge: base.textTheme.titleLarge?.copyWith(
      fontWeight: FontWeight.w800,
      letterSpacing: -0.3,
    ),
    titleMedium: base.textTheme.titleMedium?.copyWith(
      fontWeight: FontWeight.w700,
    ),
    labelLarge: base.textTheme.labelLarge?.copyWith(
      fontWeight: FontWeight.w700,
    ),
  );
  OutlineInputBorder border(Color color, [double width = 1]) =>
      OutlineInputBorder(
        borderRadius: radius,
        borderSide: BorderSide(color: color, width: width),
      );
  return base.copyWith(
    scaffoldBackgroundColor: colors.surface,
    textTheme: text,
    extensions: [light ? CulturePalette.light : CulturePalette.dark],
    appBarTheme: AppBarTheme(
      backgroundColor: colors.surface,
      foregroundColor: colors.onSurface,
      centerTitle: false,
      elevation: 0,
      scrolledUnderElevation: 0,
      titleTextStyle: text.titleLarge?.copyWith(
        color: colors.onSurface,
        fontSize: 22,
        letterSpacing: -0.6,
      ),
    ),
    cardTheme: CardThemeData(
      elevation: 0,
      margin: EdgeInsets.zero,
      color: colors.surfaceContainerLowest,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(color: colors.outlineVariant.withValues(alpha: 0.7)),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: colors.surfaceContainerLow,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      border: border(colors.outlineVariant),
      enabledBorder: border(colors.outlineVariant),
      focusedBorder: border(colors.primary, 2),
      errorBorder: border(colors.error),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(48, 48),
        shape: RoundedRectangleBorder(borderRadius: radius),
        textStyle: text.labelLarge?.copyWith(fontSize: 15),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(48, 48),
        shape: RoundedRectangleBorder(borderRadius: radius),
        side: BorderSide(color: colors.outline),
        textStyle: text.labelLarge?.copyWith(fontSize: 15),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        shape: RoundedRectangleBorder(borderRadius: radius),
        textStyle: text.labelLarge,
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      height: 72,
      elevation: 0,
      backgroundColor: colors.surfaceContainerLow,
      labelTextStyle: WidgetStateProperty.resolveWith(
        (states) => text.labelMedium?.copyWith(
          fontWeight: states.contains(WidgetState.selected)
              ? FontWeight.w800
              : FontWeight.w500,
        ),
      ),
    ),
    badgeTheme: BadgeThemeData(
      backgroundColor: light
          ? CulturePalette.light.accent
          : CulturePalette.dark.accent,
      textColor: light
          ? CulturePalette.light.onAccent
          : CulturePalette.dark.onAccent,
    ),
    segmentedButtonTheme: SegmentedButtonThemeData(
      style: SegmentedButton.styleFrom(
        shape: RoundedRectangleBorder(borderRadius: radius),
        textStyle: text.labelLarge,
      ),
    ),
    checkboxTheme: CheckboxThemeData(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: colors.surfaceContainerLow,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
    ),
    chipTheme: ChipThemeData(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      side: BorderSide(color: colors.outlineVariant),
      labelStyle: text.labelLarge,
    ),
    switchTheme: SwitchThemeData(
      thumbIcon: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.selected)
            ? const Icon(Icons.check_rounded)
            : null,
      ),
    ),
    listTileTheme: ListTileThemeData(
      shape: RoundedRectangleBorder(borderRadius: radius),
    ),
    dialogTheme: DialogThemeData(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: radius),
    ),
    progressIndicatorTheme: ProgressIndicatorThemeData(
      color: colors.primary,
      linearTrackColor: colors.primaryContainer,
    ),
    dividerTheme: DividerThemeData(color: colors.outlineVariant, space: 1),
  );
}
