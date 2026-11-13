import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import 'reading_shell.dart';
import '../state/shell_state.dart';
import 'config/theme.dart';

class BowserApp extends ConsumerWidget {
  const BowserApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final dark = ref.watch(darkModeProvider);
    final darkTheme = dark;
    return ShadApp(
      title: 'Bowser',
      debugShowCheckedModeBanner: false,
      theme: shadTheme(false),
      darkTheme: shadTheme(true),
      themeMode: darkTheme ? ThemeMode.dark : ThemeMode.light,
      // The shell is still Material at its core (scaffold, drawer, the
      // hand-laid chrome), so the Material theme keeps its own quiet
      // palette — shadcn's default material theme is not applied.
      materialThemeBuilder: (context, _) => readingTheme(darkTheme),
      home: const ReadingShell(),
    );
  }
}
