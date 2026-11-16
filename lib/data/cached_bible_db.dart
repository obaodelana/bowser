import 'dart:async';

import '../models/bible_db.dart';
import '../models/passage.dart';
import 'lru_cache.dart';

/// A [BibleDB] decorator that keeps the wrapped database's answers in
/// memory, so repeat reads never re-query it. Translation files are
/// read-only published artifacts — every answer here is immutable per file,
/// so entries never go stale; the cache simply dies with the database
/// instance it wraps (the provider closes the wrapped db on dispose).
///
/// **One cache per translation, shared by every study space.** A chapter
/// read in one space serves every other space: the text is a property of
/// the file, not of the workspace, so a new space is served from memory
/// like any other. Scoping this per space would open the same file many
/// times over and read the same chapters again — the opposite of
/// efficient.
///
/// Two kinds of answer, two kinds of bound:
///
/// - The *small* lists — a book's chapters, a chapter's verse numbers —
///   are memoized without bound. They are a few hundred bytes each, one
///   per book or chapter in the file, and bounding them only bought
///   repeated queries: stepping across a book boundary or asking for a
///   chapter's verse count asked again for what was already in hand.
/// - The *text* — a chapter's rows — is the one heavy answer, and it is
///   bounded by [textBudget] rather than by a flat count, so long
///   chapters cannot crowd the short ones out.
///
/// Read *futures* are cached, not values: concurrent identical calls
/// coalesce into one query, and a failing read is evicted so a later call
/// retries the database.
///
/// Cached lists are handed out unmodifiable — one instance is shared with
/// every caller for the life of the session.
///
/// `verses` is deliberately not derived from the cached `verseRows`: the
/// contract permits a chapter with verse bounds but no loaded text, and an
/// implementation may answer bounds where rows are empty.
final class CachedBibleDB implements BibleDB {
  CachedBibleDB(this._db, {this.textBudget = defaultTextBudget})
    : _verseRows = LruFutureCache(
        512,
        weigh: _chapterWeight,
        weightBudget: textBudget,
      );

  /// How much chapter text the cache holds, in characters. The whole KJV
  /// runs to roughly 4.5 million characters, so this keeps a full Bible in
  /// memory per translation — and no more.
  static const defaultTextBudget = 4 * 1024 * 1024;

  final BibleDB _db;

  /// The budget for cached chapter text, in characters.
  final int textBudget;

  /// books() and meta() answer once per file, forever.
  Future<List<Book>>? _books;
  Future<Map<String, String>>? _meta;

  /// A book's chapters and a chapter's verses: small lists, memoized
  /// without bound.
  final Map<String, Future<List<int>>> _chapters = {};
  final Map<(String, int), Future<List<int>>> _verses = {};

  /// The chapter text: the one heavy cache, bounded by [textBudget].
  final LruFutureCache<(String, int), List<Passage>> _verseRows;

  /// The weight of a chapter's rows: its text, plus a little for the rows
  /// themselves.
  static int _chapterWeight(List<Passage> rows) {
    var total = 0;
    for (final row in rows) {
      total += row.text.length + 32;
    }
    return total;
  }

  @override
  Future<List<Book>> books() => _books ??= _db.books().then(List.unmodifiable);

  @override
  Future<Map<String, String>> meta() =>
      _meta ??= _db.meta().then(Map.unmodifiable);

  @override
  Future<List<int>> chapters(String bookId) =>
      _memoize(_chapters, bookId, () => _db.chapters(bookId));

  @override
  Future<List<int>> verses(String bookId, int chapter) =>
      _memoize(_verses, (bookId, chapter), () => _db.verses(bookId, chapter));

  @override
  Future<List<Passage>> verseRows(String bookId, int chapter) =>
      _verseRows.putIfAbsent((
        bookId,
        chapter,
      ), () => _db.verseRows(bookId, chapter).then(List.unmodifiable));

  /// Memoizes a small list per key without bound. A failed read is dropped,
  /// so the next call retries the database.
  Future<List<T>> _memoize<K, T>(
    Map<K, Future<List<T>>> cache,
    K key,
    Future<List<T>> Function() read,
  ) {
    final cached = cache[key];
    if (cached != null) return cached;
    final future = read().then((value) => List<T>.unmodifiable(value));
    cache[key] = future;
    unawaited(
      future.then<void>(
        (_) {},
        onError: (Object _, StackTrace _) {
          if (identical(cache[key], future)) cache.remove(key);
        },
      ),
    );
    return future;
  }
}
