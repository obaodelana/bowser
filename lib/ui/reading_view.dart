import 'package:flutter/material.dart';

import '../domain/models/tab_page.dart';
import 'reader/chapter_header.dart';
import 'reader/scripture_paragraph.dart';
import 'widgets/preview_search.dart';
import 'config/theme.dart';
import 'config/layout.dart';

class ReadingView extends StatelessWidget {
  const ReadingView({
    super.key,
    required this.page,
    required this.isCommentary,
    required this.compact,
    required this.onOpenNewTab,
  });
  final TabPage page;

  /// Rendering policy supplied by the active tab's kind, not by the page.
  final bool isCommentary;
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
                      ChapterHeader(page: page, compact: compact),
                      const SizedBox(height: 40),
                      for (final (index, passage) in page.passages.indexed) ...[
                        if (passage.heading case final heading?) ...[
                          if (index > 0) const SizedBox(height: 16),
                          ReadingSectionHeading(heading),
                        ],
                        ScriptureParagraph(
                          text: passage.text,
                          verse:
                              isCommentary ||
                                  passage.verseStart != passage.verseEnd
                              ? null
                              : passage.verseStart,
                          compact: compact,
                        ),
                      ],
                      const SizedBox(height: 28),
                      Text(
                        isCommentary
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
