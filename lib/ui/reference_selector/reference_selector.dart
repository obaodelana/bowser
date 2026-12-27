import 'dart:async';

import 'package:flutter/material.dart' hide Tab;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import '../../data/bookshelf.dart';
import '../../models/book_divisions.dart';
import '../../models/tab.dart';
import '../../state/shell_state.dart';
import '../config/layout.dart';
import 'desktop_reference_selector.dart';
import 'mobile_reference_selector.dart';

/// Full-screen quiet reference selector hosted inside [ReadingShell] beneath
/// the desktop [BrowserBar] or above the mobile [MobileBrowserBar].
///
/// Owns transient selection state (staged book, testament tab, optional verse
/// step) and delegates presentation to [DesktopReferenceSelector] on wide
/// screens or [MobileReferenceSelector] on compact/narrow screens.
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
  MobileSelectorStep _mobileStep = MobileSelectorStep.books;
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

  void _navigate({
    required String bookId,
    required int chapter,
    int verse = 1,
  }) {
    ref.read(referenceSelectorOpenProvider.notifier).close();
    unawaited(
      ref
          .read(studySessionProvider.notifier)
          .goToReference(bookId: bookId, chapter: chapter, verse: verse),
    );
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

    final shelfAsync = ref.watch(bookshelfForProvider(anchor.resourceId));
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
          : _buildWithShelf(p, shelf, anchor),
    );
  }

  Widget _buildWithShelf(ShadColorScheme p, Bookshelf shelf, StudyTab anchor) {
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

    void closeSelector() =>
        ref.read(referenceSelectorOpenProvider.notifier).close();

    return LayoutBuilder(
      builder: (context, constraints) {
        final useDesktopSplit =
            !widget.compact &&
            constraints.maxWidth >= ReadingLayout.desktopSelectorMinWidth;
        if (useDesktopSplit) {
          return DesktopReferenceSelector(
            shelf: shelf,
            availableBooks: availableBooks,
            selectedBook: selectedBook,
            anchor: anchor,
            maxWidth: constraints.maxWidth,
            showInlineTranslation: widget.showInlineTranslation,
            verseStepChapter: _verseStepChapter,
            selectedVerse: _selectedVerse,
            onClose: closeSelector,
            onSelectBook: (book) => setState(() {
              _selectedBookId = book.id;
              _mobileTestament = bookTestamentFor(book.id);
              _verseStepChapter = null;
            }),
            onEnterVerseStep: (chapter) => setState(() {
              _verseStepChapter = chapter;
              _selectedVerse =
                  (anchor.location?.bookId == selectedBook.id &&
                      anchor.location?.chapter == chapter)
                  ? anchor.location!.verse
                  : 1;
            }),
            onExitVerseStep: () => setState(() => _verseStepChapter = null),
            onSelectVerse: (verse) => setState(() => _selectedVerse = verse),
            onNavigate: _navigate,
          );
        }
        return MobileReferenceSelector(
          shelf: shelf,
          availableBooks: availableBooks,
          selectedBook: selectedBook,
          anchor: anchor,
          compact: widget.compact,
          showInlineTranslation: widget.showInlineTranslation,
          step: _mobileStep,
          testament: _mobileTestament,
          pickVerse: _mobilePickVerse,
          verseStepChapter: _verseStepChapter,
          selectedVerse: _selectedVerse,
          onClose: closeSelector,
          onChangeTestament: (t) => setState(() => _mobileTestament = t),
          onChangeStep: (s) => setState(() => _mobileStep = s),
          onSelectBook: (book) => setState(() {
            _selectedBookId = book.id;
            _verseStepChapter = null;
            _mobileStep = MobileSelectorStep.chapters;
          }),
          onTogglePickVerse: (v) => setState(() => _mobilePickVerse = v),
          onEnterVerseStep: (chapter) => setState(() {
            _verseStepChapter = chapter;
            _selectedVerse =
                (anchor.location?.bookId == selectedBook.id &&
                    anchor.location?.chapter == chapter)
                ? anchor.location!.verse
                : 1;
            _mobileStep = MobileSelectorStep.verses;
          }),
          onSelectVerse: (verse) => setState(() => _selectedVerse = verse),
          onNavigate: _navigate,
        );
      },
    );
  }
}
