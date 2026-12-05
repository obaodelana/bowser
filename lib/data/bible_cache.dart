import '../models/bible_db.dart';
import '../models/passage.dart';
import 'lru_cache.dart';

/// The app's content cache: one budget for every translation installed.
///
/// The reader's memory appetite is one number, not one per translation
/// they install, so the chapter text lives in a single weighted LRU
/// across every translation — keyed by (translation, book, chapter). The
/// small answers (a book's chapters, a chapter's verse numbers) are
/// cached as bounded lists; everything answers through [putIfAbsent] so
/// concurrent calls coalesce into one query and a failing read is evicted.
final class BibleCache {
  BibleCache({this.textBudget = defaultTextBudget})
    : _rows = LruFutureCache(512, weigh: _textWeight, weightBudget: textBudget);

  /// How much scripture text the app holds at once, in characters. The
  /// whole KJV is roughly 4.8 million characters, so this keeps about a
  /// Bible and a half in memory — whatever mix of translations is open.
  static const defaultTextBudget = 8 * 1024 * 1024;

  final int textBudget;

  // One entry per book of each translation installed; a list of integers.
  final _chapters = LruFutureCache<(String, String), List<int>>(4096);

  // One entry per chapter of each translation installed.
  final _verses = LruFutureCache<(String, String, int), List<int>>(4096);

  // Books and metadata: one per translation, rarely re-read. The cap is
  // generous on purpose — one map entry per book per translation — but
  // failure is still evicted so the next call retries.
  final _books = LruFutureCache<String, List<Book>>(512);
  final _meta = LruFutureCache<String, Map<String, String>>(512);

  // The one heavy answer — the text — weighed against [textBudget].
  final LruFutureCache<(String, String, int), List<Passage>> _rows;

  /// The weight of a chapter's text: its characters plus a little per row.
  static int _textWeight(List<Passage> rows) {
    var total = 0;
    for (final row in rows) {
      total += row.text.length + 32;
    }
    return total;
  }

  /// The book list, memoized per translation — they don't change.
  Future<List<Book>> books(
    String translationId,
    Future<List<Book>> Function() read,
  ) => _books.putIfAbsent(translationId, () => read().then(List.unmodifiable));

  Future<Map<String, String>> meta(
    String translationId,
    Future<Map<String, String>> Function() read,
  ) => _meta.putIfAbsent(translationId, () => read().then(Map.unmodifiable));

  Future<List<int>> chapters(
    String translationId,
    String bookId,
    Future<List<int>> Function() read,
  ) => _chapters.putIfAbsent((
    translationId,
    bookId,
  ), () => read().then(List.unmodifiable));

  Future<List<int>> verses(
    String translationId,
    String bookId,
    int chapter,
    Future<List<int>> Function() read,
  ) => _verses.putIfAbsent((
    translationId,
    bookId,
    chapter,
  ), () => read().then(List.unmodifiable));

  Future<List<Passage>> rows(
    String translationId,
    String bookId,
    int chapter,
    Future<List<Passage>> Function() read,
  ) => _rows.putIfAbsent((
    translationId,
    bookId,
    chapter,
  ), () => read().then(List.unmodifiable));
}

/// A [BibleDB] for one [resourceId] answered through the app's
/// [BibleCache]: the cached value or the underlying read, whichever comes
/// first. The cache is the shared budget — one set of entries per
/// translation installed, weighed against one app-wide limit — so the
/// view exists only to bind a translation's reader to it.
final class CachedBibleDB implements BibleDB {
  CachedBibleDB(this._db, {required this.resourceId, required this.cache});

  final BibleDB _db;
  final String resourceId;
  final BibleCache cache;

  @override
  Future<List<Book>> books() => cache.books(resourceId, _db.books);

  @override
  Future<Map<String, String>> meta() => cache.meta(resourceId, _db.meta);

  @override
  Future<List<int>> chapters(String bookId) =>
      cache.chapters(resourceId, bookId, () => _db.chapters(bookId));

  @override
  Future<List<int>> verses(String bookId, int chapter) => cache.verses(
    resourceId,
    bookId,
    chapter,
    () => _db.verses(bookId, chapter),
  );

  @override
  Future<List<Passage>> verseRows(String bookId, int chapter) => cache.rows(
    resourceId,
    bookId,
    chapter,
    () => _db.verseRows(bookId, chapter),
  );
}
