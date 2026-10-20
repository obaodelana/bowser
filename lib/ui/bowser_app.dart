import 'package:flutter/material.dart';

import '../data/fixtures.dart';
import 'reading_view.dart';
import 'shell_controller.dart';
import 'theme.dart';
import 'study_space_icon.dart';
import 'shortcut_hint.dart';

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
      home: _ReadingShell(controller: controller),
    ),
  );
}

class _ReadingShell extends StatelessWidget {
  const _ReadingShell({required this.controller});
  final ShellController controller;

  @override
  Widget build(BuildContext context) => Scaffold(
    body: LayoutBuilder(
      builder: (context, constraints) {
        final compact = constraints.maxWidth <= 700;
        return Row(
          children: [
            SizedBox(
              width: compact ? 137 : 205,
              child: _Sidebar(controller: controller, compact: compact),
            ),
            Expanded(
              child: Column(
                children: [
                  _Toolbar(controller: controller, compact: compact),
                  Expanded(
                    child: controller.document == null
                        ? NewTabView(
                            onSelect: controller.select,
                            compact: compact,
                          )
                        : ReadingView(
                            key: ValueKey(controller.selectedId),
                            document: controller.document!,
                            compact: compact,
                          ),
                  ),
                  if (controller.document != null)
                    Padding(
                      padding: EdgeInsets.fromLTRB(
                        compact ? 15 : 48,
                        16,
                        compact ? 15 : 48,
                        compact ? 20 : 28,
                      ),
                      child: Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 650),
                          child: PreviewSearch(
                            compact: compact,
                            onPressed: () => controller.select(null),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
        );
      },
    ),
  );
}

class _Sidebar extends StatelessWidget {
  const _Sidebar({required this.controller, required this.compact});
  final ShellController controller;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final p = ReadingPalette.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: p.sidebar,
        border: Border(right: BorderSide(color: p.line)),
      ),
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          compact ? 7 : 12,
          18,
          compact ? 7 : 12,
          16,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: EdgeInsets.fromLTRB(12, compact ? 12 : 28, 8, 29),
              child: Text.rich(
                TextSpan(
                  children: [
                    const TextSpan(text: 'bowser'),
                    TextSpan(
                      text: '.',
                      style: TextStyle(color: p.muted),
                    ),
                  ],
                ),
                style: TextStyle(
                  fontFamily: 'Reading',
                  fontSize: compact ? 24 : 28,
                  letterSpacing: -1.4,
                ),
              ),
            ),
            TextButton(
              onPressed: () => controller.select(null),
              style: TextButton.styleFrom(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 15,
                ),
              ),
              child: Row(
                children: [
                  Icon(Icons.add, size: 17, color: p.muted),
                  const SizedBox(width: 9),
                  const Expanded(
                    child: Text(
                      'New tab',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 11),
                    ),
                  ),
                  if (!compact) ...[
                    ShortcutHint('${shortcutModifier(context)} T'),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 19),
            Expanded(
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _SectionLabel('Pinned', icon: Icons.push_pin_outlined),
                    for (final id in controller.space.pinned)
                      _tab(context, id, true),
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 18,
                      ),
                      child: Divider(height: 1, color: p.line),
                    ),
                    const _SectionLabel('Open tabs'),
                    for (final id in controller.space.open)
                      _tab(context, id, false),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 18),
            PopupMenuButton<int>(
              tooltip: 'Switch study space',
              position: PopupMenuPosition.over,
              constraints: const BoxConstraints(minWidth: 250, maxWidth: 286),
              onSelected: controller.selectSpace,
              itemBuilder: (context) => [
                const PopupMenuItem<int>(
                  enabled: false,
                  height: 65,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Study spaces',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      SizedBox(height: 7),
                      Text(
                        'Separate places for your reading.\nPreview only · not saved on reload',
                        style: TextStyle(fontSize: 10, height: 1.6),
                      ),
                    ],
                  ),
                ),
                for (var i = 0; i < fixtureSpaces.length; i++)
                  PopupMenuItem(
                    value: i,
                    height: 58,
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                fixtureSpaces[i].name,
                                style: const TextStyle(fontSize: 11),
                              ),
                              const SizedBox(height: 5),
                              Text(
                                '${fixtureSpaces[i].pinned.length} pinned · ${fixtureSpaces[i].open.length} open',
                                style: TextStyle(color: p.muted, fontSize: 9),
                              ),
                            ],
                          ),
                        ),
                        if (controller.spaceIndex == i)
                          const Icon(Icons.check, size: 15),
                      ],
                    ),
                  ),
              ],
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 5,
                  vertical: 12,
                ),
                child: Row(
                  children: [
                    StudySpaceIcon(size: compact ? 16 : 18, color: p.muted),
                    const SizedBox(width: 9),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Study space',
                            style: TextStyle(fontSize: 9, color: p.muted),
                          ),
                          const SizedBox(height: 5),
                          Text(
                            controller.space.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(fontSize: compact ? 10 : 11),
                          ),
                        ],
                      ),
                    ),
                    if (!compact)
                      Icon(Icons.unfold_more, size: 13, color: p.muted),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _tab(BuildContext context, String id, bool pinned) {
    final p = ReadingPalette.of(context);
    final doc = documents[id]!;
    final selected = controller.selectedId == id;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Semantics(
        selected: selected,
        child: Container(
          decoration: BoxDecoration(
            color: selected ? p.active : Colors.transparent,
            borderRadius: BorderRadius.circular(3),
            border: Border(
              left: BorderSide(
                color: selected ? ReadingPalette.edge : Colors.transparent,
                width: 2,
              ),
            ),
          ),
          child: TextButton(
            onPressed: () => controller.select(id),
            style: TextButton.styleFrom(
              alignment: Alignment.centerLeft,
              padding: EdgeInsets.symmetric(
                horizontal: compact ? 11 : 13,
                vertical: compact ? 13 : 15,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  doc.tabTitle,
                  style: TextStyle(fontSize: compact ? 11 : 12),
                ),
                if (pinned) ...[
                  const SizedBox(height: 5),
                  Text(
                    doc.resource,
                    style: TextStyle(
                      fontSize: compact ? 9 : 10,
                      color: p.muted,
                      height: 1.4,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text, {this.icon});
  final String text;
  final IconData? icon;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
    child: Row(
      children: [
        Text(
          text,
          style: TextStyle(
            color: ReadingPalette.of(context).muted,
            fontSize: 10,
            letterSpacing: .3,
          ),
        ),
        const Spacer(),
        if (icon != null)
          Icon(icon, size: 11, color: ReadingPalette.of(context).muted),
      ],
    ),
  );
}

class _Toolbar extends StatelessWidget {
  const _Toolbar({required this.controller, required this.compact});
  final ShellController controller;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final p = ReadingPalette.of(context);
    final doc = controller.document;
    return SizedBox(
      height: 57,
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: compact ? 4 : 22),
        child: Row(
          children: [
            if (!compact) ...[
              QuietIconButton(
                label: 'Back',
                icon: Icons.arrow_back,
                onPressed: controller.canGoBack ? controller.back : null,
              ),
              QuietIconButton(
                label: 'Forward',
                icon: Icons.arrow_forward,
                onPressed: controller.canGoForward ? controller.forward : null,
              ),
            ],
            Expanded(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final short = constraints.maxWidth < 340;
                  return Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Flexible(
                        child: Text(
                          doc == null
                              ? 'New tab'
                              : doc.commentary
                              ? 'John 1'
                              : doc.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: compact ? 10 : 11,
                            color: doc == null ? p.muted : p.ink,
                          ),
                        ),
                      ),
                      if (doc != null && !doc.commentary) ...[
                        Padding(
                          padding: EdgeInsets.symmetric(
                            horizontal: short ? 3 : 13,
                          ),
                          child: Text(
                            '/',
                            style: TextStyle(color: p.muted, fontSize: 11),
                          ),
                        ),
                        PopupMenuButton<String>(
                          tooltip: 'Bible translation',
                          position: PopupMenuPosition.under,
                          offset: const Offset(0, 8),
                          itemBuilder: (_) => const [
                            PopupMenuItem(
                              value: 'kjv',
                              child: Text(
                                'King James Version',
                                style: TextStyle(fontSize: 12),
                              ),
                            ),
                            PopupMenuItem(
                              enabled: false,
                              child: Text(
                                'American Standard Version — not loaded',
                                style: TextStyle(fontSize: 11),
                              ),
                            ),
                            PopupMenuItem(
                              enabled: false,
                              child: Text(
                                'World English Bible — not loaded',
                                style: TextStyle(fontSize: 11),
                              ),
                            ),
                          ],
                          child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  short ? 'KJV' : 'King James Version',
                                  style: TextStyle(
                                    fontSize: compact ? 9 : 11,
                                    color: p.muted,
                                  ),
                                ),
                                Icon(
                                  Icons.keyboard_arrow_down,
                                  size: 13,
                                  color: p.muted,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                      if (doc != null && doc.commentary && !short) ...[
                        Text(
                          '   /   ',
                          style: TextStyle(color: p.muted, fontSize: 11),
                        ),
                        Flexible(
                          child: Text(
                            'Matthew Henry’s Commentary',
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(color: p.muted, fontSize: 11),
                          ),
                        ),
                      ],
                    ],
                  );
                },
              ),
            ),
            if (!compact)
              const QuietIconButton(
                label: 'Split view — not available in this preview',
                icon: Icons.vertical_split_outlined,
              ),
            PopupMenuButton<String>(
              tooltip: 'Settings',
              icon: Icon(Icons.settings_outlined, size: 17, color: p.muted),
              iconSize: 17,
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(minWidth: 220),
              onSelected: (_) => controller.toggleTheme(),
              itemBuilder: (_) => [
                PopupMenuItem(
                  value: 'theme',
                  child: Row(
                    children: [
                      Icon(
                        controller.dark
                            ? Icons.light_mode_outlined
                            : Icons.dark_mode_outlined,
                        size: 16,
                      ),
                      const SizedBox(width: 12),
                      Text(
                        controller.dark
                            ? 'Switch to light theme'
                            : 'Switch to dark theme',
                        style: const TextStyle(fontSize: 12),
                      ),
                    ],
                  ),
                ),
                const PopupMenuItem(
                  enabled: false,
                  child: Text(
                    'Visual preview · KJV excerpts',
                    style: TextStyle(fontSize: 10),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class QuietIconButton extends StatelessWidget {
  const QuietIconButton({
    super.key,
    required this.label,
    required this.icon,
    this.onPressed,
  });
  final String label;
  final IconData icon;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: label,
    onPressed: onPressed,
    icon: Icon(icon, size: 16),
    style: IconButton.styleFrom(
      minimumSize: const Size(32, 32),
      padding: const EdgeInsets.all(7),
      foregroundColor: ReadingPalette.of(context).muted,
      disabledForegroundColor: ReadingPalette.of(context).muted
          .withValues(alpha: .35),
      focusColor: ReadingPalette.focus.withValues(alpha: .2),
    ),
  );
}
