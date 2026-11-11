import '../models/bible_db.dart';

/// The walking ground for chapter navigation inside one translation: its
/// ordered books and the chapters each carries. Built once per translation
/// from its `BibleDB`; gaps stay gaps — navigation steps between chapters
/// the translation actually carries, never invented ones.
final class Bookshelf {
  Bookshelf(List<Book> books, Map<String, List<int>> chapterLists)
    : books = List.unmodifiable(books),
      chapterLists = {
        for (final entry in chapterLists.entries)
          if (entry.value.isNotEmpty) entry.key: List.unmodifiable(entry.value),
      };

  /// All books in the translation's own order.
  final List<Book> books;

  /// Available chapters per book id, ascending; books without chapters
  /// carry no entry and are skipped when walking.
  final Map<String, List<int>> chapterLists;

  Book? byId(String bookId) =>
      books.where((book) => book.id == bookId).firstOrNull;

  List<int> chapters(String bookId) => chapterLists[bookId] ?? const [];

  /// The chapter before [bookId] at [chapter]: the nearest earlier chapter
  /// of the same book, or the last available chapter of the nearest
  /// earlier book. Null only at the very beginning — the greyed extreme.
  (String, int)? previous(String bookId, int chapter) =>
      _walk(bookId, chapter, -1);

  /// The chapter after [bookId] at [chapter]: the nearest later chapter of
  /// the same book, or the first available chapter of the nearest later
  /// book. Null only at the very end.
  (String, int)? next(String bookId, int chapter) => _walk(bookId, chapter, 1);

  (String, int)? _walk(String bookId, int chapter, int direction) {
    final index = books.indexWhere((book) => book.id == bookId);
    if (index == -1) return null;
    // Walk inside the book first: the nearest chapter in the direction.
    int? nearest;
    for (final candidate in chapters(bookId)) {
      if (direction < 0 && candidate < chapter) {
        nearest = candidate;
      } else if (direction > 0 && candidate > chapter) {
        nearest = candidate;
        break;
      }
    }
    if (nearest != null) return (bookId, nearest);
    // Cross the book boundary into the nearest book that carries chapters.
    for (
      var neighbour = index + direction;
      neighbour >= 0 && neighbour < books.length;
      neighbour += direction
    ) {
      final chapters = chapterLists[books[neighbour].id];
      if (chapters == null || chapters.isEmpty) continue;
      return (
        books[neighbour].id,
        direction < 0 ? chapters.last : chapters.first,
      );
    }
    return null;
  }
}

/// Builds the [Bookshelf] of a translation: one pass over `books()` and
/// `chapters()` per book.
Future<Bookshelf> loadBookshelf(BibleDB db) async {
  final books = await db.books();
  final lists = <String, List<int>>{};
  for (final book in books) {
    lists[book.id] = await db.chapters(book.id);
  }
  return Bookshelf(books, lists);
}
