// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import '../../data/bookshelf.dart';
import '../../models/bible_db.dart';
import '../../models/book_divisions.dart';
import '../../models/tab.dart';
import '../../state/shell_state.dart';
import '../config/theme.dart';
import '../toolbar/address_pill.dart';
import '../widgets/icons/book_icon.dart';
import '../widgets/quiet_icon_button.dart';
import 'selector_widgets.dart';

/// Desktop two-pane reference selector: all canonical books grouped by
/// literary division on the left, paired with a chapter/verse matrix and
/// "Top in `space`" chips on the right.
class DesktopReferenceSelector extends ConsumerWidget {
  const DesktopReferenceSelector({
    super.key,
    required this.shelf,
    required this.availableBooks,
    required this.selectedBook,
    required this.anchor,
    required this.maxWidth,
    required this.showInlineTranslation,
    required this.verseStepChapter,
    required this.selectedVerse,
    required this.onClose,
    required this.onSelectBook,
    required this.onEnterVerseStep,
    required this.onExitVerseStep,
    required this.onSelectVerse,
    required this.onNavigate,
  });

  final Bookshelf shelf;
  final List<Book> availableBooks;
  final Book selectedBook;
  final StudyTab anchor;
  final double maxWidth;
  final bool showInlineTranslation;
  final int? verseStepChapter;
  final int selectedVerse;
  final VoidCallback onClose;
  final ValueChanged<Book> onSelectBook;
  final ValueChanged<int> onEnterVerseStep;
  final VoidCallback onExitVerseStep;
  final ValueChanged<int> onSelectVerse;
  final void Function({required String bookId, required int chapter, int verse})
  onNavigate;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = ShadTheme.of(context).colorScheme;
    final grouped = groupBooksByDivision(availableBooks);
    final rightPaneWidth = maxWidth >= 1220 ? 344.0 : 296.0;
    final otCount = grouped.oldTestament.fold<int>(
      0,
      (sum, g) => sum + g.books.length,
    );
    final ntCount = grouped.newTestament.fold<int>(
      0,
      (sum, g) => sum + g.books.length,
    );
    final hPad = maxWidth >= 1220 ? 36.0 : 24.0;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: SingleChildScrollView(
            primary: false,
            padding: EdgeInsets.symmetric(horizontal: hPad, vertical: 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (showInlineTranslation) ...[
                  const Align(
                    alignment: Alignment.centerRight,
                    child: TranslationControl(),
                  ),
                  const SizedBox(height: 16),
                ],
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      flex: 3,
                      child: _TestamentColumn(
                        title: 'Old Testament',
                        bookCount: otCount,
                        groups: grouped.oldTestament,
                        columns: 3,
                        shelf: shelf,
                        selectedBookId: selectedBook.id,
                        onSelectBook: onSelectBook,
                      ),
                    ),
                    const SizedBox(width: 32),
                    Expanded(
                      flex: 2,
                      child: _TestamentColumn(
                        title: 'New Testament',
                        bookCount: ntCount,
                        groups: grouped.newTestament,
                        columns: 2,
                        shelf: shelf,
                        selectedBookId: selectedBook.id,
                        onSelectBook: onSelectBook,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        Container(
          width: rightPaneWidth,
          decoration: BoxDecoration(
            color: p.popover,
            border: Border(left: BorderSide(color: p.border)),
          ),
          child: verseStepChapter == null
              ? _DesktopChapterPane(
                  shelf: shelf,
                  selectedBook: selectedBook,
                  anchor: anchor,
                  onClose: onClose,
                  onEnterVerseStep: onEnterVerseStep,
                  onNavigate: onNavigate,
                )
              : _DesktopVersePane(
                  selectedBook: selectedBook,
                  chapter: verseStepChapter!,
                  resourceId: anchor.resourceId,
                  selectedVerse: selectedVerse,
                  onClose: onClose,
                  onExitVerseStep: onExitVerseStep,
                  onSelectVerse: onSelectVerse,
                  onNavigate: onNavigate,
                ),
        ),
      ],
    );
  }
}

class _TestamentColumn extends StatelessWidget {
  const _TestamentColumn({
    required this.title,
    required this.bookCount,
    required this.groups,
    required this.columns,
    required this.shelf,
    required this.selectedBookId,
    required this.onSelectBook,
  });

  final String title;
  final int bookCount;
  final List<BookDivisionGroup> groups;
  final int columns;
  final Bookshelf shelf;
  final String selectedBookId;
  final ValueChanged<Book> onSelectBook;

  @override
  Widget build(BuildContext context) {
    final p = ShadTheme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.only(bottom: 8),
          decoration: BoxDecoration(
            border: Border(bottom: BorderSide(color: p.border)),
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                    color: p.foreground,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                '$bookCount ${bookCount == 1 ? 'book' : 'books'}',
                style: TextStyle(fontSize: 12, color: p.mutedForeground),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        for (var i = 0; i < groups.length; i++) ...[
          if (i > 0) const SizedBox(height: 14),
          Padding(
            padding: const EdgeInsets.only(left: 8, bottom: 6),
            child: Text(
              groups[i].division.label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: p.mutedForeground,
              ),
            ),
          ),
          buildSelectorGridRows<Book>(
            items: groups[i].books,
            columns: columns,
            spacing: 2,
            runSpacing: 2,
            itemBuilder: (book) => _DesktopBookRow(
              book: book,
              selected: book.id == selectedBookId,
              chapterCount: shelf.chapters(book.id).length,
              onTap: () => onSelectBook(book),
            ),
          ),
        ],
      ],
    );
  }
}

class _DesktopBookRow extends StatefulWidget {
  const _DesktopBookRow({
    required this.book,
    required this.selected,
    required this.chapterCount,
    required this.onTap,
  });

  final Book book;
  final bool selected;
  final int chapterCount;
  final VoidCallback onTap;

  @override
  State<_DesktopBookRow> createState() => _DesktopBookRowState();
}

class _DesktopBookRowState extends State<_DesktopBookRow> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final p = ShadTheme.of(context).colorScheme;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final activeBg = dark ? p.secondary : p.sidebar;
    final hoverBg = activeBg.withValues(alpha: 0.55);

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.onTap,
        child: Container(
          height: 34,
          padding: const EdgeInsets.symmetric(horizontal: 8),
          decoration: BoxDecoration(
            color: widget.selected
                ? activeBg
                : (_hovered ? hoverBg : Colors.transparent),
            borderRadius: BorderRadius.circular(6),
          ),
          child: Row(
            children: [
              BookIcon(
                bookId: widget.book.id,
                size: 16,
                selected: widget.selected,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  widget.book.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: widget.selected
                        ? FontWeight.w600
                        : FontWeight.w400,
                    color: p.foreground,
                  ),
                ),
              ),
              if (widget.selected) ...[
                const SizedBox(width: 4),
                Text(
                  '${widget.chapterCount}',
                  style: TextStyle(
                    fontSize: 12,
                    color: p.mutedForeground,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _DesktopChapterPane extends ConsumerWidget {
  const _DesktopChapterPane({
    required this.shelf,
    required this.selectedBook,
    required this.anchor,
    required this.onClose,
    required this.onEnterVerseStep,
    required this.onNavigate,
  });

  final Bookshelf shelf;
  final Book selectedBook;
  final StudyTab anchor;
  final VoidCallback onClose;
  final ValueChanged<int> onEnterVerseStep;
  final void Function({required String bookId, required int chapter, int verse})
  onNavigate;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = ShadTheme.of(context).colorScheme;
    final chapters = shelf.chapters(selectedBook.id);
    final currentChapter = anchor.location?.bookId == selectedBook.id
        ? anchor.location?.chapter
        : null;
    final topPassages = ref.watch(topPassagesInActiveSpaceProvider);
    final spaceName = ref.watch(
      studySessionProvider.select((library) => library.space.name),
    );

    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: BookHeroHeader(
                  bookId: selectedBook.id,
                  title: selectedBook.name,
                  subtitle:
                      '${bookHeroGenreLabel(selectedBook.id)} · '
                      '${chapters.length} ${chapters.length == 1 ? 'chapter' : 'chapters'}',
                  tileBackground: p.background,
                ),
              ),
              QuietIconButton(
                label: 'Close reference selector',
                icon: const Icon(Icons.close, size: 16),
                onPressed: onClose,
              ),
            ],
          ),
          const SizedBox(height: 24),
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            spacing: 8,
            runSpacing: 4,
            children: [
              Text(
                'Choose a chapter',
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w500,
                  color: p.mutedForeground,
                ),
              ),
              Text(
                'Shift-click for verses',
                style: TextStyle(fontSize: 11, color: p.mutedForeground),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Expanded(
            child: SingleChildScrollView(
              primary: false,
              child: buildSelectorGridRows<int>(
                items: chapters,
                columns: 5,
                spacing: 8,
                runSpacing: 8,
                itemBuilder: (chapter) => NumberTile(
                  number: chapter,
                  selected: chapter == currentChapter,
                  height: 44,
                  fontSize: 14,
                  borderRadius: 7,
                  idleBackground: p.background,
                  onTap: () {
                    if (HardwareKeyboard.instance.isShiftPressed) {
                      onEnterVerseStep(chapter);
                      return;
                    }
                    onNavigate(bookId: selectedBook.id, chapter: chapter);
                  },
                ),
              ),
            ),
          ),
          if (topPassages.isNotEmpty) ...[
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.only(top: 18),
              decoration: BoxDecoration(
                border: Border(top: BorderSide(color: p.border)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Top in $spaceName',
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w500,
                      color: p.mutedForeground,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final top in topPassages)
                        if (top.location != null)
                          TopPassageChip(
                            anchor: top,
                            onTap: () => onNavigate(
                              bookId: top.location!.bookId,
                              chapter: top.location!.chapter,
                            ),
                          ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _DesktopVersePane extends ConsumerWidget {
  const _DesktopVersePane({
    required this.selectedBook,
    required this.chapter,
    required this.resourceId,
    required this.selectedVerse,
    required this.onClose,
    required this.onExitVerseStep,
    required this.onSelectVerse,
    required this.onNavigate,
  });

  final Book selectedBook;
  final int chapter;
  final String resourceId;
  final int selectedVerse;
  final VoidCallback onClose;
  final VoidCallback onExitVerseStep;
  final ValueChanged<int> onSelectVerse;
  final void Function({required String bookId, required int chapter, int verse})
  onNavigate;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = ShadTheme.of(context).colorScheme;
    final versesAsync = ref.watch(
      chapterVersesProvider((resourceId, selectedBook.id, chapter)),
    );
    final verses = versesAsync.value ?? const <int>[];
    final activeVerse = verses.contains(selectedVerse)
        ? selectedVerse
        : (verses.isNotEmpty ? verses.first : 1);
    final preview = ref
        .watch(
          versePreviewProvider((
            resourceId,
            selectedBook.id,
            chapter,
            activeVerse,
          )),
        )
        .value;

    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              QuietBackLink(
                label: '${selectedBook.name} chapters',
                onTap: onExitVerseStep,
              ),
              const Spacer(),
              QuietIconButton(
                label: 'Close reference selector',
                icon: const Icon(Icons.close, size: 16),
                onPressed: onClose,
              ),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 10,
            runSpacing: 10,
            children: [
              BookHeroHeader(
                bookId: selectedBook.id,
                title: '${selectedBook.name} $chapter',
                subtitle: verses.isEmpty
                    ? resourceId.toUpperCase()
                    : '${verses.length} ${verses.length == 1 ? 'verse' : 'verses'} · ${resourceId.toUpperCase()}',
                tileBackground: p.background,
                titleSize: 30,
                tileSize: 42,
                iconSize: 22,
                expandTitle: false,
              ),
              QuietOutlinedButton(
                label: 'Open chapter',
                onTap: () =>
                    onNavigate(bookId: selectedBook.id, chapter: chapter),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Expanded(
            child: versesAsync.isLoading && verses.isEmpty
                ? Center(
                    child: Text(
                      'Loading…',
                      style: TextStyle(fontSize: 12, color: p.mutedForeground),
                    ),
                  )
                : SingleChildScrollView(
                    primary: false,
                    child: buildSelectorGridRows<int>(
                      items: verses,
                      columns: 6,
                      spacing: 6,
                      runSpacing: 6,
                      itemBuilder: (verse) => NumberTile(
                        number: verse,
                        selected: verse == activeVerse,
                        height: 38,
                        fontSize: 13,
                        borderRadius: 6,
                        idleBackground: p.background,
                        onTap: () => onSelectVerse(verse),
                      ),
                    ),
                  ),
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.only(top: 18),
            decoration: BoxDecoration(
              border: Border(top: BorderSide(color: p.border)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  '${selectedBook.name} $chapter:$activeVerse',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                    color: p.mutedForeground,
                  ),
                ),
                if (preview != null) ...[
                  const SizedBox(height: 4),
                  Text(
                    preview,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontFamily: 'Reading',
                      fontSize: 14,
                      height: 1.55,
                      color: p.foreground,
                    ),
                  ),
                ],
                const SizedBox(height: 14),
                PrimaryActionButton(
                  label: 'Open ${selectedBook.name} $chapter:$activeVerse',
                  height: 40,
                  onTap: () => onNavigate(
                    bookId: selectedBook.id,
                    chapter: chapter,
                    verse: activeVerse,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
