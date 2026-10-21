import 'package:flutter/material.dart';

import '../data/fixtures.dart';
import 'reader/chapter_header.dart';
import 'reader/scripture_paragraph.dart';
import 'widgets/preview_search.dart';
import 'config/theme.dart';
import 'config/layout.dart';

class ReadingView extends StatelessWidget {
  const ReadingView({
    super.key,
    required this.document,
    required this.compact,
    required this.onOpenNewTab,
  });
  final ReadingDocument document;
  final bool compact;
  final VoidCallback onOpenNewTab;

  @override
  Widget build(BuildContext context) {
    final p = ReadingPalette.of(context);
    return Column(
      children: [
        Expanded(
          child: SelectionArea(
            child: SingleChildScrollView(
              primary: false,
              padding: EdgeInsets.fromLTRB(
                ReadingLayout.pageGutter(compact),
                compact ? 44 : 48,
                ReadingLayout.pageGutter(compact),
                60,
              ),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                    maxWidth: ReadingLayout.readingMeasure,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      ChapterHeader(document: document, compact: compact),
                      const SizedBox(height: 40),
                      ReadingSectionHeading(document.heading),
                      for (var i = 0; i < document.paragraphs.length; i++) ...[
                        if (document.commentary && i >= 2) ...[
                          const SizedBox(height: 16),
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
                      const SizedBox(height: 28),
                      Text(
                        document.commentary
                            ? 'Illustrative commentary for layout preview, not a quotation from Matthew Henry. Final commentary content is not selected.'
                            : 'King James Version · Excerpt for visual preview.\nScripture text in the public domain in the United States.\nSection headings are illustrative editorial labels.',
                        style: TextStyle(
                          color: p.muted,
                          fontSize: 10,
                          height: 1.8,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
        Padding(
          padding: EdgeInsets.fromLTRB(
            ReadingLayout.pageGutter(compact),
            20,
            ReadingLayout.pageGutter(compact),
            compact ? 24 : 32,
          ),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                maxWidth: ReadingLayout.readingMeasure,
              ),
              child: PreviewSearch(compact: compact, onPressed: onOpenNewTab),
            ),
          ),
        ),
      ],
    );
  }
}
