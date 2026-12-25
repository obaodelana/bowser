import 'dart:async';

import 'package:flutter/material.dart' hide Tab;
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import '../../data/bookshelf.dart';
import '../../models/bible_db.dart';
import '../../models/tab.dart';
import '../../state/shell_state.dart';
import '../config/theme.dart';
import '../toolbar/address_pill.dart';
import '../widgets/icons/book_icon.dart';
import '../widgets/tab_title.dart';
import 'book_divisions.dart';

enum _MobileStep { books, chapters, verses }

/// Full-screen quiet reference selector hosted inside [ReadingShell] beneath
/// the desktop [BrowserBar] or above the mobile [MobileBrowserBar].
///
/// - Wide viewports (`>= 780px` and non-compact): two-pane split with all
///   books grouped by literary division on the left and a chapter/verse matrix
///   (plus "Top in `space`" chips) on the right. Clicking a chapter opens it;
///   Shift-clicking a chapter drills into its verses with a live preview.
/// - Compact/narrow viewports: stepped Books → Chapters → (optional) Verses
///   flow with an OT/NT switch and an explicit "Pick verse" toggle.
class ReferenceSelector extends ConsumerStatefulWidget {
  const ReferenceSelector({
    super.key,
    required this.compact,
    required this.showInlineTranslation,
  });

  /// True under the shell's compact mobile breakpoint.
  final bool compact;

  /// True when the surrounding browser bar does not display a standalone
  /// [TranslationControl] (mobile and narrow desktop bars), so the selector
  /// surfaces one inside its own header.
  final bool showInlineTranslation;

  @override
  ConsumerState<ReferenceSelector> createState() => _ReferenceSelectorState();
}

class _ReferenceSelectorState extends ConsumerState<ReferenceSelector> {
  String? _selectedBookId;
  Testament _mobileTestament = Testament.oldTestament;
  _MobileStep _mobileStep = _MobileStep.books;
  bool _mobilePickVerse = false;
  int? _verseStepChapter;
  int _selectedVerse = 1;
  bool _seededFromAnchor = false;

  void _seedIfNeeded(StudyTab anchor) {
    if (_seededFromAnchor) return;
    _seededFromAnchor = true;
    final loc = anchor.location;
    if (loc != null) {
      _selectedBookId = loc.bookId;
      _mobileTestament = bookTestamentFor(loc.bookId);
      _selectedVerse = loc.verse;
    }
  }

  void _close() {
    ref.read(referenceSelectorOpenProvider.notifier).close();
  }

  Future<void> _navigate({
    required String bookId,
    required int chapter,
    int verse = 1,
  }) async {
    _close();
    await ref
        .read(studySessionProvider.notifier)
        .goToReference(bookId: bookId, chapter: chapter, verse: verse);
  }

  @override
  Widget build(BuildContext context) {
    final p = ShadTheme.of(context).colorScheme;
    final activeAnchor = ref.watch(
      studySessionProvider.select(
        (library) => library.space.activeTab?.currentStudyTab,
      ),
    );
    final defaultRef = ref.watch(defaultReferenceProvider);
    final anchor =
        (activeAnchor != null &&
            activeAnchor.kind == StudyTabKind.bible &&
            activeAnchor.location != null)
        ? activeAnchor
        : defaultRef;
    _seedIfNeeded(anchor);

    final resourceId = anchor.resourceId;
    final shelfAsync = ref.watch(bookshelfForProvider(resourceId));
    final shelf = shelfAsync.value;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: p.background,
        border: widget.compact
            ? null
            : Border(top: BorderSide(color: p.border)),
      ),
      child: shelf == null
          ? Center(
              child: Text(
                shelfAsync.hasError ? 'Books unavailable.' : 'Loading…',
                style: TextStyle(fontSize: 12, color: p.mutedForeground),
              ),
            )
          : _buildWithShelf(context, p, shelf, anchor),
    );
  }

  Widget _buildWithShelf(
    BuildContext context,
    ShadColorScheme p,
    Bookshelf shelf,
    StudyTab anchor,
  ) {
    final availableBooks = [
      for (final book in shelf.books)
        if (shelf.chapters(book.id).isNotEmpty) book,
    ];
    if (availableBooks.isEmpty) {
      return Center(
        child: Text(
          'No books available.',
          style: TextStyle(fontSize: 12, color: p.mutedForeground),
        ),
      );
    }

    final selectedBook =
        availableBooks.where((b) => b.id == _selectedBookId).firstOrNull ??
        availableBooks
            .where((b) => b.id == anchor.location?.bookId)
            .firstOrNull ??
        availableBooks.first;

    return LayoutBuilder(
      builder: (context, constraints) {
        final useDesktopSplit = !widget.compact && constraints.maxWidth >= 780;
        if (useDesktopSplit) {
          return _buildDesktopSplit(
            context,
            p: p,
            shelf: shelf,
            availableBooks: availableBooks,
            selectedBook: selectedBook,
            anchor: anchor,
            maxWidth: constraints.maxWidth,
          );
        }
        return _buildMobileStepped(
          context,
          p: p,
          shelf: shelf,
          availableBooks: availableBooks,
          selectedBook: selectedBook,
          anchor: anchor,
        );
      },
    );
  }

  // ---------------------------------------------------------------------------
  // Desktop split layout
  // ---------------------------------------------------------------------------

  Widget _buildDesktopSplit(
    BuildContext context, {
    required ShadColorScheme p,
    required Bookshelf shelf,
    required List<Book> availableBooks,
    required Book selectedBook,
    required StudyTab anchor,
    required double maxWidth,
  }) {
    final grouped = groupBooksByDivision(availableBooks);
    final rightPaneWidth = maxWidth >= 1220 ? 416.0 : 340.0;
    final leftPaneWidth = maxWidth - rightPaneWidth;
    final sideBySideTestaments = leftPaneWidth >= 660;
    final otCount = grouped.oldTestament.fold<int>(
      0,
      (sum, g) => sum + g.books.length,
    );
    final ntCount = grouped.newTestament.fold<int>(
      0,
      (sum, g) => sum + g.books.length,
    );
    final hPad = maxWidth >= 1220 ? 40.0 : 24.0;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: SingleChildScrollView(
            padding: EdgeInsets.symmetric(horizontal: hPad, vertical: 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (widget.showInlineTranslation) ...[
                  const Align(
                    alignment: Alignment.centerRight,
                    child: TranslationControl(),
                  ),
                  const SizedBox(height: 16),
                ],
                if (sideBySideTestaments)
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        flex: 3,
                        child: _buildTestamentColumn(
                          p: p,
                          title: 'Old Testament',
                          bookCount: otCount,
                          groups: grouped.oldTestament,
                          columns: 3,
                          shelf: shelf,
                          selectedBookId: selectedBook.id,
                        ),
                      ),
                      const SizedBox(width: 32),
                      Expanded(
                        flex: 2,
                        child: _buildTestamentColumn(
                          p: p,
                          title: 'New Testament',
                          bookCount: ntCount,
                          groups: grouped.newTestament,
                          columns: 2,
                          shelf: shelf,
                          selectedBookId: selectedBook.id,
                        ),
                      ),
                    ],
                  )
                else ...[
                  _buildTestamentColumn(
                    p: p,
                    title: 'Old Testament',
                    bookCount: otCount,
                    groups: grouped.oldTestament,
                    columns: 2,
                    shelf: shelf,
                    selectedBookId: selectedBook.id,
                  ),
                  const SizedBox(height: 24),
                  _buildTestamentColumn(
                    p: p,
                    title: 'New Testament',
                    bookCount: ntCount,
                    groups: grouped.newTestament,
                    columns: 2,
                    shelf: shelf,
                    selectedBookId: selectedBook.id,
                  ),
                ],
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
          child: _verseStepChapter == null
              ? _buildDesktopChapterPane(
                  context,
                  p: p,
                  shelf: shelf,
                  selectedBook: selectedBook,
                  anchor: anchor,
                )
              : _buildDesktopVersePane(
                  context,
                  p: p,
                  selectedBook: selectedBook,
                  chapter: _verseStepChapter!,
                  resourceId: anchor.resourceId,
                ),
        ),
      ],
    );
  }

  Widget _buildTestamentColumn({
    required ShadColorScheme p,
    required String title,
    required int bookCount,
    required List<BookDivisionGroup> groups,
    required int columns,
    required Bookshelf shelf,
    required String selectedBookId,
  }) {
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
              Text(
                title,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: p.foreground,
                ),
              ),
              const Spacer(),
              Text(
                '$bookCount ${bookCount == 1 ? 'book' : 'books'}',
                style: TextStyle(fontSize: 11, color: p.mutedForeground),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        for (var i = 0; i < groups.length; i++) ...[
          if (i > 0) const SizedBox(height: 12),
          Padding(
            padding: const EdgeInsets.only(left: 8, bottom: 5),
            child: Text(
              groups[i].division.label,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w500,
                color: p.mutedForeground,
              ),
            ),
          ),
          _buildGridRows<Book>(
            items: groups[i].books,
            columns: columns,
            spacing: 2,
            runSpacing: 2,
            itemBuilder: (book) {
              final isSelected = book.id == selectedBookId;
              final chapterCount = shelf.chapters(book.id).length;
              return _DesktopBookRow(
                book: book,
                selected: isSelected,
                chapterCount: chapterCount,
                onTap: () {
                  setState(() {
                    _selectedBookId = book.id;
                    _mobileTestament = bookTestamentFor(book.id);
                    _verseStepChapter = null;
                  });
                },
              );
            },
          ),
        ],
      ],
    );
  }

  Widget _buildDesktopChapterPane(
    BuildContext context, {
    required ShadColorScheme p,
    required Bookshelf shelf,
    required Book selectedBook,
    required StudyTab anchor,
  }) {
    final chapters = shelf.chapters(selectedBook.id);
    final currentChapter = anchor.location?.bookId == selectedBook.id
        ? anchor.location?.chapter
        : null;
    final topPassages = ref.watch(topPassagesInActiveSpaceProvider);
    final spaceName = ref.watch(
      studySessionProvider.select((library) => library.space.name),
    );

    return Padding(
      padding: const EdgeInsets.all(32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _BookHeroHeader(
            bookId: selectedBook.id,
            title: selectedBook.name,
            subtitle:
                '${bookHeroGenreLabel(selectedBook.id)} · '
                '${chapters.length} ${chapters.length == 1 ? 'chapter' : 'chapters'}',
            tileBackground: p.background,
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
              child: _buildGridRows<int>(
                items: chapters,
                columns: 5,
                spacing: 8,
                runSpacing: 8,
                itemBuilder: (chapter) => _NumberTile(
                  number: chapter,
                  selected: chapter == currentChapter,
                  height: 44,
                  fontSize: 14,
                  borderRadius: 7,
                  idleBackground: p.background,
                  onTap: () {
                    if (HardwareKeyboard.instance.isShiftPressed) {
                      setState(() {
                        _verseStepChapter = chapter;
                        _selectedVerse =
                            (anchor.location?.bookId == selectedBook.id &&
                                anchor.location?.chapter == chapter)
                            ? anchor.location!.verse
                            : 1;
                      });
                      return;
                    }
                    unawaited(
                      _navigate(bookId: selectedBook.id, chapter: chapter),
                    );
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
                          _TopPassageChip(
                            anchor: top,
                            onTap: () => unawaited(
                              _navigate(
                                bookId: top.location!.bookId,
                                chapter: top.location!.chapter,
                              ),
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

  Widget _buildDesktopVersePane(
    BuildContext context, {
    required ShadColorScheme p,
    required Book selectedBook,
    required int chapter,
    required String resourceId,
  }) {
    final versesAsync = ref.watch(
      chapterVersesProvider((resourceId, selectedBook.id, chapter)),
    );
    final verses = versesAsync.value ?? const <int>[];
    final activeVerse = verses.contains(_selectedVerse)
        ? _selectedVerse
        : (verses.isNotEmpty ? verses.first : 1);
    final previewAsync = ref.watch(
      versePreviewProvider((resourceId, selectedBook.id, chapter, activeVerse)),
    );
    final preview = previewAsync.value;

    return Padding(
      padding: const EdgeInsets.all(32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Align(
            alignment: Alignment.centerLeft,
            child: _QuietBackLink(
              label: '${selectedBook.name} chapters',
              onTap: () => setState(() => _verseStepChapter = null),
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 10,
            runSpacing: 10,
            children: [
              _BookHeroHeader(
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
              _QuietOutlinedButton(
                label: 'Open chapter',
                onTap: () => unawaited(
                  _navigate(bookId: selectedBook.id, chapter: chapter),
                ),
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
                    child: _buildGridRows<int>(
                      items: verses,
                      columns: 6,
                      spacing: 6,
                      runSpacing: 6,
                      itemBuilder: (verse) => _NumberTile(
                        number: verse,
                        selected: verse == activeVerse,
                        height: 38,
                        fontSize: 13,
                        borderRadius: 6,
                        idleBackground: p.background,
                        onTap: () => setState(() => _selectedVerse = verse),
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
                _PrimaryActionButton(
                  label: 'Open ${selectedBook.name} $chapter:$activeVerse',
                  height: 40,
                  onTap: () => unawaited(
                    _navigate(
                      bookId: selectedBook.id,
                      chapter: chapter,
                      verse: activeVerse,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Mobile / narrow stepped layout
  // ---------------------------------------------------------------------------

  Widget _buildMobileStepped(
    BuildContext context, {
    required ShadColorScheme p,
    required Bookshelf shelf,
    required List<Book> availableBooks,
    required Book selectedBook,
    required StudyTab anchor,
  }) {
    return switch (_mobileStep) {
      _MobileStep.books => _buildMobileBooksStep(
        p: p,
        shelf: shelf,
        availableBooks: availableBooks,
        selectedBook: selectedBook,
      ),
      _MobileStep.chapters => _buildMobileChaptersStep(
        p: p,
        shelf: shelf,
        selectedBook: selectedBook,
        anchor: anchor,
      ),
      _MobileStep.verses => _buildMobileVersesStep(
        p: p,
        selectedBook: selectedBook,
        chapter:
            _verseStepChapter ??
            (anchor.location?.bookId == selectedBook.id
                ? anchor.location!.chapter
                : shelf.chapters(selectedBook.id).first),
        resourceId: anchor.resourceId,
      ),
    };
  }

  Widget _buildMobileBooksStep({
    required ShadColorScheme p,
    required Bookshelf shelf,
    required List<Book> availableBooks,
    required Book selectedBook,
  }) {
    final grouped = groupBooksByDivision(availableBooks);
    final groups = _mobileTestament == Testament.oldTestament
        ? grouped.oldTestament
        : grouped.newTestament;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.fromLTRB(20, 10, 20, 12),
          decoration: BoxDecoration(
            border: Border(bottom: BorderSide(color: p.border)),
          ),
          child: Row(
            children: [
              Expanded(
                child: _TestamentSwitch(
                  selected: _mobileTestament,
                  onChanged: (testament) =>
                      setState(() => _mobileTestament = testament),
                ),
              ),
              if (widget.showInlineTranslation) ...[
                const SizedBox(width: 10),
                const TranslationControl(),
              ],
            ],
          ),
        ),
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var i = 0; i < groups.length; i++) ...[
                  if (i > 0) const SizedBox(height: 18),
                  Padding(
                    padding: const EdgeInsets.only(left: 2, bottom: 8),
                    child: Text(
                      groups[i].division.label,
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w500,
                        color: p.mutedForeground,
                      ),
                    ),
                  ),
                  _buildGridRows<Book>(
                    items: groups[i].books,
                    columns: 2,
                    spacing: 8,
                    runSpacing: 8,
                    itemBuilder: (book) => _MobileBookTile(
                      book: book,
                      chapterCount: shelf.chapters(book.id).length,
                      selected: book.id == selectedBook.id,
                      onTap: () {
                        setState(() {
                          _selectedBookId = book.id;
                          _verseStepChapter = null;
                          _mobileStep = _MobileStep.chapters;
                        });
                      },
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildMobileChaptersStep({
    required ShadColorScheme p,
    required Bookshelf shelf,
    required Book selectedBook,
    required StudyTab anchor,
  }) {
    final chapters = shelf.chapters(selectedBook.id);
    final currentChapter =
        (anchor.location?.bookId == selectedBook.id &&
            chapters.contains(anchor.location?.chapter))
        ? anchor.location!.chapter
        : chapters.first;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 10, 20, 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    _QuietBackLink(
                      label: 'Books',
                      onTap: () =>
                          setState(() => _mobileStep = _MobileStep.books),
                    ),
                    const Spacer(),
                    if (widget.showInlineTranslation)
                      const TranslationControl(),
                  ],
                ),
                const SizedBox(height: 14),
                _BookHeroHeader(
                  bookId: selectedBook.id,
                  title: selectedBook.name,
                  subtitle:
                      '${bookHeroGenreLabel(selectedBook.id)} · '
                      '${chapters.length} ${chapters.length == 1 ? 'chapter' : 'chapters'}',
                  tileBackground: p.popover,
                ),
                const SizedBox(height: 20),
                _buildGridRows<int>(
                  items: chapters,
                  columns: 5,
                  spacing: 10,
                  runSpacing: 10,
                  itemBuilder: (chapter) => _NumberTile(
                    number: chapter,
                    selected:
                        anchor.location?.bookId == selectedBook.id &&
                        chapter == currentChapter,
                    height: 52,
                    fontSize: 15,
                    borderRadius: 8,
                    idleBackground: p.popover,
                    onTap: () {
                      if (_mobilePickVerse) {
                        setState(() {
                          _verseStepChapter = chapter;
                          _selectedVerse =
                              (anchor.location?.bookId == selectedBook.id &&
                                  anchor.location?.chapter == chapter)
                              ? anchor.location!.verse
                              : 1;
                          _mobileStep = _MobileStep.verses;
                        });
                        return;
                      }
                      unawaited(
                        _navigate(bookId: selectedBook.id, chapter: chapter),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          decoration: BoxDecoration(
            color: p.popover,
            border: Border(top: BorderSide(color: p.border)),
          ),
          child: Row(
            children: [
              _PickVerseToggle(
                value: _mobilePickVerse,
                onChanged: (next) => setState(() => _mobilePickVerse = next),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Align(
                  alignment: Alignment.centerRight,
                  child: _PrimaryActionButton(
                    label: 'Open ${selectedBook.name} $currentChapter',
                    height: 36,
                    horizontalPadding: 14,
                    onTap: () => unawaited(
                      _navigate(
                        bookId: selectedBook.id,
                        chapter: currentChapter,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildMobileVersesStep({
    required ShadColorScheme p,
    required Book selectedBook,
    required int chapter,
    required String resourceId,
  }) {
    final versesAsync = ref.watch(
      chapterVersesProvider((resourceId, selectedBook.id, chapter)),
    );
    final verses = versesAsync.value ?? const <int>[];
    final activeVerse = verses.contains(_selectedVerse)
        ? _selectedVerse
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

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 10, 20, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    _QuietBackLink(
                      label: selectedBook.name,
                      onTap: () =>
                          setState(() => _mobileStep = _MobileStep.chapters),
                    ),
                    const Spacer(),
                    if (widget.showInlineTranslation)
                      const TranslationControl(),
                  ],
                ),
                const SizedBox(height: 14),
                _BookHeroHeader(
                  bookId: selectedBook.id,
                  title: '${selectedBook.name} $chapter',
                  subtitle: verses.isEmpty
                      ? bookHeroGenreLabel(selectedBook.id)
                      : '${bookHeroGenreLabel(selectedBook.id)} · ${verses.length} ${verses.length == 1 ? 'verse' : 'verses'}',
                  tileBackground: p.popover,
                  titleSize: 30,
                  tileSize: 42,
                  iconSize: 22,
                ),
                const SizedBox(height: 16),
                if (versesAsync.isLoading && verses.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 24),
                    child: Center(
                      child: Text(
                        'Loading…',
                        style: TextStyle(
                          fontSize: 12,
                          color: p.mutedForeground,
                        ),
                      ),
                    ),
                  )
                else
                  _buildGridRows<int>(
                    items: verses,
                    columns: 5,
                    spacing: 7,
                    runSpacing: 7,
                    itemBuilder: (verse) => _NumberTile(
                      number: verse,
                      selected: verse == activeVerse,
                      height: 42,
                      fontSize: 13.5,
                      borderRadius: 7,
                      idleBackground: p.popover,
                      onTap: () => setState(() => _selectedVerse = verse),
                    ),
                  ),
              ],
            ),
          ),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          decoration: BoxDecoration(
            color: p.popover,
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
                const SizedBox(height: 2),
                Text(
                  preview,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontFamily: 'Reading',
                    fontSize: 13,
                    height: 1.45,
                    color: p.foreground,
                  ),
                ),
              ],
              const SizedBox(height: 10),
              _PrimaryActionButton(
                label: 'Open ${selectedBook.name} $chapter:$activeVerse',
                height: 40,
                onTap: () => unawaited(
                  _navigate(
                    bookId: selectedBook.id,
                    chapter: chapter,
                    verse: activeVerse,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Builds an evenly distributed multi-column grid using plain [Row]s so it
/// composes inside a [SingleChildScrollView] without nested scrollables.
Widget _buildGridRows<T>({
  required List<T> items,
  required int columns,
  required double spacing,
  required double runSpacing,
  required Widget Function(T item) itemBuilder,
}) {
  final rows = <Widget>[];
  for (var start = 0; start < items.length; start += columns) {
    final rowChildren = <Widget>[];
    for (var col = 0; col < columns; col++) {
      if (col > 0) rowChildren.add(SizedBox(width: spacing));
      final index = start + col;
      if (index < items.length) {
        rowChildren.add(Expanded(child: itemBuilder(items[index])));
      } else {
        rowChildren.add(const Expanded(child: SizedBox.shrink()));
      }
    }
    if (rows.isNotEmpty) rows.add(SizedBox(height: runSpacing));
    rows.add(Row(children: rowChildren));
  }
  return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: rows);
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
          height: 30,
          padding: const EdgeInsets.symmetric(horizontal: 8),
          decoration: BoxDecoration(
            color: widget.selected
                ? activeBg
                : (_hovered ? hoverBg : Colors.transparent),
            borderRadius: BorderRadius.circular(5),
          ),
          child: Row(
            children: [
              BookIcon(
                bookId: widget.book.id,
                size: 14,
                selected: widget.selected,
              ),
              const SizedBox(width: 7),
              Expanded(
                child: Text(
                  widget.book.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12.5,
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
                    fontSize: 10.5,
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

class _MobileBookTile extends StatelessWidget {
  const _MobileBookTile({
    required this.book,
    required this.chapterCount,
    required this.selected,
    required this.onTap,
  });

  final Book book;
  final int chapterCount;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = ShadTheme.of(context).colorScheme;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final selectedBg = dark ? p.secondary : p.sidebar;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Container(
        height: 44,
        padding: const EdgeInsets.symmetric(horizontal: 11),
        decoration: BoxDecoration(
          color: selected ? selectedBg : p.popover,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: selected
                ? p.foreground.withValues(alpha: 0.16)
                : Colors.transparent,
          ),
        ),
        child: Row(
          children: [
            BookIcon(bookId: book.id, size: 16, selected: selected),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                book.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                  color: p.foreground,
                ),
              ),
            ),
            const SizedBox(width: 4),
            Text(
              '$chapterCount',
              style: TextStyle(
                fontSize: 11,
                color: p.mutedForeground,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _NumberTile extends StatefulWidget {
  const _NumberTile({
    required this.number,
    required this.selected,
    required this.height,
    required this.fontSize,
    required this.borderRadius,
    required this.idleBackground,
    required this.onTap,
  });

  final int number;
  final bool selected;
  final double height;
  final double fontSize;
  final double borderRadius;
  final Color idleBackground;
  final VoidCallback onTap;

  @override
  State<_NumberTile> createState() => _NumberTileState();
}

class _NumberTileState extends State<_NumberTile> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final p = ShadTheme.of(context).colorScheme;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final hoverBg = dark ? p.secondary : p.sidebar;

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.onTap,
        child: Container(
          height: widget.height,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: widget.selected
                ? p.foreground
                : (_hovered ? hoverBg : widget.idleBackground),
            borderRadius: BorderRadius.circular(widget.borderRadius),
            border: widget.selected
                ? null
                : Border.all(
                    color: _hovered
                        ? p.foreground.withValues(alpha: 0.16)
                        : p.border,
                  ),
          ),
          child: Text(
            '${widget.number}',
            style: TextStyle(
              fontSize: widget.fontSize,
              fontWeight: widget.selected
                  ? FontWeight.w600
                  : (_hovered ? FontWeight.w500 : FontWeight.w400),
              color: widget.selected ? p.background : p.foreground,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ),
      ),
    );
  }
}

class _BookHeroHeader extends StatelessWidget {
  const _BookHeroHeader({
    required this.bookId,
    required this.title,
    required this.subtitle,
    required this.tileBackground,
    this.titleSize = 32,
    this.tileSize = 44,
    this.iconSize = 24,
    this.expandTitle = true,
  });

  final String bookId;
  final String title;
  final String subtitle;
  final Color tileBackground;
  final double titleSize;
  final double tileSize;
  final double iconSize;
  final bool expandTitle;

  @override
  Widget build(BuildContext context) {
    final p = ShadTheme.of(context).colorScheme;
    final textCol = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontFamily: 'Reading',
            fontSize: titleSize,
            height: 1.1,
            letterSpacing: -0.6,
            color: p.foreground,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          subtitle,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(fontSize: 12, color: p.mutedForeground),
        ),
      ],
    );
    return Row(
      mainAxisSize: expandTitle ? MainAxisSize.max : MainAxisSize.min,
      children: [
        Container(
          width: tileSize,
          height: tileSize,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: tileBackground,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: p.border),
          ),
          child: BookIcon(bookId: bookId, size: iconSize, selected: true),
        ),
        const SizedBox(width: 14),
        if (expandTitle) Expanded(child: textCol) else Flexible(child: textCol),
      ],
    );
  }
}

class _TopPassageChip extends StatefulWidget {
  const _TopPassageChip({required this.anchor, required this.onTap});

  final StudyTab anchor;
  final VoidCallback onTap;

  @override
  State<_TopPassageChip> createState() => _TopPassageChipState();
}

class _TopPassageChipState extends State<_TopPassageChip> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final p = ShadTheme.of(context).colorScheme;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final hoverBg = dark ? p.secondary : p.sidebar;
    final label = chapterTitleOf(widget.anchor.title, widget.anchor.resourceId);

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.onTap,
        child: Container(
          height: 30,
          padding: const EdgeInsets.symmetric(horizontal: 10),
          decoration: BoxDecoration(
            color: _hovered ? hoverBg : p.background,
            borderRadius: BorderRadius.circular(6),
            border: Border.all(color: p.border),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              BookIcon(bookId: widget.anchor.location?.bookId, size: 13),
              const SizedBox(width: 6),
              Text(label, style: TextStyle(fontSize: 12, color: p.foreground)),
            ],
          ),
        ),
      ),
    );
  }
}

class _TestamentSwitch extends StatelessWidget {
  const _TestamentSwitch({required this.selected, required this.onChanged});

  final Testament selected;
  final ValueChanged<Testament> onChanged;

  @override
  Widget build(BuildContext context) {
    final p = ShadTheme.of(context).colorScheme;
    Widget tab(Testament value, String label) {
      final active = selected == value;
      return Expanded(
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => onChanged(value),
          child: Container(
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: active ? p.background : Colors.transparent,
              borderRadius: BorderRadius.circular(6),
              border: active ? Border.all(color: p.border) : null,
            ),
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 12,
                fontWeight: active ? FontWeight.w500 : FontWeight.w400,
                color: active ? p.foreground : p.mutedForeground,
              ),
            ),
          ),
        ),
      );
    }

    return Container(
      height: 38,
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: p.canvas,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        children: [
          tab(Testament.oldTestament, 'Old Testament'),
          const SizedBox(width: 3),
          tab(Testament.newTestament, 'New Testament'),
        ],
      ),
    );
  }
}

class _QuietBackLink extends StatelessWidget {
  const _QuietBackLink({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = ShadTheme.of(context).colorScheme;
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.chevron_left, size: 16, color: p.mutedForeground),
              const SizedBox(width: 2),
              Text(
                label,
                style: TextStyle(fontSize: 12.5, color: p.mutedForeground),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _QuietOutlinedButton extends StatelessWidget {
  const _QuietOutlinedButton({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = ShadTheme.of(context).colorScheme;
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Container(
          height: 32,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: p.background,
            borderRadius: BorderRadius.circular(6),
            border: Border.all(color: p.foreground.withValues(alpha: 0.16)),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w500,
              color: p.foreground,
            ),
          ),
        ),
      ),
    );
  }
}

class _PrimaryActionButton extends StatelessWidget {
  const _PrimaryActionButton({
    required this.label,
    required this.height,
    required this.onTap,
    this.horizontalPadding = 16,
  });

  final String label;
  final double height;
  final VoidCallback onTap;
  final double horizontalPadding;

  @override
  Widget build(BuildContext context) {
    final p = ShadTheme.of(context).colorScheme;
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Container(
          height: height,
          padding: EdgeInsets.symmetric(horizontal: horizontalPadding),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: p.foreground,
            borderRadius: BorderRadius.circular(7),
          ),
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w500,
              color: p.background,
            ),
          ),
        ),
      ),
    );
  }
}

class _PickVerseToggle extends StatelessWidget {
  const _PickVerseToggle({required this.value, required this.onChanged});

  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final p = ShadTheme.of(context).colorScheme;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => onChanged(!value),
      child: Container(
        height: 36,
        padding: const EdgeInsets.symmetric(horizontal: 11),
        decoration: BoxDecoration(
          color: p.background,
          borderRadius: BorderRadius.circular(7),
          border: Border.all(color: p.border),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Pick verse',
              style: TextStyle(fontSize: 12, color: p.foreground),
            ),
            const SizedBox(width: 8),
            AnimatedContainer(
              duration: const Duration(milliseconds: 140),
              width: 28,
              height: 16,
              padding: const EdgeInsets.all(2),
              decoration: BoxDecoration(
                color: value ? p.foreground : p.canvas,
                borderRadius: BorderRadius.circular(8),
              ),
              alignment: value ? Alignment.centerRight : Alignment.centerLeft,
              child: Container(
                width: 12,
                height: 12,
                decoration: BoxDecoration(
                  color: value ? p.background : p.mutedForeground,
                  shape: BoxShape.circle,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
