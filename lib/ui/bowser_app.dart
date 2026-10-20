import 'package:flutter/material.dart';

import 'reading_shell.dart';
import 'shell_controller.dart';
import 'theme.dart';

class BowserApp extends StatefulWidget {
  const BowserApp({super.key});

  @override
  State<BowserApp> createState() => _BowserAppState();
}

class _BowserAppState extends State<BowserApp> {
  final controller = ShellController();

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: controller,
    builder: (context, _) => MaterialApp(
      title: 'Bowser',
      debugShowCheckedModeBanner: false,
      theme: readingTheme(false),
      darkTheme: readingTheme(true),
      themeMode: controller.dark ? ThemeMode.dark : ThemeMode.light,
      themeAnimationDuration: Duration.zero,
      home: ReadingShell(controller: controller),
    ),
  );
}
