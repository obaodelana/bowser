/// A book of the Bible with its retrieval-agnostic metadata.
///
/// A value object served by `BibleDB`. Ids match the content anchors
/// (`Location.bookId`), so 'genesis' and '1samuel' rather than USFM codes.
final class Book {
  const Book({
    required this.id,
    required this.name,
    required this.abbreviations,
  });

  final String id;
  final String name;

  /// Alternative spellings resolving to this book, lowercase alphanumeric.
  /// The book's full name in its normalized form is always implied and need
  /// not be repeated here.
  final List<String> abbreviations;
}

/// The Bible retrieval seam: books, their chapter and verse bounds, and the
/// chapter text. A real database helper implements this; the preview ships a
/// fake (`FakeBibleDB`).
///
/// Missing content is not an error: [verseText] returns an empty map for
/// chapters that are known but not loaded, and callers answer with the
/// honest placeholder page.
abstract interface class BibleDB {
  /// All books, in canonical order.
  List<Book> books();

  /// Chapter numbers available in [bookId], ascending. Empty for a book this
  /// database does not know.
  List<int> chapters(String bookId);

  /// Verse numbers available in a chapter, ascending. Empty when the book or
  /// the chapter is unknown to this database.
  List<int> verses(String bookId, int chapter);

  /// The chapter's verse text, keyed by verse number. Empty when the chapter
  /// is not loaded.
  Map<int, String> verseText(String bookId, int chapter);
}
