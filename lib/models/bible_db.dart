import 'passage.dart';

/// A book of the Bible with its retrieval-agnostic metadata.
///
/// A value object served by `BibleDB`. Ids are the source files' own book
/// codes, lowercased ('gen', '1sam', 'tob') — the same string the
/// translation databases key their verses by, so an anchor resolves in
/// every translation that carries the book.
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
/// fake (`FakeBibleDB`) and the library layer (`LibraryBibleDB`).
///
/// The interface is asynchronous: implementations answer from a database,
/// and even in-memory fakes answer immediately-resolving futures.
///
/// Missing content is not an error: [verseRows] returns an empty list for
/// chapters that are known but not loaded, and callers answer with the
/// honest placeholder page.
abstract interface class BibleDB {
  /// All books, in canonical order.
  Future<List<Book>> books();

  /// Chapter numbers available in [bookId], ascending. Empty for a book this
  /// database does not know.
  Future<List<int>> chapters(String bookId);

  /// Verse numbers available in a chapter, ascending. Empty when the book or
  /// the chapter is unknown to this database.
  Future<List<int>> verses(String bookId, int chapter);

  /// The chapter's verse rows, in order. Each row carries one text spanning
  /// verses [Passage.start]..[Passage.end] — usually a single verse, but a
  /// translation may align one text to a span, which the UI labels '1–2'.
  /// There is no per-verse duplication: a span is one row. Empty when the
  /// chapter is not loaded.
  Future<List<Passage>> verseRows(String bookId, int chapter);

  /// The translation's self-describing metadata straight from its file or
  /// mock: id, title, language, versification, license, build date.
  Future<Map<String, String>> meta();
}
