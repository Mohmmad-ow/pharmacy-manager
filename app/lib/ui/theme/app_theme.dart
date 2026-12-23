import 'package:material_ui/material_ui.dart';

import 'tokens.dart';

/// What the user can customise (F19 large text and the theme settings).
@immutable
class ThemePrefs {
  const ThemePrefs({
    this.mode = ThemeMode.light,
    this.accent = PmTokens.defaultAccent,
    this.radius = 12,
    this.density = 1,
    this.textScale = 1,
    this.locale = const Locale('ar'),
    this.westernDigits = false,
  });

  final ThemeMode mode;
  final Color accent;

  /// Base corner radius in logical pixels (6 to 20).
  final double radius;

  /// 0.85 compact, 1 comfortable, 1.15 spacious.
  final double density;

  /// 1 normal, 1.2 large text.
  final double textScale;

  final Locale locale;

  /// Show 0123 instead of ٠١٢٣ in Arabic.
  final bool westernDigits;

  bool get isArabic => locale.languageCode == 'ar';

  ThemePrefs copyWith({
    ThemeMode? mode,
    Color? accent,
    double? radius,
    double? density,
    double? textScale,
    Locale? locale,
    bool? westernDigits,
  }) => ThemePrefs(
    mode: mode ?? this.mode,
    accent: accent ?? this.accent,
    radius: radius ?? this.radius,
    density: density ?? this.density,
    textScale: textScale ?? this.textScale,
    locale: locale ?? this.locale,
    westernDigits: westernDigits ?? this.westernDigits,
  );
}

/// Tokens and preferences available to widgets through Theme.of(context).
@immutable
class PmTheme extends ThemeExtension<PmTheme> {
  const PmTheme({required this.tokens, required this.prefs});

  final PmTokens tokens;
  final ThemePrefs prefs;

  double space(double step) => step * prefs.density;
  double get rSm => prefs.radius * .6;
  double get rMd => prefs.radius;
  double get rLg => prefs.radius * 1.4;

  static PmTheme of(BuildContext context) =>
      Theme.of(context).extension<PmTheme>()!;

  @override
  PmTheme copyWith({PmTokens? tokens, ThemePrefs? prefs}) =>
      PmTheme(tokens: tokens ?? this.tokens, prefs: prefs ?? this.prefs);

  @override
  PmTheme lerp(PmTheme? other, double t) =>
      t < .5 || other == null ? this : other;
}

/// Builds ThemeData from tokens and preferences.
ThemeData buildTheme(ThemePrefs prefs, Brightness brightness) {
  final t = brightness == Brightness.dark ? PmTokens.dark : PmTokens.light;
  final primaryFont = prefs.isArabic ? PmTokens.fontArabic : PmTokens.fontLatin;
  final otherFont = prefs.isArabic ? PmTokens.fontLatin : PmTokens.fontArabic;

  // A soft accent background and a text colour that is readable on it.
  final tint = Color.alphaBlend(prefs.accent.withValues(alpha: .14), t.surface);
  final onTint = Color.lerp(prefs.accent, t.text, .45)!;

  final scheme =
      ColorScheme.fromSeed(
        seedColor: prefs.accent,
        brightness: brightness,
        dynamicSchemeVariant: DynamicSchemeVariant.fidelity,
      ).copyWith(
        primary: prefs.accent,
        onPrimary: Colors.white,
        primaryContainer: prefs.accent,
        onPrimaryContainer: Colors.white,
        secondaryContainer: tint,
        onSecondaryContainer: onTint,
        surface: t.surface,
        onSurface: t.text,
        onSurfaceVariant: t.text2,
        surfaceContainerLowest: t.surface,
        surfaceContainerLow: t.surface2,
        surfaceContainer: t.surface2,
        surfaceContainerHigh: t.surface3,
        outline: t.borderStrong,
        outlineVariant: t.border,
        error: t.danger,
      );

  final r = prefs.radius;
  final controlHeight = 40 * prefs.density;
  RoundedRectangleBorder shape(double radius) =>
      RoundedRectangleBorder(borderRadius: BorderRadius.circular(radius));

  final base = ThemeData(
    useMaterial3: true,
    brightness: brightness,
    colorScheme: scheme,
    scaffoldBackgroundColor: t.bg,
    fontFamily: primaryFont,
    fontFamilyFallback: [otherFont, ...PmTokens.fallbackFonts],
    visualDensity: VisualDensity(
      horizontal: (prefs.density - 1) * 8,
      vertical: (prefs.density - 1) * 8,
    ),
    dividerColor: t.border,
    extensions: [PmTheme(tokens: t, prefs: prefs)],
  );

  return base.copyWith(
    textTheme: base.textTheme.apply(bodyColor: t.text, displayColor: t.text),
    cardTheme: CardThemeData(
      color: t.surface,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(r * 1.4),
        side: BorderSide(color: t.border),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: Size(0, controlHeight),
        shape: shape(r * .8),
        // Keeps the app's font: a bare TextStyle would fall back to the
        // platform's.
        textStyle: base.textTheme.labelLarge?.copyWith(
          fontWeight: FontWeight.w600,
        ),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: Size(0, controlHeight),
        shape: shape(r * .8),
        foregroundColor: t.text,
        side: BorderSide(color: t.borderStrong),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: t.surface,
      isDense: true,
      contentPadding: EdgeInsets.symmetric(
        horizontal: 12 * prefs.density,
        vertical: 10 * prefs.density,
      ),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(r * .8),
        borderSide: BorderSide(color: t.borderStrong),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(r * .8),
        borderSide: BorderSide(color: t.borderStrong),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(r * .8),
        borderSide: BorderSide(color: prefs.accent, width: 2),
      ),
      hintStyle: TextStyle(color: t.text3),
    ),
    // Off must not look disabled.
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.disabled)
            ? null
            : s.contains(WidgetState.selected)
            ? Colors.white
            : t.text2,
      ),
      trackColor: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.disabled)
            ? null
            : s.contains(WidgetState.selected)
            ? prefs.accent
            : t.surface,
      ),
      trackOutlineColor: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.selected) ? prefs.accent : t.text3,
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      height: 64,
      backgroundColor: t.surface,
      surfaceTintColor: Colors.transparent,
      indicatorColor: tint,
      iconTheme: WidgetStateProperty.resolveWith(
        (s) => IconThemeData(
          color: s.contains(WidgetState.selected) ? onTint : t.text2,
        ),
      ),
      labelTextStyle: WidgetStateProperty.resolveWith(
        (s) => base.textTheme.labelMedium?.copyWith(
          color: s.contains(WidgetState.selected) ? onTint : t.text2,
          fontWeight: s.contains(WidgetState.selected)
              ? FontWeight.w700
              : FontWeight.w500,
        ),
      ),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: t.surface,
      shape: shape(r * 1.4),
    ),
    navigationRailTheme: NavigationRailThemeData(
      backgroundColor: t.surface,
      indicatorColor: Color.alphaBlend(
        prefs.accent.withValues(alpha: .12),
        t.surface,
      ),
      selectedIconTheme: IconThemeData(color: prefs.accent),
      selectedLabelTextStyle: TextStyle(
        color: prefs.accent,
        fontWeight: FontWeight.w600,
      ),
      unselectedLabelTextStyle: TextStyle(color: t.text2),
    ),
    chipTheme: ChipThemeData(
      shape: shape(999),
      side: BorderSide(color: t.border),
    ),
  );
}
