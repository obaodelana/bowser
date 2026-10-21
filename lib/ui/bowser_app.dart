import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'reading_shell.dart';
import '../state/shell_state.dart';
import 'config/theme.dart';

class BowserApp extends ConsumerWidget {
  const BowserApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final dark = ref.watch(darkModeProvider);
    return MaterialApp(
      title: 'Bowser',
      debugShowCheckedModeBanner: false,
      theme: readingTheme(false),
      darkTheme: readingTheme(true),
      themeMode: dark ? ThemeMode.dark : ThemeMode.light,
      themeAnimationDuration: Duration.zero,
      home: const ReadingShell(),
    );
  }
}
