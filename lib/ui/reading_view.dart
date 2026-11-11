import 'package:flutter/material.dart';

import '../models/tab_page.dart';
import 'reader/chapter_header.dart';
import 'reader/scripture_paragraph.dart';
import 'widgets/quiet_icon_button.dart';
import 'widgets/shortcut_hint.dart';
import 'config/theme.dart';
import 'config/layout.dart';

class ReadingView extends StatelessWidget {
  const ReadingView({
    super.key,
    required this.page,
    required this.isCommentary,
    required this.compact,
    required this.onSearchTap,
  });
  final TabPage page;

  /// Rendering policy supplied by the active tab's kind, not by the page.
  final bool isCommentary;
  final bool compact;

  /// The reading page's search field is an inert trigger: tapping it opens
  /// the new-tab page, where the live search lives.
  final VoidCallback onSearchTap;

  @override
  Widget build(BuildContext context) {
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
                          verse: passage.start == passage.end
                              ? '${passage.start}'
                              : '${passage.start}–${passage.end}',
                          compact: compact,
                        ),
                      ],
                      const SizedBox(height: 28),
                      _SourceNote(page: page, isCommentary: isCommentary),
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
              child: Row(
                children: [
                  const QuietIconButton(
                    label: 'Previous chapter — not loaded',
                    icon: Icons.arrow_back,
                  ),
                  const SizedBox(width: 4),
                  const QuietIconButton(
                    label: 'Next chapter — not loaded',
                    icon: Icons.arrow_forward,
                  ),
                  const SizedBox(width: 4),
                  const QuietIconButton(
                    label: 'Favourite — not available in this preview',
                    icon: Icons.favorite_border,
                  ),
                  // Generous air between the chapter controls and the
                  // search field.
                  SizedBox(width: compact ? 14 : 28),
                  Expanded(
                    child: _SearchTrigger(compact: compact, onTap: onSearchTap),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// The fine print under the passages: the commentary's preview copy, or —
/// for scripture — the translation's own title and license, straight from
/// its metadata. Falls back to a plain public-domain line when the page
/// carries no attribution.
class _SourceNote extends StatelessWidget {
  const _SourceNote({required this.page, required this.isCommentary});

  final TabPage page;
  final bool isCommentary;

  @override
  Widget build(BuildContext context) {
    final p = ReadingPalette.of(context);
    final style = TextStyle(color: p.muted, fontSize: 10, height: 1.8);
    if (isCommentary) {
      return Text(
        'Illustrative commentary for layout preview, not a quotation from '
        'Matthew Henry. Final commentary content is not selected.',
        style: style,
      );
    }
    final title = page.sourceTitle;
    if (title == null || title.isEmpty) {
      return Text('Scripture text is in the public domain.', style: style);
    }
    final license = page.sourceLicense;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(title, style: style),
        if (license != null && license.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(license, style: style),
          ),
      ],
    );
  }
}

/// An inert field that looks like the new-tab page's search and opens that
/// page instead of completing a query.
class _SearchTrigger extends StatelessWidget {
  const _SearchTrigger({required this.compact, required this.onTap});

  final bool compact;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = ReadingPalette.of(context);
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(5),
        child: Container(
          decoration: BoxDecoration(
            border: Border.all(color: p.line),
            borderRadius: BorderRadius.circular(5),
          ),
          padding: EdgeInsets.symmetric(
            horizontal: compact ? 12 : 16,
            vertical: compact ? 10 : 13,
          ),
          child: Row(
            children: [
              Icon(Icons.search, size: compact ? 15 : 18, color: p.muted),
              SizedBox(width: compact ? 10 : 14),
              Expanded(
                child: Text(
                  'Go to a passage or search your books',
                  style: TextStyle(
                    fontSize: compact ? 10 : 12,
                    height: 1.5,
                    color: p.muted,
                  ),
                ),
              ),
              if (!compact) ...[
                const SizedBox(width: 12),
                ShortcutHint('${shortcutModifier(context)} K', bordered: true),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
