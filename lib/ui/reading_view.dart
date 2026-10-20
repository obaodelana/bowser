import 'package:flutter/material.dart';

import '../data/fixtures.dart';
import 'reader/chapter_header.dart';
import 'reader/scripture_paragraph.dart';
import 'theme.dart';

class ReadingView extends StatelessWidget {
  const ReadingView({super.key, required this.document, required this.compact});
  final ReadingDocument document;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final p = ReadingPalette.of(context);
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
                ChapterHeader(document: document, compact: compact),
                const SizedBox(height: 35),
                ReadingSectionHeading(document.heading),
                for (var i = 0; i < document.paragraphs.length; i++) ...[
                  if (document.commentary && i >= 2) ...[
                    const SizedBox(height: 11),
                    ReadingSectionHeading(
                      i == 2
                          ? 'All things were made by him'
                          : 'The light of men',
                    ),
                  ],
                  ScriptureParagraph(
                    text: document.paragraphs[i],
                    verse: document.commentary ? null : i + 1,
                    compact: compact,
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
}
