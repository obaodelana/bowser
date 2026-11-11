import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';

import '../../models/bible_db.dart';
import '../../models/passage.dart';
import '../book_names.dart';
import '../book_pack.dart';
import 'translation_database.dart';

/// The native arm of the real [BibleDB]: a published translation file in
/// the canonical schema, opened read-only in a background isolate. The file
/// proves which books it carries (any canon — apocrypha included) and their
/// order; display names and search abbreviations come from the language
/// pack matching the file's own `meta.language`, falling back to whatever
/// the file stores.
///
/// This file imports `dart:ffi`-backed SQLite and is only compiled where
/// `dart:library.io` exists — import `drift_bible_db.dart` (the platform
/// gateway), never this file directly. Web builds get the stub instead and
/// answer the in-memory fake at the provider level.
///
/// Missing content is not an error: unknown books and chapters answer
/// honestly empty and callers show the placeholder page.
final class DriftBibleDB implements BibleDB {
  DriftBibleDB._(this._db);

  final TranslationDatabase _db;

  Future<BookNames>? _names;

  /// Opens a published translation file. Read-only at the connection level:
  /// translation files are published artifacts, never written by the app.
  /// Migrations are disabled — a schema change is a republish, not an
  /// on-device migration.
  static Future<DriftBibleDB> open(String path) => _open(
    TranslationDatabase(
      NativeDatabase.createInBackground(
        File(path),
        enableMigrations: false,
        // Enforce read-only at the connection level.
        setup: (db) => db.execute('PRAGMA query_only = 1'),
      ),
    ),
  );

  /// An in-memory instance over a [QueryExecutor] — tests seed one with
  /// rows in the canonical schema.
  static Future<DriftBibleDB> openExecutor(QueryExecutor executor) =>
      _open(TranslationDatabase(executor));

  static Future<DriftBibleDB> _open(TranslationDatabase db) async {
    final bibleDb = DriftBibleDB._(db);
    // Touch the books table now: a corrupt or foreign file fails at open,
    // where the registry can report it, not on the first chapter read.
    await db.select(db.books).get();
    return bibleDb;
  }

  Future<void> close() => _db.close();

  /// The file's self-describing metadata (id, title, license, …), read by
  /// the translation registry for display and versioning, and by the page
  /// store for attribution.
  @override
  Future<Map<String, String>> meta() async {
    final rows = await _db.select(_db.meta).get();
    return {for (final row in rows) row.metaKey: row.metaValue};
  }

  /// The language pack for the file's own language, loaded once.
  Future<BookNames> _namesForFile() => _names ??= meta().then((meta) {
    final language = meta['language'];
    return loadBookPack(
      language == null || language.isEmpty ? 'eng' : language,
    );
  });

  @override
  Future<List<Book>> books() async {
    final names = await _namesForFile();
    final rows = await (_db.select(
      _db.books,
    )..orderBy([(tbl) => OrderingTerm.asc(tbl.bookOrder)])).get();
    return [
      for (final row in rows)
        Book(
          id: row.bookId,
          name: names.nameFor(row.bookId, fallback: row.name),
          abbreviations: names.abbreviationsFor(
            row.bookId,
            fallback: [row.bookId],
          ),
        ),
    ];
  }

  @override
  Future<List<int>> chapters(String bookId) async {
    final query = _db.selectOnly(_db.verses)
      ..addColumns([_db.verses.chapter])
      ..where(_db.verses.bookId.equals(bookId))
      ..groupBy([_db.verses.chapter])
      ..orderBy([OrderingTerm.asc(_db.verses.chapter)]);
    final rows = await query.get();
    return [for (final row in rows) row.read(_db.verses.chapter)!];
  }

  @override
  Future<List<int>> verses(String bookId, int chapter) async {
    final rows = await _chapterRows(bookId, chapter);
    // The flat numbers the search needs: spans contribute every verse they
    // cover. This is the only place rows expand — text never duplicates.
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
    final rows = await _chapterRows(bookId, chapter);
    // One row is one passage: a span carries its text once and the UI
    // labels it '1–2'. No per-verse duplication.
    return [
      for (final row in rows)
        Passage(start: row.verseStart, end: row.verseEnd, text: row.body),
    ];
  }

  Future<List<VerseRow>> _chapterRows(String bookId, int chapter) =>
      (_db.select(_db.verses)
            ..where(
              (tbl) => tbl.bookId.equals(bookId) & tbl.chapter.equals(chapter),
            )
            ..orderBy([(tbl) => OrderingTerm.asc(tbl.verseStart)]))
          .get();
}
