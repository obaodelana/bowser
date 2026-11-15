import '../models/bible_db.dart';
import '../models/passage.dart';
import 'lru_cache.dart';

/// A [BibleDB] decorator that keeps the wrapped database's answers in
/// memory, so repeat reads never re-query it. Translation files are
/// read-only published artifacts — every answer here is immutable per file,
/// so entries never go stale; the cache simply dies with the database
/// instance it wraps (the provider closes the wrapped db on dispose).
///
/// Chapter reads are bounded [LruFutureCache]s keyed by chapter; books and
/// meta are memoized without bound (they are tiny and one per file). Read
/// *futures* are cached, not values: concurrent identical calls coalesce
/// into one query, and a failing read is evicted so a later call retries
/// the database.
///
/// Cached lists are handed out unmodifiable — one instance is shared with
/// every caller for the life of the session.
///
/// `verses` is deliberately not derived from the cached `verseRows`: the
/// contract permits a chapter with verse bounds but no loaded text, and an
/// implementation may answer bounds where rows are empty.
final class CachedBibleDB implements BibleDB {
  CachedBibleDB(this._db)
    : _chapters = LruFutureCache(80), // any canon's book count
      _verses = LruFutureCache(64),
      _verseRows = LruFutureCache(64);

  final BibleDB _db;

  /// books() and meta() answer once per file, forever.
  Future<List<Book>>? _books;
  Future<Map<String, String>>? _meta;

  final LruFutureCache<String, List<int>> _chapters;
  final LruFutureCache<(String, int), List<int>> _verses;
  final LruFutureCache<(String, int), List<Passage>> _verseRows;

  @override
  Future<List<Book>> books() => _books ??= _db.books().then(List.unmodifiable);

  @override
  Future<Map<String, String>> meta() =>
      _meta ??= _db.meta().then(Map.unmodifiable);

  @override
  Future<List<int>> chapters(String bookId) => _chapters.putIfAbsent(
    bookId,
    () => _db.chapters(bookId).then(List.unmodifiable),
  );

  @override
  Future<List<int>> verses(String bookId, int chapter) => _verses.putIfAbsent((
    bookId,
    chapter,
  ), () => _db.verses(bookId, chapter).then(List.unmodifiable));

  @override
  Future<List<Passage>> verseRows(String bookId, int chapter) =>
      _verseRows.putIfAbsent((
        bookId,
        chapter,
      ), () => _db.verseRows(bookId, chapter).then(List.unmodifiable));
}
