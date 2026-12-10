import 'package:material_ui/material_ui.dart';

abstract final class XzSpacing {
  static const double sp1 = 4;
  static const double sp2 = 8;
  static const double sp3 = 12;
  static const double sp4 = 16;
  static const double sp5 = 20;
  static const double sp6 = 24;
  static const double sp8 = 32;
  static const double sp10 = 40;
}

abstract final class XzRadius {
  static const double xs = 8;
  static const double sm = 12;
  static const double md = 16;
  static const double lg = 20;
  static const double xl = 28;
}

abstract final class XzMotion {
  static const Duration fast = Duration(milliseconds: 120);
  static const Duration medium = Duration(milliseconds: 220);
  static const Duration slow = Duration(milliseconds: 320);
  static const Curve curve = Cubic(0.2, 0.8, 0.2, 1);

  static Duration resolve(BuildContext context, Duration duration) {
    return MediaQuery.disableAnimationsOf(context) ? Duration.zero : duration;
  }
}

@immutable
class XzColors extends ThemeExtension<XzColors> {
  const XzColors({
    required this.card,
    required this.primarySoft,
    required this.onPrimarySoft,
    required this.secondarySoft,
    required this.onSecondarySoft,
    required this.heroGradientStart,
    required this.heroGradientMid,
    required this.heroGradientEnd,
    required this.onHero,
    required this.onHeroVariant,
    required this.heroCta,
    required this.onHeroCta,
    required this.dock,
    required this.restBar,
    required this.onRestBar,
    required this.focusRing,
    required this.muscleIdle,
    required this.muscleHot,
    required this.muscleHotLight,
    required this.muscleGlow,
    required this.muscleRecover,
    required this.muscleHatch,
    required this.muscleSelect,
    required this.muscleInert,
    required this.muscleHair,
    required this.muscleLine,
    required this.muscleSilhouetteFill,
    required this.muscleSilhouetteStroke,
  });

  final Color card;
  final Color primarySoft;
  final Color onPrimarySoft;
  final Color secondarySoft;
  final Color onSecondarySoft;
  final Color heroGradientStart;
  final Color heroGradientMid;
  final Color heroGradientEnd;
  final Color onHero;
  final Color onHeroVariant;
  final Color heroCta;
  final Color onHeroCta;
  final Color dock;
  final Color restBar;
  final Color onRestBar;
  final Color focusRing;
  final Color muscleIdle;
  final Color muscleHot;
  final Color muscleHotLight;
  final Color muscleGlow;
  final Color muscleRecover;
  final Color muscleHatch;
  final Color muscleSelect;
  final Color muscleInert;
  final Color muscleHair;
  final Color muscleLine;
  final Color muscleSilhouetteFill;
  final Color muscleSilhouetteStroke;

  LinearGradient get heroGradient => LinearGradient(
    begin: const Alignment(-0.4, -1),
    end: const Alignment(0.4, 1),
    stops: const <double>[0, 0.52, 1],
    colors: <Color>[heroGradientStart, heroGradientMid, heroGradientEnd],
  );

  static const XzColors light = XzColors(
    card: Color(0xFFFFFFFF),
    primarySoft: Color(0xFFFCE6DC),
    onPrimarySoft: Color(0xFF6A240E),
    secondarySoft: Color(0xFFFBEBD0),
    onSecondarySoft: Color(0xFF5A3A04),
    heroGradientStart: Color(0xFFFFE6D1),
    heroGradientMid: Color(0xFFFBC29D),
    heroGradientEnd: Color(0xFFF5A67D),
    onHero: Color(0xFF2E1408),
    onHeroVariant: Color(0xFF5C2C17),
    heroCta: Color(0xFF2F1A10),
    onHeroCta: Color(0xFFFFF3EA),
    dock: Color(0xEDFFFCF8),
    restBar: Color(0xF030221B),
    onRestBar: Color(0xFFFFF3EA),
    focusRing: Color(0xFF7A2E14),
    muscleIdle: Color(0xFFDECBB9),
    muscleHot: Color(0xFFE0663C),
    muscleHotLight: Color(0xFFF69970),
    muscleGlow: Color(0x52E86E45),
    muscleRecover: Color(0xFFF1BC6D),
    muscleHatch: Color(0x998A540B),
    muscleSelect: Color(0xFFE0663C),
    muscleInert: Color(0xFFEBE0D3),
    muscleHair: Color(0xFFAF9380),
    muscleLine: Color(0xB8FBF6F0),
    muscleSilhouetteFill: Color(0xFFF3E9DE),
    muscleSilhouetteStroke: Color(0xFFCBB8A8),
  );

  static const XzColors dark = XzColors(
    card: Color(0xFF241C18),
    primarySoft: Color(0xFF47251A),
    onPrimarySoft: Color(0xFFFFD9CB),
    secondarySoft: Color(0xFF45321A),
    onSecondarySoft: Color(0xFFFFE1B4),
    heroGradientStart: Color(0xFF5C2F1E),
    heroGradientMid: Color(0xFF4A2517),
    heroGradientEnd: Color(0xFF361C12),
    onHero: Color(0xFFFFF0E6),
    onHeroVariant: Color(0xFFF3CDB9),
    heroCta: Color(0xFFF08A63),
    onHeroCta: Color(0xFF2E1207),
    dock: Color(0xED221B17),
    restBar: Color(0xF248362C),
    onRestBar: Color(0xFFFFF3EA),
    focusRing: Color(0xFFFFD0BF),
    muscleIdle: Color(0xFF56443A),
    muscleHot: Color(0xFFEA764E),
    muscleHotLight: Color(0xFFFFAF8A),
    muscleGlow: Color(0x66FF956B),
    muscleRecover: Color(0xFFE7B263),
    muscleHatch: Color(0xA64E3004),
    muscleSelect: Color(0xFFFFB296),
    muscleInert: Color(0xFF3E312A),
    muscleHair: Color(0xFF7B6355),
    muscleLine: Color(0x991E1714),
    muscleSilhouetteFill: Color(0xFF2F2520),
    muscleSilhouetteStroke: Color(0xFF6B574B),
  );

  @override
  XzColors copyWith({
    Color? card,
    Color? primarySoft,
    Color? onPrimarySoft,
    Color? secondarySoft,
    Color? onSecondarySoft,
    Color? heroGradientStart,
    Color? heroGradientMid,
    Color? heroGradientEnd,
    Color? onHero,
    Color? onHeroVariant,
    Color? heroCta,
    Color? onHeroCta,
    Color? dock,
    Color? restBar,
    Color? onRestBar,
    Color? focusRing,
    Color? muscleIdle,
    Color? muscleHot,
    Color? muscleHotLight,
    Color? muscleGlow,
    Color? muscleRecover,
    Color? muscleHatch,
    Color? muscleSelect,
    Color? muscleInert,
    Color? muscleHair,
    Color? muscleLine,
    Color? muscleSilhouetteFill,
    Color? muscleSilhouetteStroke,
  }) {
    return XzColors(
      card: card ?? this.card,
      primarySoft: primarySoft ?? this.primarySoft,
      onPrimarySoft: onPrimarySoft ?? this.onPrimarySoft,
      secondarySoft: secondarySoft ?? this.secondarySoft,
      onSecondarySoft: onSecondarySoft ?? this.onSecondarySoft,
      heroGradientStart: heroGradientStart ?? this.heroGradientStart,
      heroGradientMid: heroGradientMid ?? this.heroGradientMid,
      heroGradientEnd: heroGradientEnd ?? this.heroGradientEnd,
      onHero: onHero ?? this.onHero,
      onHeroVariant: onHeroVariant ?? this.onHeroVariant,
      heroCta: heroCta ?? this.heroCta,
      onHeroCta: onHeroCta ?? this.onHeroCta,
      dock: dock ?? this.dock,
      restBar: restBar ?? this.restBar,
      onRestBar: onRestBar ?? this.onRestBar,
      focusRing: focusRing ?? this.focusRing,
      muscleIdle: muscleIdle ?? this.muscleIdle,
      muscleHot: muscleHot ?? this.muscleHot,
      muscleHotLight: muscleHotLight ?? this.muscleHotLight,
      muscleGlow: muscleGlow ?? this.muscleGlow,
      muscleRecover: muscleRecover ?? this.muscleRecover,
      muscleHatch: muscleHatch ?? this.muscleHatch,
      muscleSelect: muscleSelect ?? this.muscleSelect,
      muscleInert: muscleInert ?? this.muscleInert,
      muscleHair: muscleHair ?? this.muscleHair,
      muscleLine: muscleLine ?? this.muscleLine,
      muscleSilhouetteFill: muscleSilhouetteFill ?? this.muscleSilhouetteFill,
      muscleSilhouetteStroke:
          muscleSilhouetteStroke ?? this.muscleSilhouetteStroke,
    );
  }

  @override
  XzColors lerp(ThemeExtension<XzColors>? other, double t) {
    if (other is! XzColors) {
      return this;
    }
    return XzColors(
      card: Color.lerp(card, other.card, t) ?? card,
      primarySoft: Color.lerp(primarySoft, other.primarySoft, t) ?? primarySoft,
      onPrimarySoft:
          Color.lerp(onPrimarySoft, other.onPrimarySoft, t) ?? onPrimarySoft,
      secondarySoft:
          Color.lerp(secondarySoft, other.secondarySoft, t) ?? secondarySoft,
      onSecondarySoft:
          Color.lerp(onSecondarySoft, other.onSecondarySoft, t) ??
          onSecondarySoft,
      heroGradientStart:
          Color.lerp(heroGradientStart, other.heroGradientStart, t) ??
          heroGradientStart,
      heroGradientMid:
          Color.lerp(heroGradientMid, other.heroGradientMid, t) ??
          heroGradientMid,
      heroGradientEnd:
          Color.lerp(heroGradientEnd, other.heroGradientEnd, t) ??
          heroGradientEnd,
      onHero: Color.lerp(onHero, other.onHero, t) ?? onHero,
      onHeroVariant:
          Color.lerp(onHeroVariant, other.onHeroVariant, t) ?? onHeroVariant,
      heroCta: Color.lerp(heroCta, other.heroCta, t) ?? heroCta,
      onHeroCta: Color.lerp(onHeroCta, other.onHeroCta, t) ?? onHeroCta,
      dock: Color.lerp(dock, other.dock, t) ?? dock,
      restBar: Color.lerp(restBar, other.restBar, t) ?? restBar,
      onRestBar: Color.lerp(onRestBar, other.onRestBar, t) ?? onRestBar,
      focusRing: Color.lerp(focusRing, other.focusRing, t) ?? focusRing,
      muscleIdle: Color.lerp(muscleIdle, other.muscleIdle, t) ?? muscleIdle,
      muscleHot: Color.lerp(muscleHot, other.muscleHot, t) ?? muscleHot,
      muscleHotLight:
          Color.lerp(muscleHotLight, other.muscleHotLight, t) ?? muscleHotLight,
      muscleGlow: Color.lerp(muscleGlow, other.muscleGlow, t) ?? muscleGlow,
      muscleRecover:
          Color.lerp(muscleRecover, other.muscleRecover, t) ?? muscleRecover,
      muscleHatch: Color.lerp(muscleHatch, other.muscleHatch, t) ?? muscleHatch,
      muscleSelect:
          Color.lerp(muscleSelect, other.muscleSelect, t) ?? muscleSelect,
      muscleInert: Color.lerp(muscleInert, other.muscleInert, t) ?? muscleInert,
      muscleHair: Color.lerp(muscleHair, other.muscleHair, t) ?? muscleHair,
      muscleLine: Color.lerp(muscleLine, other.muscleLine, t) ?? muscleLine,
      muscleSilhouetteFill:
          Color.lerp(muscleSilhouetteFill, other.muscleSilhouetteFill, t) ??
          muscleSilhouetteFill,
      muscleSilhouetteStroke:
          Color.lerp(muscleSilhouetteStroke, other.muscleSilhouetteStroke, t) ??
          muscleSilhouetteStroke,
    );
  }
}

@immutable
class XzShadows extends ThemeExtension<XzShadows> {
  const XzShadows({
    required this.level1,
    required this.level2,
    required this.level3,
    required this.fab,
    required this.restBar,
  });

  final List<BoxShadow> level1;
  final List<BoxShadow> level2;
  final List<BoxShadow> level3;
  final List<BoxShadow> fab;
  final List<BoxShadow> restBar;

  static const XzShadows light = XzShadows(
    level1: <BoxShadow>[
      BoxShadow(color: Color(0x0F684228), offset: Offset(0, 1), blurRadius: 2),
      BoxShadow(color: Color(0x12684228), offset: Offset(0, 6), blurRadius: 20),
    ],
    level2: <BoxShadow>[
      BoxShadow(
        color: Color(0x33C46438),
        offset: Offset(0, 16),
        blurRadius: 32,
      ),
    ],
    level3: <BoxShadow>[
      BoxShadow(
        color: Color(0x2E2E160A),
        offset: Offset(0, -12),
        blurRadius: 40,
      ),
    ],
    fab: <BoxShadow>[
      BoxShadow(
        color: Color(0x57D66236),
        offset: Offset(0, 10),
        blurRadius: 22,
      ),
    ],
    restBar: <BoxShadow>[
      BoxShadow(
        color: Color(0x571E0E06),
        offset: Offset(0, 16),
        blurRadius: 36,
      ),
    ],
  );

  static const XzShadows dark = XzShadows(
    level1: <BoxShadow>[
      BoxShadow(color: Color(0x66000000), offset: Offset(0, 1), blurRadius: 2),
      BoxShadow(color: Color(0x42000000), offset: Offset(0, 6), blurRadius: 20),
    ],
    level2: <BoxShadow>[
      BoxShadow(
        color: Color(0x6B000000),
        offset: Offset(0, 16),
        blurRadius: 32,
      ),
    ],
    level3: <BoxShadow>[
      BoxShadow(
        color: Color(0x8C000000),
        offset: Offset(0, -12),
        blurRadius: 40,
      ),
    ],
    fab: <BoxShadow>[
      BoxShadow(
        color: Color(0x57D66236),
        offset: Offset(0, 10),
        blurRadius: 22,
      ),
    ],
    restBar: <BoxShadow>[
      BoxShadow(
        color: Color(0x571E0E06),
        offset: Offset(0, 16),
        blurRadius: 36,
      ),
    ],
  );

  @override
  XzShadows copyWith({
    List<BoxShadow>? level1,
    List<BoxShadow>? level2,
    List<BoxShadow>? level3,
    List<BoxShadow>? fab,
    List<BoxShadow>? restBar,
  }) {
    return XzShadows(
      level1: level1 ?? this.level1,
      level2: level2 ?? this.level2,
      level3: level3 ?? this.level3,
      fab: fab ?? this.fab,
      restBar: restBar ?? this.restBar,
    );
  }

  @override
  XzShadows lerp(ThemeExtension<XzShadows>? other, double t) {
    if (other is! XzShadows) {
      return this;
    }
    return XzShadows(
      level1: BoxShadow.lerpList(level1, other.level1, t) ?? level1,
      level2: BoxShadow.lerpList(level2, other.level2, t) ?? level2,
      level3: BoxShadow.lerpList(level3, other.level3, t) ?? level3,
      fab: BoxShadow.lerpList(fab, other.fab, t) ?? fab,
      restBar: BoxShadow.lerpList(restBar, other.restBar, t) ?? restBar,
    );
  }
}

TextStyle xzTabular(TextStyle? style) {
  return (style ?? const TextStyle()).copyWith(
    fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
  );
}

extension XzThemeContext on BuildContext {
  XzColors get xzColors =>
      Theme.of(this).extension<XzColors>() ?? XzColors.light;

  XzShadows get xzShadows =>
      Theme.of(this).extension<XzShadows>() ?? XzShadows.light;
}

const ColorScheme _lightColorScheme = ColorScheme(
  brightness: Brightness.light,
  primary: Color(0xFFA8462A),
  onPrimary: Color(0xFFFFFFFF),
  primaryContainer: Color(0xFFF08A63),
  onPrimaryContainer: Color(0xFF2E1207),
  secondary: Color(0xFF855710),
  onSecondary: Color(0xFFFFFFFF),
  secondaryContainer: Color(0xFFF2BE72),
  onSecondaryContainer: Color(0xFF3A2402),
  tertiary: Color(0xFF6E4C3C),
  onTertiary: Color(0xFFFFFFFF),
  tertiaryContainer: Color(0xFFEFDDD1),
  onTertiaryContainer: Color(0xFF3A2318),
  error: Color(0xFFA3362A),
  onError: Color(0xFFFFFFFF),
  errorContainer: Color(0xFFFBDDD6),
  onErrorContainer: Color(0xFF4E0F08),
  surface: Color(0xFFFBF8F3),
  onSurface: Color(0xFF2B231E),
  onSurfaceVariant: Color(0xFF6A5C52),
  surfaceContainerLowest: Color(0xFFFFFFFF),
  surfaceContainerLow: Color(0xFFFFFCF8),
  surfaceContainer: Color(0xFFF6F0E8),
  surfaceContainerHigh: Color(0xFFF1E8DE),
  surfaceContainerHighest: Color(0xFFEADDD0),
  outline: Color(0xFF8F7F73),
  outlineVariant: Color(0xFFEADFD3),
  inverseSurface: Color(0xFF33261F),
  onInverseSurface: Color(0xFFFCF1EA),
  inversePrimary: Color(0xFFFFB59A),
  scrim: Color(0x75231209),
  surfaceTint: Colors.transparent,
);

const ColorScheme _darkColorScheme = ColorScheme(
  brightness: Brightness.dark,
  primary: Color(0xFFFFB296),
  onPrimary: Color(0xFF571B07),
  primaryContainer: Color(0xFFF08A63),
  onPrimaryContainer: Color(0xFF2E1207),
  secondary: Color(0xFFF5C581),
  onSecondary: Color(0xFF442C00),
  secondaryContainer: Color(0xFFF2BE72),
  onSecondaryContainer: Color(0xFF3A2402),
  tertiary: Color(0xFFDDBBAA),
  onTertiary: Color(0xFF3F281D),
  tertiaryContainer: Color(0xFF4F372B),
  onTertiaryContainer: Color(0xFFF8DDD0),
  error: Color(0xFFFFB4A6),
  onError: Color(0xFF5F150C),
  errorContainer: Color(0xFF6E241A),
  onErrorContainer: Color(0xFFFFDAD3),
  surface: Color(0xFF1A1411),
  onSurface: Color(0xFFF7EEE7),
  onSurfaceVariant: Color(0xFFCCBBAE),
  surfaceContainerLowest: Color(0xFF140F0C),
  surfaceContainerLow: Color(0xFF221B17),
  surfaceContainer: Color(0xFF28201B),
  surfaceContainerHigh: Color(0xFF332924),
  surfaceContainerHighest: Color(0xFF3F332D),
  outline: Color(0xFF9E8C80),
  outlineVariant: Color(0xFF3F332C),
  inverseSurface: Color(0xFFF7EEE7),
  onInverseSurface: Color(0xFF2F231D),
  inversePrimary: Color(0xFFA8462A),
  scrim: Color(0x9E060302),
  surfaceTint: Colors.transparent,
);

const String kXiaozhuFontFamily = 'NotoSansSC';

TextTheme _buildTextTheme(ColorScheme scheme) {
  final Color ink = scheme.onSurface;
  final Color muted = scheme.onSurfaceVariant;
  return TextTheme(
    displayLarge: TextStyle(
      fontSize: 52,
      height: 1.0,
      fontWeight: FontWeight.w700,
      color: ink,
      fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
    ),
    displayMedium: TextStyle(
      fontSize: 40,
      height: 48 / 40,
      fontWeight: FontWeight.w700,
      color: ink,
      fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
    ),
    displaySmall: TextStyle(
      fontSize: 34,
      height: 42 / 34,
      fontWeight: FontWeight.w700,
      color: ink,
      fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
    ),
    headlineLarge: TextStyle(
      fontSize: 28,
      height: 36 / 28,
      fontWeight: FontWeight.w800,
      color: ink,
    ),
    headlineMedium: TextStyle(
      fontSize: 26,
      height: 34 / 26,
      fontWeight: FontWeight.w800,
      color: ink,
    ),
    headlineSmall: TextStyle(
      fontSize: 24,
      height: 32 / 24,
      fontWeight: FontWeight.w800,
      color: ink,
    ),
    titleLarge: TextStyle(
      fontSize: 20,
      height: 28 / 20,
      fontWeight: FontWeight.w800,
      color: ink,
    ),
    titleMedium: TextStyle(
      fontSize: 16,
      height: 24 / 16,
      fontWeight: FontWeight.w700,
      color: ink,
    ),
    titleSmall: TextStyle(
      fontSize: 15,
      height: 22 / 15,
      fontWeight: FontWeight.w600,
      color: ink,
    ),
    bodyLarge: TextStyle(
      fontSize: 16,
      height: 22 / 16,
      fontWeight: FontWeight.w400,
      color: ink,
    ),
    bodyMedium: TextStyle(
      fontSize: 14,
      height: 22 / 14,
      fontWeight: FontWeight.w400,
      color: ink,
    ),
    bodySmall: TextStyle(
      fontSize: 12,
      height: 18 / 12,
      fontWeight: FontWeight.w400,
      color: muted,
    ),
    labelLarge: TextStyle(
      fontSize: 14,
      height: 20 / 14,
      fontWeight: FontWeight.w700,
      color: ink,
    ),
    labelMedium: TextStyle(
      fontSize: 13,
      height: 18 / 13,
      fontWeight: FontWeight.w600,
      color: ink,
    ),
    labelSmall: TextStyle(
      fontSize: 11,
      height: 16 / 11,
      fontWeight: FontWeight.w600,
      color: muted,
    ),
  ).apply(fontFamily: kXiaozhuFontFamily);
}

ThemeData _buildThemeData({
  required ColorScheme colorScheme,
  required XzColors xzColors,
  required XzShadows xzShadows,
}) {
  final TextTheme textTheme = _buildTextTheme(colorScheme);

  return ThemeData(
    useMaterial3: true,
    brightness: colorScheme.brightness,
    colorScheme: colorScheme,
    fontFamily: kXiaozhuFontFamily,
    scaffoldBackgroundColor: colorScheme.surface,
    textTheme: textTheme,
    extensions: <ThemeExtension<dynamic>>[xzColors, xzShadows],
    appBarTheme: AppBarTheme(
      backgroundColor: colorScheme.surface,
      foregroundColor: colorScheme.onSurface,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
    ),
    cardTheme: CardThemeData(
      color: xzColors.card,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(XzRadius.lg),
      ),
    ),
    dividerTheme: DividerThemeData(
      color: colorScheme.outlineVariant,
      thickness: 1,
      space: 1,
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: colorScheme.primaryContainer,
        foregroundColor: colorScheme.onPrimaryContainer,
        minimumSize: const Size(0, 48),
        padding: const EdgeInsets.symmetric(horizontal: 20),
        shape: const StadiumBorder(),
        textStyle: textTheme.labelLarge,
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: colorScheme.primary,
        minimumSize: const Size(44, 44),
        padding: const EdgeInsets.symmetric(horizontal: 12),
        shape: const StadiumBorder(),
        textStyle: textTheme.labelLarge,
      ),
    ),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith<Color>((
        Set<WidgetState> states,
      ) {
        if (states.contains(WidgetState.selected)) {
          return colorScheme.onPrimary;
        }
        return colorScheme.outline;
      }),
      trackColor: WidgetStateProperty.resolveWith<Color>((
        Set<WidgetState> states,
      ) {
        if (states.contains(WidgetState.selected)) {
          return colorScheme.primary;
        }
        return colorScheme.surfaceContainerHighest;
      }),
      trackOutlineColor: WidgetStateProperty.resolveWith<Color>((
        Set<WidgetState> states,
      ) {
        if (states.contains(WidgetState.selected)) {
          return colorScheme.primary;
        }
        return colorScheme.outline;
      }),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: colorScheme.surfaceContainerLowest,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(XzRadius.sm),
        borderSide: BorderSide(color: colorScheme.outline),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(XzRadius.sm),
        borderSide: BorderSide(color: colorScheme.outline),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(XzRadius.sm),
        borderSide: BorderSide(color: colorScheme.primary, width: 2),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(XzRadius.sm),
        borderSide: BorderSide(color: colorScheme.error, width: 2),
      ),
    ),
    chipTheme: ChipThemeData(
      backgroundColor: xzColors.card,
      selectedColor: colorScheme.inverseSurface,
      labelStyle: textTheme.labelMedium,
      secondaryLabelStyle: textTheme.labelMedium?.copyWith(
        color: colorScheme.onInverseSurface,
      ),
      side: BorderSide(color: colorScheme.outlineVariant),
      shape: const StadiumBorder(),
      showCheckmark: false,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: colorScheme.surfaceContainerLow,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      modalBarrierColor: colorScheme.scrim,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(XzRadius.xl)),
      ),
    ),
    listTileTheme: ListTileThemeData(
      contentPadding: const EdgeInsets.symmetric(
        horizontal: XzSpacing.sp4,
        vertical: XzSpacing.sp1,
      ),
      minVerticalPadding: 10,
      titleTextStyle: textTheme.titleSmall,
      subtitleTextStyle: textTheme.bodySmall,
    ),
  );
}

ThemeData buildXiaozhuTheme() {
  return _buildThemeData(
    colorScheme: _lightColorScheme,
    xzColors: XzColors.light,
    xzShadows: XzShadows.light,
  );
}

ThemeData buildXiaozhuDarkTheme() {
  return _buildThemeData(
    colorScheme: _darkColorScheme,
    xzColors: XzColors.dark,
    xzShadows: XzShadows.dark,
  );
}
