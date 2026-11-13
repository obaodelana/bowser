import 'package:flutter/material.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

class ReadingPalette {
  const ReadingPalette(this.dark);
  final bool dark;
  Color get canvas => Color(dark ? 0xff272925 : 0xffefefec);
  Color get sidebar => Color(dark ? 0xff252723 : 0xffeaeae6);
  Color get paper => Color(dark ? 0xff1e211e : 0xfffafaf7);
  Color get active => Color(dark ? 0xff32362f : 0xfff8f8f4);
  Color get menu => Color(dark ? 0xff282c26 : 0xfff6f6f2);
  Color get ink => Color(dark ? 0xffe0e2e3 : 0xff292c2f);
  Color get muted => Color(dark ? 0xff999fa4 : 0xff71767b);
  Color get line => Color(dark ? 0x17e3ebf1 : 0x17222b32);
  static const edge = Color(0xff8a9185);
  static const focus = Color(0xff647f99);

  static ReadingPalette of(BuildContext context) =>
      ReadingPalette(Theme.of(context).brightness == Brightness.dark);
}

/// The quiet palette expressed as a shadcn color scheme, so shadcn
/// components (buttons, inputs, popovers, options) read from the same
/// colors the hand-laid chrome uses.
ShadColorScheme readingColorScheme(bool dark) {
  final p = ReadingPalette(dark);
  return ShadColorScheme(
    background: p.paper,
    foreground: p.ink,
    card: p.paper,
    cardForeground: p.ink,
    popover: p.menu,
    popoverForeground: p.ink,
    primary: p.ink,
    primaryForeground: p.paper,
    secondary: p.active,
    secondaryForeground: p.ink,
    muted: p.active,
    mutedForeground: p.muted,
    accent: p.active,
    accentForeground: p.ink,
    destructive: const Color(0xffb3402a),
    destructiveForeground: p.paper,
    border: p.line,
    input: p.line,
    ring: ReadingPalette.focus,
    selection: ReadingPalette.focus.withValues(alpha: .25),
  );
}

/// The shadcn counterpart of [readingTheme]: same palette, sized for the
/// shadcn components the shell now carries. Options and popovers inherit
/// their colors from [readingColorScheme]; only the type sizes need pinning
/// to the quiet chrome.
ShadThemeData shadTheme(bool dark) => ShadThemeData(
  colorScheme: readingColorScheme(dark),
  radius: BorderRadius.circular(5),
  textTheme: ShadTextTheme(family: 'Chrome'),
  optionTheme: ShadOptionTheme(
    textStyle: const TextStyle(fontFamily: 'Chrome', fontSize: 12),
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
  ),
);

ThemeData readingTheme(bool dark) {
  final p = ReadingPalette(dark);
  return ThemeData(
    brightness: dark ? Brightness.dark : Brightness.light,
    scaffoldBackgroundColor: p.paper,
    fontFamily: 'Chrome',
    colorScheme: ColorScheme.fromSeed(
      seedColor: ReadingPalette.focus,
      brightness: dark ? Brightness.dark : Brightness.light,
      surface: p.paper,
      onSurface: p.ink,
    ),
    textTheme: TextTheme(bodyMedium: TextStyle(fontSize: 13, color: p.ink)),
    dividerColor: p.line,
    tooltipTheme: const TooltipThemeData(
      waitDuration: Duration(milliseconds: 500),
    ),
    popupMenuTheme: PopupMenuThemeData(
      color: p.menu,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: p.line),
      ),
      textStyle: TextStyle(fontFamily: 'Chrome', fontSize: 12, color: p.ink),
    ),
    textButtonTheme: TextButtonThemeData(
      style: ButtonStyle(
        foregroundColor: WidgetStatePropertyAll(p.ink),
        overlayColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.focused)
              ? ReadingPalette.focus.withValues(alpha: .18)
              : p.ink.withValues(alpha: .04),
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
