// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import '../models/tab.dart';
import '../models/tab_page.dart';
import 'reader/chapter_header.dart';
import 'reader/scripture_paragraph.dart';
import 'widgets/quiet_icon_button.dart';
import 'config/layout.dart';

/// The reading page. Dumb: it renders a [TabPage] plus the commands the
/// shell wires (chapter chevrons). Search lives in the browser bar, not
/// on the page (issue #12). The current [location] decides where the
/// view opens: a verse anchor scrolls its passage row to the top of the
/// viewport instead of seating the chapter's first verses. A remembered
/// [restoreOffset] (same anchor the view was left scrolled under) wins
/// instead — switching tabs away and back keeps the user's position.
class ReadingView extends StatefulWidget {
  const ReadingView({
    super.key,
    required this.page,
    required this.isCommentary,
    required this.compact,
    this.location,
    this.restoreOffset,
    this.onPreviousChapter,
    this.onNextChapter,
    this.isFavourite = false,
    this.onToggleFavourite,
    this.onReferenceTap,
  });
  final TabPage page;

  /// Rendering policy supplied by the active tab's kind, not by the page.
  final bool isCommentary;
  final bool compact;

  /// Steps one chapter back; null greys the arrow (chapter 1 of the first
  /// book, or a tab without a chapter ring such as the commentary).
  final VoidCallback? onPreviousChapter;

  /// Steps one chapter forward; null greys the arrow (the last chapter of
  /// the last book).
  final VoidCallback? onNextChapter;

  /// Whether the current chapter is already a favourite.
  final bool isFavourite;

  /// Toggles the current chapter's favourite; null greys the heart
  /// (commentary pages have no chapter to save).
  final VoidCallback? onToggleFavourite;

  /// Opens a tapped cross-reference annotation or footnote link in a new tab.
  final ValueChanged<String>? onReferenceTap;

  /// The anchor whose page this is: [Location.verse] is the position the
  /// view scrolls to once the page is laid out. Commentary pages ignore it.
  final Location? location;

  /// The scroll offset the view returns to when it is non-null: the shell
  /// only passes an offset saved under the same anchor, so this never
  /// competes with a fresh verse anchor. Clamped to the content.
  final double? restoreOffset;

  @override
  State<ReadingView> createState() => _ReadingViewState();
}

class _ReadingViewState extends State<ReadingView> {
  /// Verse-row targets by their first verse, so a verse anchor can find its
  /// row's context and scroll it into view. Rows belong to a page's content,
  /// so the map clears with every rebuilt page — stale GlobalKey reuse
  /// across different rows would be a tree corruption.
  final Map<int, GlobalKey> _rowKeys = {};

  /// Inclusive last verse of each rendered paragraph block, keyed by its
  /// first verse; folded blocks cover several verse rows.
  final Map<int, int> _rowEnds = {};

  @override
  void initState() {
    super.initState();
    _restoreOrSeat();
  }

  @override
  void didUpdateWidget(ReadingView oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Recomputed pages keep the old content on screen (see _ReadingArea),
    // but a new page or a new anchor position re-seats the view. The
    // anchor deciding seat-vs-restore is the shell's: it passes a
    // restoreOffset only when the remembered anchor still matches, so an
    // anchor change here always means a fresh navigation.
    final pageChanged = !identical(oldWidget.page, widget.page);
    final anchorChanged = oldWidget.location != widget.location;
    if (pageChanged) _rowKeys.clear();
    if (anchorChanged) {
      _scheduleScroll();
    } else if (pageChanged) {
      _restoreOrSeat();
    }
  }

  GlobalKey _rowKey(int start) =>
      _rowKeys[start] ??= GlobalKey(debugLabel: 'passage $start');

  /// Restores the remembered offset when the shell handed one over —
  /// the tab-switch case — and otherwise seats the anchor.
  void _restoreOrSeat() {
    final restore = widget.restoreOffset;
    if (restore != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || !_scroll.hasClients) return;
        _scroll.jumpTo(restore.clamp(0.0, _scroll.position.maxScrollExtent));
      });
      return;
    }
    _scheduleScroll();
  }

  /// Seats the view at the anchor's verse — the passage row covering the
  /// verse scrolls to the top of the viewport — or at the chapter top for
  /// verse-1 and commentary anchors. Quiet: no animation, no scrollbars
  /// begging attention.
  void _scheduleScroll() {
    final location = widget.location;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (widget.isCommentary || location == null || location.verse <= 1) {
        _jumpToTop();
        return;
      }
      final row = _rowKeys.entries
          .where(
            (entry) =>
                entry.key <= location.verse &&
                location.verse <= _rowEnd(entry.key),
          )
          .firstOrNull;
      final context = row?.value.currentContext;
      if (context == null) {
        _jumpToTop();
        return;
      }
      Scrollable.ensureVisible(
        context,
        duration: Duration.zero,
        alignment: .12,
      );
    });
  }

  /// The inclusive end verse of the row starting at [start]; spans and
  /// folded paragraph blocks render one row covering several verses.
  int _rowEnd(int start) => _rowEnds[start] ?? start;

  final _scroll = ScrollController();

  /// The reading page keeps an owned scroll position, not the ambient
  /// primary controller, so chapter/verse anchoring and the jump back to
  /// the chapter top stay this view's own.
  void _jumpToTop() {
    if (_scroll.hasClients) _scroll.jumpTo(0);
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // The page and its settings via widget getters, so the long build below
    // reads like the dumb widget it was.
    final page = widget.page;
    final compact = widget.compact;
    final blocks = groupScripturePassages(page.passages);
    _rowEnds
      ..clear()
      ..addEntries(blocks.map((block) => MapEntry(block.start, block.end)));
    // Chapter chevrons float at the page's far corners (issue #12):
    // vertically centred on desktop, just above the bottom nav on
    // mobile (the shell's bottom bar sits below this area).
    return LayoutBuilder(
      builder: (context, constraints) {
        // Desktop: exact vertical middle of the reading area (button is
        // 44px tall, so offset by half). Mobile: just above the bottom
        // nav (anchored to this area's bottom edge, above the bar).
        final chevronTop = compact
            ? constraints.maxHeight - 60
            : constraints.maxHeight / 2 - 22;
        // Mobile chevrons get a small circular backdrop so they stay
        // visible over scripture text (review feedback); desktop keeps
        // the quiet bare buttons.
        final p = ShadTheme.of(context).colorScheme;
        Widget chevronButton({
          required String label,
          required IconData icon,
          required VoidCallback? onPressed,
        }) {
          final button = QuietIconButton(
            label: label,
            icon: Icon(icon, size: 18),
            size: 44,
            onPressed: onPressed,
          );
          if (!compact) return button;
          return Container(
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: p.popover,
              border: Border.all(color: p.border),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.08),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: button,
          );
        }

        return Stack(
          children: [
            Column(
              children: [
                Expanded(
                  child: SelectionArea(
                    child: SingleChildScrollView(
                      primary: false,
                      controller: _scroll,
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
                              ChapterHeader(
                                page: page,
                                compact: compact,
                                isFavourite: widget.isFavourite,
                                onToggleFavourite: widget.onToggleFavourite,
                              ),
                              const SizedBox(height: 40),
                              for (final (index, block) in blocks.indexed) ...[
                                if (block.heading case final heading?) ...[
                                  if (index > 0) const SizedBox(height: 16),
                                  ReadingSectionHeading(heading),
                                ],
                                ScriptureParagraph(
                                  key: _rowKey(block.start),
                                  passages: block.passages,
                                  compact: compact,
                                  onReferenceTap: widget.onReferenceTap,
                                ),
                              ],
                              const SizedBox(height: 28),
                              _SourceNote(
                                page: page,
                                isCommentary: widget.isCommentary,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
            Positioned(
              left: 8,
              top: chevronTop,
              child: chevronButton(
                label: 'Previous chapter',
                icon: Icons.chevron_left,
                onPressed: widget.onPreviousChapter,
              ),
            ),
            Positioned(
              right: 8,
              top: chevronTop,
              child: chevronButton(
                label: 'Next chapter',
                icon: Icons.chevron_right,
                onPressed: widget.onNextChapter,
              ),
            ),
          ],
        );
      },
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
    final p = ShadTheme.of(context).colorScheme;
    final style = TextStyle(
      color: p.mutedForeground,
      fontSize: 10,
      height: 1.8,
    );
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
