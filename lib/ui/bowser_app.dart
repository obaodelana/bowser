// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import 'reading_shell.dart';
import '../models/user_prefs.dart';
import '../state/shell_state.dart';
import 'config/theme.dart';

class BowserApp extends ConsumerWidget {
  const BowserApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final setting = ref.watch(themeSettingProvider);
    return ShadApp(
      title: 'Bowser',
      debugShowCheckedModeBanner: false,
      theme: shadTheme(false),
      darkTheme: shadTheme(true),
      themeMode: switch (setting) {
        ThemeSetting.light => ThemeMode.light,
        ThemeSetting.dark => ThemeMode.dark,
        ThemeSetting.auto => ThemeMode.system,
      },
      // The shell is still Material at its core (scaffold, drawer, the
      // hand-laid chrome), so the Material theme keeps its own quiet
      // palette — shadcn's default material theme is not applied. Auto
      // resolves from the platform brightness here, where MaterialApp
      // already rebuilds on system changes.
      materialThemeBuilder: (context, _) => readingTheme(switch (setting) {
        ThemeSetting.light => false,
        ThemeSetting.dark => true,
        ThemeSetting.auto =>
          MediaQuery.platformBrightnessOf(context) == Brightness.dark,
      }),
      home: const ReadingShell(),
    );
  }
}
