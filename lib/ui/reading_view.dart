import 'package:flutter/material.dart';

import '../data/fixtures.dart';
import 'bowser_app.dart';
import 'theme.dart';
import 'shortcut_hint.dart';

class ReadingView extends StatelessWidget {
  const ReadingView({super.key, required this.document, required this.compact});
  final ReadingDocument document;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final p = ReadingPalette.of(context);
    final body = TextStyle(
      fontFamily: 'Reading',
      fontSize: compact ? 16 : 19,
      height: 2,
      letterSpacing: .02,
      color: p.ink,
    );
    return SelectionArea(
      child: SingleChildScrollView(
        primary: false,
        padding: EdgeInsets.fromLTRB(
          compact ? 15 : 35,
          42,
          compact ? 15 : 35,
          50,
        ),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 650),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    Tooltip(
                      message: 'Reading typography · preview only',
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 7,
                        ),
                        child: Text(
                          'Aa',
                          style: TextStyle(
                            fontFamily: 'Reading',
                            fontSize: 15,
                            color: p.muted,
                          ),
                        ),
                      ),
                    ),
                    if (!compact)
                      const QuietIconButton(
                        label: 'Reading options — preview only',
                        icon: Icons.more_horiz,
                      ),
                  ],
                ),
                const SizedBox(height: 43),
                Text(
                  document.kicker.toUpperCase(),
                  style: TextStyle(
                    fontSize: compact ? 8 : 10,
                    letterSpacing: 1.7,
                    color: p.muted,
                    height: 1.6,
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Expanded(
                      child: Semantics(
                        header: true,
                        child: Text(
                          document.title,
                          style: TextStyle(
                            fontFamily: 'Reading',
                            fontSize: compact ? 36 : 48,
                            height: 1.1,
                            letterSpacing: -1.5,
                          ),
                        ),
                      ),
                    ),
                    if (!compact) ...[
                      const QuietIconButton(
                        label: 'Previous chapter — not loaded',
                        icon: Icons.arrow_back,
                      ),
                      const QuietIconButton(
                        label: 'Next chapter — not loaded',
                        icon: Icons.arrow_forward,
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 35),
                _heading(document.heading, p),
                for (var i = 0; i < document.paragraphs.length; i++) ...[
                  if (document.commentary && i >= 2) ...[
                    const SizedBox(height: 11),
                    _heading(
                      i == 2
                          ? 'All things were made by him'
                          : 'The light of men',
                      p,
                    ),
                  ],
                  Padding(
                    padding: const EdgeInsets.only(bottom: 16),
                    child: Text.rich(
                      TextSpan(
                        style: body,
                        children: [
                          if (!document.commentary)
                            WidgetSpan(
                              alignment: PlaceholderAlignment.top,
                              child: Padding(
                                padding: const EdgeInsets.only(
                                  top: 6,
                                  right: 7,
                                ),
                                child: Text(
                                  '${i + 1}',
                                  style: TextStyle(
                                    fontFamily: 'Chrome',
                                    fontSize: 9,
                                    height: 1,
                                    color: p.muted,
                                  ),
                                ),
                              ),
                            ),
                          TextSpan(text: document.paragraphs[i]),
                        ],
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 22),
                Text(
                  document.commentary
                      ? 'Illustrative commentary for layout preview, not a quotation from Matthew Henry. Final commentary content is not selected.'
                      : 'King James Version · Excerpt for visual preview.\nScripture text in the public domain in the United States.\nSection headings are illustrative editorial labels.',
                  style: TextStyle(color: p.muted, fontSize: 10, height: 1.8),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _heading(String text, ReadingPalette p) => Padding(
    padding: const EdgeInsets.only(bottom: 17),
    child: Semantics(
      header: true,
      child: Text(
        text,
        style: TextStyle(
          fontFamily: 'Reading',
          fontSize: 20,
          fontStyle: FontStyle.italic,
          height: 1.4,
          color: p.ink,
        ),
      ),
    ),
  );
}

class PreviewSearch extends StatelessWidget {
  const PreviewSearch({
    super.key,
    required this.compact,
    this.onPressed,
    this.newTab = false,
  });
  final bool compact;
  final VoidCallback? onPressed;
  final bool newTab;

  @override
  Widget build(BuildContext context) {
    final p = ReadingPalette.of(context);
    return TextButton(
      onPressed: onPressed,
      style: TextButton.styleFrom(
        padding: EdgeInsets.symmetric(
          horizontal: compact ? 12 : 20,
          vertical: compact ? 16 : 20,
        ),
        foregroundColor: p.muted,
        side: BorderSide(color: p.line),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(5)),
      ),
      child: Row(
        children: [
          Icon(Icons.search, size: compact ? 15 : 18),
          SizedBox(width: compact ? 8 : 13),
          Expanded(
            child: Text(
              'Go to a passage or search your books',
              style: TextStyle(fontSize: compact ? 10 : 12, height: 1.5),
            ),
          ),
          if (!compact) ...[
            const SizedBox(width: 12),
            ShortcutHint(
              newTab ? '↵' : '${shortcutModifier(context)} K',
              bordered: true,
            ),
          ],
        ],
      ),
    );
  }
}

class NewTabView extends StatelessWidget {
  const NewTabView({super.key, required this.onSelect, required this.compact});
  final ValueChanged<String> onSelect;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final p = ReadingPalette.of(context);
    return LayoutBuilder(
      builder: (context, constraints) => SingleChildScrollView(
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: constraints.maxHeight),
          child: Center(
            child: Padding(
              padding: EdgeInsets.symmetric(
                horizontal: compact ? 15 : 40,
                vertical: 40,
              ),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 560),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    PreviewSearch(
                      compact: compact,
                      newTab: true,
                      onPressed: () => _previewNotice(context),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(17, 5, 17, 28),
                      child: Text(
                        'Try John 1:1   or   “in the beginning”',
                        style: TextStyle(
                          fontSize: 10,
                          color: p.muted,
                          height: 1.7,
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.only(left: 17, bottom: 10),
                      child: Text(
                        'REFERENCE',
                        style: TextStyle(
                          fontSize: 8,
                          letterSpacing: 1.3,
                          color: p.muted,
                        ),
                      ),
                    ),
                    for (final id in ['john', 'psalm', 'romans', 'genesis'])
                      TextButton(
                        onPressed: () => onSelect(id),
                        style: TextButton.styleFrom(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 17,
                            vertical: 14,
                          ),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    documents[id]!.title,
                                    style: const TextStyle(fontSize: 12),
                                  ),
                                  const SizedBox(height: 5),
                                  Text(
                                    'King James Version',
                                    style: TextStyle(
                                      fontSize: 10,
                                      color: p.muted,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Icon(Icons.arrow_forward, size: 14, color: p.muted),
                          ],
                        ),
                      ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(17, 24, 17, 0),
                      child: Text(
                        'Search preview · choose a sample passage above.\nFull-text search is not connected.',
                        style: TextStyle(
                          fontSize: 10,
                          height: 1.8,
                          color: p.muted,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _previewNotice(BuildContext context) => showDialog<void>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('Search preview', style: TextStyle(fontSize: 18)),
      content: const Text(
        'Choose one of the sample passages to preview the reading layout. Passage lookup and full-text search are not connected.',
        style: TextStyle(fontSize: 13, height: 1.6),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Got it'),
        ),
      ],
    ),
  );
}
