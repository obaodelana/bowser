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
}

/// The shadcn theme: the palette above, sized for the shell's chrome.
ShadThemeData shadTheme(bool dark) => ShadThemeData(
  brightness: dark ? Brightness.dark : Brightness.light,
  colorScheme: quietColorScheme(dark),
  radius: BorderRadius.circular(5),
  textTheme: ShadTextTheme(family: 'Chrome'),
  optionTheme: ShadOptionTheme(
    textStyle: const TextStyle(fontFamily: 'Chrome', fontSize: 12),
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
  ),
);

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
    popupMenuTheme: PopupMenuThemeData(
      color: s.popover,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: s.border),
      ),
      textStyle: TextStyle(
        fontFamily: 'Chrome',
        fontSize: 12,
        color: s.foreground,
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: ButtonStyle(
        foregroundColor: WidgetStatePropertyAll(s.foreground),
        overlayColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.focused)
              ? s.ring.withValues(alpha: .18)
              : s.foreground.withValues(alpha: .04),
        ),
        shape: WidgetStatePropertyAll(
          RoundedRectangleBorder(borderRadius: BorderRadius.circular(5)),
        ),
        textStyle: const WidgetStatePropertyAll(
          TextStyle(fontFamily: 'Chrome', fontSize: 12),
        ),
      ),
    ),
  );
}
