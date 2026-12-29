// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

/// The quiet palette, defined once as a [ShadColorScheme]: the single source
/// of truth every component — shadcn or hand-laid — reads its colors from.
/// Tokens with no shadcn counterpart (the overlay canvas, the sidebar
/// surface, the active-tab edge stripe) live in [ShadColorScheme.custom] and
/// are reached through [QuietScheme].
ShadColorScheme quietColorScheme(bool dark) {
  Color pick(Color light, Color shade) => dark ? shade : light;

  final paper = pick(const Color(0xfffafaf7), const Color(0xff1e211e));
  final foreground = pick(const Color(0xff292c2f), const Color(0xffe0e2e3));
  final muted = pick(const Color(0xff71767b), const Color(0xff999fa4));
  final line = pick(const Color(0x17222b32), const Color(0x17e3ebf1));
  final active = pick(const Color(0xfff8f8f4), const Color(0xff32362f));
  final menu = pick(const Color(0xfff6f6f2), const Color(0xff282c26));
  final canvas = pick(const Color(0xffefefec), const Color(0xff272925));
  final sidebar = pick(const Color(0xffeaeae6), const Color(0xff252723));
  const ring = Color(0xff647f99);

  return ShadColorScheme(
    background: paper,
    foreground: foreground,
    card: paper,
    cardForeground: foreground,
    popover: menu,
    popoverForeground: foreground,
    primary: foreground,
    primaryForeground: paper,
    secondary: active,
    secondaryForeground: foreground,
    muted: active,
    mutedForeground: muted,
    accent: active,
    accentForeground: foreground,
    destructive: const Color(0xffb3402a),
    destructiveForeground: paper,
    border: line,
    input: line,
    ring: ring,
    selection: ring.withValues(alpha: .25),
    custom: {
      'canvas': canvas,
      'sidebar': sidebar,
      'edge': const Color(0xff8a9185),
      'genreLaw': pick(const Color(0xff9a6b2f), const Color(0xffd4a562)),
      'genreHistory': pick(const Color(0xff9e4e3b), const Color(0xffd6826d)),
      'genrePoetry': pick(const Color(0xff4e7356), const Color(0xff88b391)),
      'genreProphets': pick(const Color(0xff476282), const Color(0xff84a4c8)),
      'genreGospels': pick(const Color(0xff993d4b), const Color(0xffd87a88)),
      'genreEpistles': pick(const Color(0xff386e73), const Color(0xff76b3b8)),
      'genreApocalyptic': pick(
        const Color(0xff6f4a82),
        const Color(0xffb088c4),
      ),
      'genreDeuterocanon': pick(
        const Color(0xff78604c),
        const Color(0xffb59b84),
      ),
      // Scripture markup accents: red-letter words of Jesus, brown
      // annotations, and the muted blue of footnote cross-references.
      'jesus': pick(const Color(0xffa3231f), const Color(0xffe58a84)),
      'annotation': pick(const Color(0xff9a4a1c), const Color(0xffdfa06f)),
      'crossref': pick(const Color(0xff2f6d99), const Color(0xff8ab8dd)),
    },
  );
}

/// The quiet palette's tokens beyond the shadcn vocabulary.
extension QuietScheme on ShadColorScheme {
  /// The overlay panel surface — lighter than the popover menus.
  Color get canvas => custom['canvas']!;

  /// The sidebar and panel surface, a step under the page paper.
  Color get sidebar => custom['sidebar']!;

  /// The stripe marking the active sidebar tab.
  Color get edge => custom['edge']!;

  /// Per-genre book icon accents, tuned for light and dark quiet surfaces.
  Color get genreLaw => custom['genreLaw']!;
  Color get genreHistory => custom['genreHistory']!;
  Color get genrePoetry => custom['genrePoetry']!;
  Color get genreProphets => custom['genreProphets']!;
  Color get genreGospels => custom['genreGospels']!;
  Color get genreEpistles => custom['genreEpistles']!;
  Color get genreApocalyptic => custom['genreApocalyptic']!;
  Color get genreDeuterocanon => custom['genreDeuterocanon']!;

  /// The red-letter accent for the words of Jesus.
  Color get jesusWords => custom['jesus']!;

  /// The accent for inline annotations (names, Hebrew/Greek, alternates).
  Color get annotation => custom['annotation']!;

  /// The accent for footnote cross-reference links.
  Color get crossref => custom['crossref']!;
}

/// The shadcn theme: the palette above, sized for the shell's chrome.
ShadThemeData shadTheme(bool dark) {
  final scheme = quietColorScheme(dark);
  return ShadThemeData(
    brightness: dark ? Brightness.dark : Brightness.light,
    colorScheme: scheme,
    radius: BorderRadius.circular(5),
    textTheme: ShadTextTheme(family: 'Chrome'),
    optionTheme: ShadOptionTheme(
      // ShadOption inherits its text style without recoloring it, so the
      // option text must name the popover foreground explicitly.
      textStyle: TextStyle(
        fontFamily: 'Chrome',
        fontSize: 12,
        color: scheme.popoverForeground,
      ),
      selectedTextStyle: TextStyle(
        fontFamily: 'Chrome',
        fontSize: 12,
        color: scheme.popoverForeground,
      ),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
    ),
  );
}

/// The Material side of the same palette. The shell still leans on Material
/// scaffolding, so these pieces read from [quietColorScheme] rather than a
/// palette of their own.
ThemeData readingTheme(bool dark) {
  final s = quietColorScheme(dark);
  return ThemeData(
    brightness: dark ? Brightness.dark : Brightness.light,
    scaffoldBackgroundColor: s.background,
    fontFamily: 'Chrome',
    colorScheme: ColorScheme.fromSeed(
      seedColor: s.ring,
      brightness: dark ? Brightness.dark : Brightness.light,
      surface: s.background,
      onSurface: s.foreground,
    ),
    textTheme: TextTheme(
      bodyMedium: TextStyle(fontSize: 13, color: s.foreground),
    ),
    dividerColor: s.border,
    tooltipTheme: const TooltipThemeData(
      waitDuration: Duration(milliseconds: 500),
    ),
  );
}
