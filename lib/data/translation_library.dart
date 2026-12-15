import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:sqlite3/sqlite3.dart' as sqlite3;

part 'translation_library.g.dart';

/// The library's canonical tables. The file holds every installed
/// translation; each merge replaces one translation's rows atomically.
///
/// Sources keep the per-translation artifact shape (books/verses/meta);
/// this file is what the app reads, and it never contains half-built
/// translations — every merge is all-or-nothing for one translation.

@DataClassName('TranslationRow')
class Translations extends Table {
  TextColumn get translationId => text()();
  TextColumn get title => text()();
  TextColumn get language => text()();
  TextColumn get versification => text()();
  TextColumn get license => text()();
  TextColumn get buildDate => text().withDefault(const Constant(''))();
  TextColumn get contentSha256 => text()();
  IntColumn get verseCount => integer()();
  TextColumn get fileSha256 => text()();

  @override
  Set<Column> get primaryKey => {translationId};
}

@DataClassName('BookRow')
class Books extends Table {
  TextColumn get translationId => text()();
  TextColumn get bookId => text()();
  TextColumn get name => text()();
  IntColumn get bookOrder => integer().named('book_order')();
  TextColumn get usfm => text()();

  @override
  Set<Column> get primaryKey => {translationId, bookId};
}

@DataClassName('VerseRow')
class Verses extends Table {
  TextColumn get translationId => text()();
  TextColumn get bookId => text()();
  IntColumn get chapter => integer()();
  IntColumn get verseStart => integer().named('verse_start')();
  IntColumn get verseEnd => integer().named('verse_end')();
  TextColumn get body => text()();
  TextColumn get heading => text().withDefault(const Constant(''))();

  @override
  Set<Column> get primaryKey => {translationId, bookId, chapter, verseStart};
}

/// The app-owned scripture library.
@DriftDatabase(tables: [Translations, Books, Verses])
final class TranslationLibrary extends _$TranslationLibrary {
  TranslationLibrary(File file) : super(_open(file));

  static NativeDatabase _open(File file) {
    file.parent.createSync(recursive: true);
    if (!file.existsSync()) file.createSync();
    return NativeDatabase(file);
  }

  @override
  int get schemaVersion => 5;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (Migrator m) => m.createAll(),
    onUpgrade: (Migrator m, int from, int to) async {
      if (from < 5) {
        await m.addColumn(verses, verses.heading);
      }
    },
  );
}

/// Open or create the library at [path] and merge [sources] in.
Future<TranslationLibrary> openMergedLibrary(
  String path,
  List<String> sources,
) async {
  final db = TranslationLibrary(File(path));
  for (final source in sources) {
    await mergeSource(db, source);
  }
  return db;
}

/// Merge one source translation into the library. False when the file is
/// not a canonical translation or the source's own sha matches what is
/// already installed.
Future<bool> mergeSource(TranslationLibrary db, String sourcePath) async {
  late final sqlite3.Database src;
  try {
    src = sqlite3.sqlite3.open(sourcePath, mode: sqlite3.OpenMode.readOnly);
  } on Object {
    return false;
  }
  try {
    final meta = {
      for (final row in src.select('SELECT meta_key, meta_value FROM meta'))
        row['meta_key'] as String: row['meta_value'] as String,
    };
    final id = meta['id'];
    if (id == null || id.isEmpty) return false;
    final contentSha = meta['content_sha256'] ?? '';
    final installed = await (db.select(
      db.translations,
    )..where((t) => t.translationId.equals(id))).getSingleOrNull();
    if (installed != null && installed.contentSha256 == contentSha) {
      return true;
    }
    final title = meta['title'] ?? id;
    final language = meta['language'] ?? '';
    final versification = meta['versification'] ?? '';
    final license = meta['license'] ?? '';
    final buildDate = meta['build_date'] ?? '';
    final verseCount =
        src.select('SELECT COUNT(*) AS n FROM verses').first['n'] as int;
    await db.transaction(() async {
      await (db.delete(
        db.verses,
      )..where((v) => v.translationId.equals(id))).go();
      await (db.delete(
        db.books,
      )..where((b) => b.translationId.equals(id))).go();
      await (db.delete(
        db.translations,
      )..where((t) => t.translationId.equals(id))).go();
      await db
          .into(db.translations)
          .insert(
            TranslationsCompanion.insert(
              translationId: id,
              title: title,
              language: language,
              versification: versification,
              license: license,
              buildDate: Value(buildDate),
              contentSha256: contentSha,
              verseCount: verseCount,
              fileSha256: _fileSha(sourcePath),
            ),
          );
      await db.books.insertAll([
        for (final b in src.select('SELECT * FROM books'))
          BooksCompanion.insert(
            translationId: id,
            bookId: b['book_id'] as String,
            name: b['name'] as String,
            bookOrder: b['book_order'] as int,
            usfm: b['usfm'] as String,
          ),
      ]);
      final hasHeading = src
          .select('PRAGMA table_info(verses)')
          .any((row) => row['name'] == 'heading');
      final heading = hasHeading ? 'heading' : "'' AS heading";
      await db.verses.insertAll([
        for (final v in src.select(
          'SELECT book_id, chapter, verse_start, verse_end, body, $heading '
          'FROM verses',
        ))
          VersesCompanion.insert(
            translationId: id,
            bookId: v['book_id'] as String,
            chapter: v['chapter'] as int,
            verseStart: v['verse_start'] as int,
            verseEnd: v['verse_end'] as int,
            body: v['body'] as String,
            heading: Value(v['heading'] as String? ?? ''),
          ),
      ]);
    });
    return true;
  } on Object catch (error) {
    stderr.writeln('Merge failed for $sourcePath: $error');
    return false;
  } finally {
    src.close();
  }
}

String _fileSha(String path) =>
    sha256.convert(File(path).readAsBytesSync()).toString();
