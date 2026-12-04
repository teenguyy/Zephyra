import 'package:material_ui/material_ui.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoPageTransitionsBuilder;
import 'package:google_fonts/google_fonts.dart';

/// ZEPHYRA colours, as a theme extension so every widget and painter reads
/// them from the active theme. Dark = matte black, light = soft off-white;
/// both use the website's teal accent and amber highlights.
@immutable
class ZPalette extends ThemeExtension<ZPalette> {
  final Color bg;
  final Color card;
  final Color cardHi; // top of the subtle card gradient
  final Color line;
  final Color text;
  final Color muted;
  final Color accent;
  final Color good;
  final Color warn;
  final Color bad;
  final Color info; // humidity
  final Color shadow;
  final Color skeleton;

  const ZPalette({
    required this.bg,
    required this.card,
    required this.cardHi,
    required this.line,
    required this.text,
    required this.muted,
    required this.accent,
    required this.good,
    required this.warn,
    required this.bad,
    required this.info,
    required this.shadow,
    required this.skeleton,
  });

  /// Brand colours shared with the ZEPHYRA website.
  static const amber = Color(0xFFE9AF45);
  static const amberDeep = Color(0xFFB97D1C);
  static const teal = Color(0xFF26B8A9);

  // Matched to the website's dark theme (globals.css design tokens).
  static const dark = ZPalette(
    bg: Color(0xFF080909),
    card: Color(0xFF191C1E),
    cardHi: Color(0xFF202427),
    line: Color(0xFF26292B),
    text: Color(0xFFF5F5F2),
    muted: Color(0xFF92999A),
    accent: teal,
    good: Color(0xFF4CC38A),
    warn: amber,
    bad: Color(0xFFE5675B),
    info: Color(0xFF6EA8FF),
    shadow: Color(0x80000000),
    skeleton: Color(0xFF202427),
  );

  static const light = ZPalette(
    bg: Color(0xFFF4F5F7),
    card: Color(0xFFFFFFFF),
    cardHi: Color(0xFFFFFFFF),
    line: Color(0xFFE4E7EC),
    text: Color(0xFF14171C),
    muted: Color(0xFF6B7380),
    accent: Color(0xFF1E9C8F), // website teal, a touch deeper for contrast on white
    good: Color(0xFF1FA463),
    warn: amberDeep,
    bad: Color(0xFFE5484D),
    info: Color(0xFF3B82F6),
    shadow: Color(0x14101828),
    skeleton: Color(0xFFE9ECF0),
  );

  /// Colour for a DustLevel index (0 low, 1 moderate, 2 high, other = no data).
  Color level(int index) => switch (index) {
        0 => good,
        1 => warn,
        2 => bad,
        _ => muted,
      };

  @override
  ZPalette copyWith({
    Color? bg,
    Color? card,
    Color? cardHi,
    Color? line,
    Color? text,
    Color? muted,
    Color? accent,
    Color? good,
    Color? warn,
    Color? bad,
    Color? info,
    Color? shadow,
    Color? skeleton,
  }) =>
      ZPalette(
        bg: bg ?? this.bg,
        card: card ?? this.card,
        cardHi: cardHi ?? this.cardHi,
        line: line ?? this.line,
        text: text ?? this.text,
        muted: muted ?? this.muted,
        accent: accent ?? this.accent,
        good: good ?? this.good,
        warn: warn ?? this.warn,
        bad: bad ?? this.bad,
        info: info ?? this.info,
        shadow: shadow ?? this.shadow,
        skeleton: skeleton ?? this.skeleton,
      );

  /// Lerping every colour is what makes the light/dark switch animate.
  @override
  ZPalette lerp(ThemeExtension<ZPalette>? other, double t) {
    if (other is! ZPalette) return this;
    Color l(Color a, Color b) => Color.lerp(a, b, t)!;
    return ZPalette(
      bg: l(bg, other.bg),
      card: l(card, other.card),
      cardHi: l(cardHi, other.cardHi),
      line: l(line, other.line),
      text: l(text, other.text),
      muted: l(muted, other.muted),
      accent: l(accent, other.accent),
      good: l(good, other.good),
      warn: l(warn, other.warn),
      bad: l(bad, other.bad),
      info: l(info, other.info),
      shadow: l(shadow, other.shadow),
      skeleton: l(skeleton, other.skeleton),
    );
  }
}

/// Spacing, radius and type scale shared by all screens.
class ZSpace {
  static const xs = 4.0;
  static const s = 8.0;
  static const m = 12.0;
  static const l = 16.0;
  static const xl = 24.0;
  static const radius = 22.0;
  static const page = EdgeInsets.fromLTRB(16, 12, 16, 28);
}

class ZType {
  static const display = 56.0;
  static const title = 26.0;
  static const value = 24.0;
  static const body = 15.0;
  static const label = 13.0;
  static const caption = 12.0;
  static const tiny = 11.0;
}

/// `context.z` is the active palette.
extension ZContext on BuildContext {
  ZPalette get z => Theme.of(this).extension<ZPalette>() ?? ZPalette.dark;
}

Color fade(Color c, double opacity) => c.withAlpha((opacity * 255).round());

/// Headline font used by the website (Space Grotesk); falls back offline/in tests.
TextStyle zDisplay(TextStyle s) => useGoogleFonts ? GoogleFonts.spaceGrotesk(textStyle: s) : s;

/// Set to false in tests so google_fonts never touches the network.
bool useGoogleFonts = true;

ThemeData zephyraTheme(Brightness brightness) {
  final p = brightness == Brightness.dark ? ZPalette.dark : ZPalette.light;
  // Primary buttons and switches use the website's amber; teal stays the accent.
  final primary = brightness == Brightness.dark ? ZPalette.amber : ZPalette.amberDeep;
  final scheme = ColorScheme.fromSeed(seedColor: p.accent, brightness: brightness).copyWith(
    primary: primary,
    onPrimary: brightness == Brightness.dark ? const Color(0xFF1C1405) : Colors.white,
    secondary: p.accent,
    surface: p.bg,
    onSurface: p.text,
    error: p.bad,
  );

  final base = ThemeData(useMaterial3: true, brightness: brightness, colorScheme: scheme);
  final text = useGoogleFonts ? GoogleFonts.interTextTheme(base.textTheme) : base.textTheme;

  return base.copyWith(
    extensions: [p],
    scaffoldBackgroundColor: p.bg,
    textTheme: text.apply(bodyColor: p.text, displayColor: p.text),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: p.card,
      surfaceTintColor: Colors.transparent,
      indicatorColor: fade(p.accent, 0.22),
      elevation: 0,
      height: 68,
      labelTextStyle: WidgetStatePropertyAll(TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: p.text)),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: p.card,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(ZSpace.radius)),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: primary,
        foregroundColor: scheme.onPrimary,
        minimumSize: const Size(0, 48),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        side: BorderSide(color: p.line),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    ),
    segmentedButtonTheme: SegmentedButtonThemeData(
      style: SegmentedButton.styleFrom(
        side: BorderSide(color: p.line),
        selectedBackgroundColor: fade(p.accent, 0.18),
        selectedForegroundColor: p.text,
        foregroundColor: p.muted,
      ),
    ),
    sliderTheme: SliderThemeData(activeTrackColor: p.accent, inactiveTrackColor: p.line, thumbColor: p.accent),
    listTileTheme: ListTileThemeData(textColor: p.text, iconColor: p.muted),
    pageTransitionsTheme: const PageTransitionsTheme(builders: {
      TargetPlatform.android: FadeForwardsPageTransitionsBuilder(),
      TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
    }),
  );
}
