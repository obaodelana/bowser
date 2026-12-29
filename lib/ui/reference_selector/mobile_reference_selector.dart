// ignore: deprecated_member_use
import 'package:flutter/material.dart' hide Tab;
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

/// Current step in the compact/narrow stepped reference selector.
enum MobileSelectorStep { books, chapters, verses }

/// Compact and narrow-viewport stepped reference selector:
/// Books (OT/NT switch) → Chapters (`Pick verse` toggle) → Verses (live preview).
class MobileReferenceSelector extends ConsumerWidget {
  const MobileReferenceSelector({
    super.key,
    required this.shelf,
    required this.availableBooks,
    required this.selectedBook,
    required this.anchor,
    required this.compact,
    required this.showInlineTranslation,
    required this.step,
    required this.testament,
    required this.pickVerse,
    required this.verseStepChapter,
    required this.selectedVerse,
    required this.onClose,
    required this.onChangeTestament,
    required this.onChangeStep,
    required this.onSelectBook,
    required this.onTogglePickVerse,
    required this.onEnterVerseStep,
    required this.onSelectVerse,
    required this.onNavigate,
  });

  final Bookshelf shelf;
  final List<Book> availableBooks;
  final Book selectedBook;
  final StudyTab anchor;
  final bool compact;
  final bool showInlineTranslation;
  final MobileSelectorStep step;
  final Testament testament;
  final bool pickVerse;
  final int? verseStepChapter;
  final int selectedVerse;
  final VoidCallback onClose;
  final ValueChanged<Testament> onChangeTestament;
  final ValueChanged<MobileSelectorStep> onChangeStep;
  final ValueChanged<Book> onSelectBook;
  final ValueChanged<bool> onTogglePickVerse;
  final ValueChanged<int> onEnterVerseStep;
  final ValueChanged<int> onSelectVerse;
  final void Function({required String bookId, required int chapter, int verse})
  onNavigate;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return switch (step) {
      MobileSelectorStep.books => _MobileBooksStep(
        shelf: shelf,
        availableBooks: availableBooks,
        selectedBook: selectedBook,
        compact: compact,
        showInlineTranslation: showInlineTranslation,
        testament: testament,
        onClose: onClose,
        onChangeTestament: onChangeTestament,
        onSelectBook: onSelectBook,
      ),
      MobileSelectorStep.chapters => _MobileChaptersStep(
        shelf: shelf,
        selectedBook: selectedBook,
        anchor: anchor,
        showInlineTranslation: showInlineTranslation,
        pickVerse: pickVerse,
        onClose: onClose,
        onBackToBooks: () => onChangeStep(MobileSelectorStep.books),
        onTogglePickVerse: onTogglePickVerse,
        onEnterVerseStep: onEnterVerseStep,
        onNavigate: onNavigate,
      ),
      MobileSelectorStep.verses => _MobileVersesStep(
        selectedBook: selectedBook,
        chapter:
            verseStepChapter ??
            (anchor.location?.bookId == selectedBook.id
                ? anchor.location!.chapter
                : shelf.chapters(selectedBook.id).first),
        resourceId: anchor.resourceId,
        showInlineTranslation: showInlineTranslation,
        selectedVerse: selectedVerse,
        onClose: onClose,
        onBackToChapters: () => onChangeStep(MobileSelectorStep.chapters),
        onSelectVerse: onSelectVerse,
        onNavigate: onNavigate,
      ),
    };
  }
}

class _MobileBooksStep extends StatelessWidget {
  const _MobileBooksStep({
    required this.shelf,
    required this.availableBooks,
    required this.selectedBook,
    required this.compact,
    required this.showInlineTranslation,
    required this.testament,
    required this.onClose,
    required this.onChangeTestament,
    required this.onSelectBook,
  });

  final Bookshelf shelf;
  final List<Book> availableBooks;
  final Book selectedBook;
  final bool compact;
  final bool showInlineTranslation;
  final Testament testament;
  final VoidCallback onClose;
  final ValueChanged<Testament> onChangeTestament;
  final ValueChanged<Book> onSelectBook;

  @override
  Widget build(BuildContext context) {
    final p = ShadTheme.of(context).colorScheme;
    final grouped = groupBooksByDivision(availableBooks);
    final groups = testament == Testament.oldTestament
        ? grouped.oldTestament
        : grouped.newTestament;

    final controlsBar = Container(
      key: const ValueKey('mobile-selector-controls-bar'),
      padding: const EdgeInsets.fromLTRB(20, 10, 12, 10),
      decoration: BoxDecoration(
        color: compact ? p.popover : p.background,
        border: compact
            ? Border(top: BorderSide(color: p.border))
            : Border(bottom: BorderSide(color: p.border)),
      ),
      child: Row(
        children: [
          Expanded(
            child: TestamentSwitch(
              selected: testament,
              onChanged: onChangeTestament,
            ),
          ),
          if (showInlineTranslation) ...[
            const SizedBox(width: 8),
            const TranslationControl(),
          ],
          const SizedBox(width: 4),
          QuietIconButton(
            label: 'Close reference selector',
            icon: const Icon(Icons.close, size: 16),
            onPressed: onClose,
          ),
        ],
      ),
    );

    final bookList = Expanded(
      child: SingleChildScrollView(
        primary: false,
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
              buildSelectorGridRows<Book>(
                items: groups[i].books,
                columns: 2,
                spacing: 8,
                runSpacing: 8,
                itemBuilder: (book) => _MobileBookTile(
                  book: book,
                  chapterCount: shelf.chapters(book.id).length,
                  selected: book.id == selectedBook.id,
                  onTap: () => onSelectBook(book),
                ),
              ),
            ],
          ],
        ),
      ),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: compact ? [bookList, controlsBar] : [controlsBar, bookList],
    );
  }
}

class _MobileBookTile extends StatefulWidget {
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
  State<_MobileBookTile> createState() => _MobileBookTileState();
}

class _MobileBookTileState extends State<_MobileBookTile> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final p = ShadTheme.of(context).colorScheme;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final selectedBg = dark ? p.secondary : p.sidebar;
    final hoverBg = Color.lerp(p.popover, selectedBg, 0.72)!;

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.onTap,
        child: Container(
          height: 44,
          padding: const EdgeInsets.symmetric(horizontal: 11),
          decoration: BoxDecoration(
            color: widget.selected
                ? selectedBg
                : (_hovered ? hoverBg : p.popover),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: widget.selected
                  ? p.foreground.withValues(alpha: 0.16)
                  : (_hovered ? p.border : Colors.transparent),
            ),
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
                    fontSize: 13,
                    fontWeight: widget.selected
                        ? FontWeight.w600
                        : (_hovered ? FontWeight.w500 : FontWeight.w400),
                    color: p.foreground,
                  ),
                ),
              ),
              const SizedBox(width: 4),
              Text(
                '${widget.chapterCount}',
                style: TextStyle(
                  fontSize: 11,
                  color: p.mutedForeground,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MobileChaptersStep extends StatelessWidget {
  const _MobileChaptersStep({
    required this.shelf,
    required this.selectedBook,
    required this.anchor,
    required this.showInlineTranslation,
    required this.pickVerse,
    required this.onClose,
    required this.onBackToBooks,
    required this.onTogglePickVerse,
    required this.onEnterVerseStep,
    required this.onNavigate,
  });

  final Bookshelf shelf;
  final Book selectedBook;
  final StudyTab anchor;
  final bool showInlineTranslation;
  final bool pickVerse;
  final VoidCallback onClose;
  final VoidCallback onBackToBooks;
  final ValueChanged<bool> onTogglePickVerse;
  final ValueChanged<int> onEnterVerseStep;
  final void Function({required String bookId, required int chapter, int verse})
  onNavigate;

  @override
  Widget build(BuildContext context) {
    final p = ShadTheme.of(context).colorScheme;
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
            primary: false,
            padding: const EdgeInsets.fromLTRB(20, 10, 20, 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    QuietBackLink(label: 'Books', onTap: onBackToBooks),
                    const Spacer(),
                    if (showInlineTranslation) ...[
                      const TranslationControl(),
                      const SizedBox(width: 4),
                    ],
                    QuietIconButton(
                      label: 'Close reference selector',
                      icon: const Icon(Icons.close, size: 16),
                      onPressed: onClose,
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                BookHeroHeader(
                  bookId: selectedBook.id,
                  title: selectedBook.name,
                  subtitle:
                      '${bookHeroGenreLabel(selectedBook.id)} · '
                      '${chapters.length} ${chapters.length == 1 ? 'chapter' : 'chapters'}',
                  tileBackground: p.popover,
                ),
                const SizedBox(height: 20),
                buildSelectorGridRows<int>(
                  items: chapters,
                  columns: 5,
                  spacing: 10,
                  runSpacing: 10,
                  itemBuilder: (chapter) => NumberTile(
                    number: chapter,
                    selected:
                        anchor.location?.bookId == selectedBook.id &&
                        chapter == currentChapter,
                    height: 52,
                    fontSize: 15,
                    borderRadius: 8,
                    idleBackground: p.popover,
                    onTap: () {
                      if (pickVerse) {
                        onEnterVerseStep(chapter);
                        return;
                      }
                      onNavigate(bookId: selectedBook.id, chapter: chapter);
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
              PickVerseToggle(value: pickVerse, onChanged: onTogglePickVerse),
              const SizedBox(width: 12),
              Expanded(
                child: Align(
                  alignment: Alignment.centerRight,
                  child: PrimaryActionButton(
                    label: 'Open ${selectedBook.name} $currentChapter',
                    height: 36,
                    horizontalPadding: 14,
                    onTap: () => onNavigate(
                      bookId: selectedBook.id,
                      chapter: currentChapter,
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
}

class _MobileVersesStep extends ConsumerWidget {
  const _MobileVersesStep({
    required this.selectedBook,
    required this.chapter,
    required this.resourceId,
    required this.showInlineTranslation,
    required this.selectedVerse,
    required this.onClose,
    required this.onBackToChapters,
    required this.onSelectVerse,
    required this.onNavigate,
  });

  final Book selectedBook;
  final int chapter;
  final String resourceId;
  final bool showInlineTranslation;
  final int selectedVerse;
  final VoidCallback onClose;
  final VoidCallback onBackToChapters;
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

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: SingleChildScrollView(
            primary: false,
            padding: const EdgeInsets.fromLTRB(20, 10, 20, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    QuietBackLink(
                      label: selectedBook.name,
                      onTap: onBackToChapters,
                    ),
                    const Spacer(),
                    if (showInlineTranslation) ...[
                      const TranslationControl(),
                      const SizedBox(width: 4),
                    ],
                    QuietIconButton(
                      label: 'Close reference selector',
                      icon: const Icon(Icons.close, size: 16),
                      onPressed: onClose,
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                BookHeroHeader(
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
                  buildSelectorGridRows<int>(
                    items: verses,
                    columns: 5,
                    spacing: 7,
                    runSpacing: 7,
                    itemBuilder: (verse) => NumberTile(
                      number: verse,
                      selected: verse == activeVerse,
                      height: 42,
                      fontSize: 13.5,
                      borderRadius: 7,
                      idleBackground: p.popover,
                      onTap: () => onSelectVerse(verse),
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
    );
  }
}
