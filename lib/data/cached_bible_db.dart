import '../models/bible_db.dart';
import '../models/passage.dart';
import 'bible_cache.dart';

/// A [BibleDB] answered from the app's content cache: the cached value or
/// the underlying read, whichever is sooner. The cache is the shared
/// budget — one set of entries per translation installed, weighed against
/// one app-wide limit.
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
