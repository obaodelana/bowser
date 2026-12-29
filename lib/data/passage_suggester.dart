import '../models/bible_db.dart';
import '../models/passage_query.dart';
import '../models/search_history.dart';
import '../models/search_suggestion.dart';
import '../models/tab.dart';
import 'book_trie.dart';

/// Builds the passage search rows from a query: recent chapters when the
/// query is empty, then staged completions — books from the trie index,
/// chapters and verses bounded by the [BibleDB] catalog, with history hits
/// ranking their rows first.
final class PassageSuggester {
  PassageSuggester({
    required this.db,
    required this.index,
    this.resourceId = 'kjv',
  });

  final BibleDB db;
  final BookIndex index;

  /// The translation id the suggestion anchors carry.
  final String resourceId;

  static const _maxRows = 20;
  static const _maxBooks = 8;
  static const _maxPrefix = 10;

  /// How deep the book stage generates chapter rows: a bare book query
  /// surfaces chapters 1 through this many before the row cap cuts it off.
  static const _bookStageLevels = 5;

  Future<List<SearchSuggestion>> suggest(
    String raw, {
    SearchHistory? history,
  }) async {
    final seen = history ?? SearchHistory();
    final query = PassageQuery.parse(raw);

    // An empty query shows the most recently searched chapters — deduplicated
    // by `(bookId, chapter)` before capping at 5, and re-targeted to the
    // chosen translation when it carries the chapter so a search always opens
    // in what the user reads now, not the translation that recorded it.
    if (query.isEmpty) {
      final seenChapters = <(String, int)>{};
      final rows = <SearchSuggestion>[];
      for (final entry in seen.entries) {
        final location = entry.studyTab.location;
        if (entry.studyTab.kind == StudyTabKind.bible && location != null) {
          if (!seenChapters.add((location.bookId, location.chapter))) continue;
        }
        rows.add(await _historyRow(entry, seen));
        if (rows.length >= 5) break;
      }
      return rows;
    }

    final books = index.matching(query.bookText);
    if (books.isEmpty) {
      return [const SearchSuggestion(label: '', detail: 'No matching book')];
    }

    final rows = <SearchSuggestion>[];
    if (query.chapter == null) {
      await _bookRows(books.take(_maxBooks), seen, rows);
    } else {
      for (final book in books.take(_maxBooks)) {
        final chapters = await db.chapters(book.id);
        if (query.verse == null) {
          final matches = _prefixed(chapters, query.chapter!);
          if (matches.isEmpty) {
            if (books.length == 1 && query.chapter! > chapters.length) {
              rows.add(_hint('${book.name} has ${chapters.length} chapters'));
            }
            continue;
          }
          rows.addAll([
            for (final chapter in matches.take(_maxPrefix))
              await _chapterRow(book, chapter, seen),
          ]);
          continue;
        }
        final verses = await db.verses(book.id, query.chapter!);
        if (verses.isEmpty) {
          if (books.length == 1 && query.chapter! > chapters.length) {
            rows.add(_hint('${book.name} has ${chapters.length} chapters'));
          }
          continue;
        }
        final matches = _prefixed(verses, query.verse!);
        if (matches.isEmpty) {
          if (books.length == 1) {
            rows.add(
              _hint(
                '${book.name} ${query.chapter} has ${verses.length} verses',
              ),
            );
          }
          continue;
        }
        rows.addAll([
          for (final verse in matches.take(_maxPrefix))
            SearchSuggestion(
              label: '${book.name} ${query.chapter}:$verse',
              detail: resourceId.toUpperCase(),
              anchor: _anchor(book, query.chapter!, verse),
            ),
        ]);
      }
    }
    return _ranked(rows, query, books.firstOrNull?.id).take(_maxRows).toList();
  }

  /// Book queries have no bare book row: every matched book surfaces
  /// through its chapter rows, level by level — chapter 1 of every book
  /// before chapter 2 of any book — so a short prefix like 'jo' still
  /// shows each match with at least its first chapter. History chapters
  /// of the matched books come first and their chapters are not repeated
  /// by the generated levels.
  Future<void> _bookRows(
    Iterable<Book> books,
    SearchHistory seen,
    List<SearchSuggestion> rows,
  ) async {
    final matched = books.toList();
    final matchedIds = matched.map((book) => book.id).toSet();
    final chapterCounts = <String, int>{};
    for (final book in matched) {
      chapterCounts[book.id] = (await db.chapters(book.id)).length;
    }
    final knownChapters = <String, Set<int>>{};
    for (final entry in seen.entries) {
      final location = entry.studyTab.location;
      if (entry.studyTab.kind != StudyTabKind.bible || location == null) {
        continue;
      }
      if (!matchedIds.contains(location.bookId)) continue;
      if (!(knownChapters[location.bookId] ??= {}).add(location.chapter)) {
        continue;
      }
      rows.add(
        await _historyRow(entry, seen, book: matchedById(matched, location)),
      );
    }
    for (var level = 1; level <= _bookStageLevels; level++) {
      for (final book in matched) {
        if (level > chapterCounts[book.id]!) continue;
        if (knownChapters[book.id]?.contains(level) ?? false) continue;
        rows.add(await _chapterRow(book, level, seen));
      }
    }
  }

  Book? matchedById(List<Book> matched, Location location) {
    for (final book in matched) {
      if (book.id == location.bookId) return book;
    }
    return null;
  }

  /// One history-derived row. The anchor re-targets the chosen translation
  /// ([resourceId]) when it carries the chapter — the recorded
  /// translation is provenance, not the one to open next — and falls back
  /// to the recorded anchor when the chosen translation does not carry
  /// the book (an unsearchable twin still opens somewhere).
  Future<SearchSuggestion> _historyRow(
    SearchEntry entry,
    SearchHistory seen, {
    Book? book,
  }) async {
    final anchor = entry.studyTab;
    final location = anchor.location;
    if (anchor.kind != StudyTabKind.bible || location == null) {
      return _entryRow(entry);
    }
    book ??= index.byId(location.bookId);
    if (book == null) {
      final totalHits = _chapterHits(seen, location.bookId, location.chapter);
      return SearchSuggestion(
        label: anchor.title,
        detail: _hits(totalHits),
        anchor: anchor,
        hits: totalHits,
      );
    }
    return _chapterRow(book, location.chapter, seen);
  }

  SearchSuggestion _entryRow(SearchEntry entry) => SearchSuggestion(
    label: entry.studyTab.title,
    detail: _hits(entry.hits),
    anchor: entry.studyTab,
    hits: entry.hits,
  );

  int _chapterHits(SearchHistory history, String bookId, int chapter) {
    var total = 0;
    for (final entry in history.entries) {
      final location = entry.studyTab.location;
      if (entry.studyTab.kind == StudyTabKind.bible &&
          location != null &&
          location.bookId == bookId &&
          location.chapter == chapter) {
        total += entry.hits;
      }
    }
    return total;
  }

  /// One chapter row for [book]. When the history has recorded this
  /// chapter — under any translation — its combined hit count is the detail
  /// line and rides the row. The anchor is always generated for the chosen
  /// translation, so every reference open lands in what the user reads
  /// now (see [_historyRow]).
  Future<SearchSuggestion> _chapterRow(
    Book book,
    int chapter,
    SearchHistory history,
  ) async {
    final totalHits = _chapterHits(history, book.id, chapter);
    if (totalHits > 0) {
      return SearchSuggestion(
        label: '${book.name} $chapter',
        detail: _hits(totalHits),
        anchor: _anchor(book, chapter, 1),
        hits: totalHits,
      );
    }
    final verseCount = (await db.verses(book.id, chapter)).length;
    return SearchSuggestion(
      label: '${book.name} $chapter',
      detail: '$verseCount verses',
      anchor: _anchor(book, chapter, 1),
    );
  }

  StudyTab _anchor(Book book, int chapter, int verse) => StudyTab(
    // Chapter-level title on every row, plus the translation id: the tab
    // menu, tab row, page header and address bar name the chapter and its
    // resource ('Psalms 23 KJV'). The verse lives in the location and the
    // view scrolls to it ('John 3:16' opens a tab titled 'John 3 KJV',
    // scrolled to verse 16). Verse-1 anchors are plain chapter anchors.
    title: '${book.name} $chapter ${resourceId.toUpperCase()}',
    kind: StudyTabKind.bible,
    resourceId: resourceId,
    location: Location(bookId: book.id, chapter: chapter, verse: verse),
  );

  SearchSuggestion _hint(String detail) =>
      SearchSuggestion(label: '', detail: detail);

  /// Numbers whose decimal form starts with the typed digits, ascending:
  /// '2' completes to 2, 20, 21, …
  List<int> _prefixed(List<int> numbers, int typed) => [
    for (final number in numbers)
      if ('$number'.startsWith('$typed')) number,
  ];

  /// Ranking tiers, highest first:
  ///   1. the exact parsed reference (top-ranked book + typed chapter/verse),
  ///   2. history rows by hit count,
  ///   3. everything else in generated order.
  ///
  /// History alone must not bury the reference the reader actually typed:
  /// searching `john 1` with `John 10` and `3 John 1` in history used to
  /// surface `John 1` third (issue #12). The exact tier fixes that while
  /// keeping history useful for ambiguous/book-only queries. The index
  /// tiebreak keeps equal rows in generated order (Dart's sort is unstable).
  List<SearchSuggestion> _ranked(
    List<SearchSuggestion> rows,
    PassageQuery query,
    String? topBookId,
  ) {
    bool isExact(SearchSuggestion row) {
      final loc = row.anchor?.location;
      if (loc == null || query.chapter == null || topBookId == null) {
        return false;
      }
      return loc.bookId == topBookId &&
          loc.chapter == query.chapter &&
          loc.verse == (query.verse ?? 1);
    }

    final decorated =
        [
          for (final (index, row) in rows.indexed)
            (exact: isExact(row), hits: row.hits ?? -1, index: index, row: row),
        ]..sort((a, b) {
          if (a.exact != b.exact) return a.exact ? -1 : 1;
          final byHits = b.hits.compareTo(a.hits);
          return byHits != 0 ? byHits : a.index.compareTo(b.index);
        });
    return [for (final entry in decorated) entry.row];
  }

  String _hits(int hits) => hits == 1 ? '1 search' : '$hits searches';
}
