import '../models/bible_db.dart';
import '../models/passage.dart';
import 'book_names.dart';
import 'book_pack.dart';
import 'translation_library.dart';

import 'package:drift/drift.dart';

/// A [BibleDB] for one translation: the shared library, read through
/// generated queries.
final class TranslationBibleDB implements BibleDB {
  TranslationBibleDB(this._db, this.resourceId);

  final TranslationLibrary _db;
  final String resourceId;

  Future<BookNames>? _names;

  @override
  Future<List<Book>> books() async {
    final names = await _namesForTranslation();
    final rows =
        await (_db.select(_db.books)
              ..where((b) => b.translationId.equals(resourceId))
              ..orderBy([(b) => OrderingTerm(expression: b.bookOrder)]))
            .get();
    return [
      for (final row in rows)
        Book(
          id: row.bookId,
          name: names.nameFor(row.bookId, fallback: row.name),
          abbreviations: names.abbreviationsFor(
            row.bookId,
            fallback: [row.usfm],
          ),
        ),
    ];
  }

  Future<BookNames> _namesForTranslation() async {
    final language = (await (_db.select(
      _db.translations,
    )..where((t) => t.translationId.equals(resourceId))).getSingle()).language;
    return _names ??= loadBookPack(language.isEmpty ? 'eng' : language);
  }

  @override
  Future<List<int>> chapters(String bookId) async {
    final rows =
        await (_db.selectOnly(_db.verses)
              ..addColumns([_db.verses.chapter])
              ..where(
                _db.verses.translationId.equals(resourceId) &
                    _db.verses.bookId.equals(bookId),
              )
              ..groupBy([_db.verses.chapter])
              ..orderBy([OrderingTerm(expression: _db.verses.chapter)]))
            .map((row) => row.read(_db.verses.chapter)!)
            .get();
    return rows;
  }

  @override
  Future<List<int>> verses(String bookId, int chapter) async {
    final rows =
        await (_db.select(_db.verses)
              ..where(
                (v) =>
                    v.translationId.equals(resourceId) &
                    v.bookId.equals(bookId) &
                    v.chapter.equals(chapter),
              )
              ..orderBy([(v) => OrderingTerm(expression: v.verseStart)]))
            .get();
    final numbers = <int>{};
    for (final row in rows) {
      for (var verse = row.verseStart; verse <= row.verseEnd; verse++) {
        numbers.add(verse);
      }
    }
    return numbers.toList()..sort();
  }

  @override
  Future<List<Passage>> verseRows(String bookId, int chapter) async {
    final rows =
        await (_db.select(_db.verses)
              ..where(
                (v) =>
                    v.translationId.equals(resourceId) &
                    v.bookId.equals(bookId) &
                    v.chapter.equals(chapter),
              )
              ..orderBy([(v) => OrderingTerm(expression: v.verseStart)]))
            .get();
    return [
      for (final row in rows)
        Passage(
          start: row.verseStart,
          end: row.verseEnd,
          text: row.body,
          heading: row.heading.isEmpty ? null : row.heading,
        ),
    ];
  }

  @override
  Future<Map<String, String>> meta() async {
    final row = await (_db.select(
      _db.translations,
    )..where((t) => t.translationId.equals(resourceId))).getSingle();
    return {
      'id': row.translationId,
      'title': row.title,
      'language': row.language,
      'versification': row.versification,
      'license': row.license,
      'build_date': row.buildDate,
      'content_sha256': row.contentSha256,
      'verse_count': '${row.verseCount}',
      'file_sha256': row.fileSha256,
    };
  }
}
