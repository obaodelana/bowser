import 'dart:io';

import 'package:bowser/data/drift/drift_bible_db.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqlite3/sqlite3.dart';

/// Seeds a canonical translation file with a known shape: two books the
/// language pack knows, one it does not, verses inserted out of order, and
/// a book whose chapter is missing. Exercises the real open path
/// (read-only connection, no migrations, background isolate).
Future<File> _seedTranslation(Directory dir) async {
  final file = File('${dir.path}/seed.sqlite');
  final db = sqlite3.open(file.path);
  db.execute(
    'CREATE TABLE books ('
    'book_id TEXT PRIMARY KEY, name TEXT NOT NULL, '
    'book_order INTEGER NOT NULL, usfm TEXT NOT NULL)',
  );
  db.execute(
    'CREATE TABLE verses ('
    'book_id TEXT NOT NULL, chapter INTEGER NOT NULL, '
    'verse INTEGER NOT NULL, body TEXT NOT NULL, '
    'PRIMARY KEY (book_id, chapter, verse))',
  );
  db.execute(
    'CREATE TABLE meta (meta_key TEXT PRIMARY KEY, meta_value TEXT NOT NULL)',
  );
  db.execute("INSERT INTO books VALUES ('gen', 'Genesis', 1, 'Gen')");
  db.execute("INSERT INTO books VALUES ('exod', 'Exodus', 2, 'Exod')");
  db.execute("INSERT INTO books VALUES ('xyz', 'Xyz', 3, 'Xyz')");
  // Out of order on purpose: reads must sort.
  db.execute("INSERT INTO verses VALUES ('gen', 1, 2, 'Second verse.')");
  db.execute(
    "INSERT INTO verses VALUES ('gen', 1, 1, 'In the beginning, seeded.')",
  );
  db.execute("INSERT INTO verses VALUES ('exod', 1, 1, 'Exodus opening.')");
  db.execute("INSERT INTO verses VALUES ('xyz', 1, 1, 'Never surfaced.')");
  db.execute("INSERT INTO meta (meta_key, meta_value) VALUES ('id', 'seed')");
  db.execute(
    "INSERT INTO meta (meta_key, meta_value) VALUES ('title', 'Seed translation')",
  );
  db.close();
  return file;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Directory tempDir;
  late File seedFile;

  setUpAll(() async {
    tempDir = await Directory.systemTemp.createTemp('bowser-test');
    seedFile = await _seedTranslation(tempDir);
  });

  tearDownAll(() => tempDir.delete(recursive: true));

  test(
    'books pass through in file order, named by the language pack',
    () async {
      final db = await DriftBibleDB.open(seedFile.path);
      addTearDown(db.close);
      final books = await db.books();
      // Every book the file carries surfaces — even ones the pack does not
      // know ('xyz'), which fall back to the file's own row.
      expect(books.map((book) => book.id), ['gen', 'exod', 'xyz']);
      expect(books.first.name, 'Genesis', reason: 'pack name wins');
      expect(books.first.abbreviations, contains('ge'));
      expect(
        books.last.name,
        'Xyz',
        reason: 'unknown code keeps the file name',
      );
      expect(books.last.abbreviations, [
        'xyz',
      ], reason: 'unknown codes stay findable by their code');
    },
  );

  test('chapter bounds answer per book, empty for the unknown', () async {
    final db = await DriftBibleDB.open(seedFile.path);
    addTearDown(db.close);
    expect(await db.chapters('gen'), [1]);
    expect(await db.chapters('exod'), [1]);
    expect(await db.chapters('rev'), isEmpty, reason: 'unknown book');
  });

  test('verses ascend regardless of insertion order', () async {
    final db = await DriftBibleDB.open(seedFile.path);
    addTearDown(db.close);
    expect(await db.verses('gen', 1), [1, 2]);
    expect(
      await db.verses('gen', 2),
      isEmpty,
      reason: 'known book, chapter the file does not carry',
    );
    expect(await db.verses('narnia', 1), isEmpty, reason: 'unknown book');
  });

  test('verse text is keyed by verse number', () async {
    final db = await DriftBibleDB.open(seedFile.path);
    addTearDown(db.close);
    expect(await db.verseText('gen', 1), {
      1: 'In the beginning, seeded.',
      2: 'Second verse.',
    });
    expect(await db.verseText('gen', 2), isEmpty);
  });

  test('meta is self-describing', () async {
    final db = await DriftBibleDB.open(seedFile.path);
    addTearDown(db.close);
    final meta = await db.meta();
    expect(meta['id'], 'seed');
    expect(meta['title'], 'Seed translation');
  });

  test(
    'the published KJV file conforms',
    () async {
      final file = File('assets/translations/kjv.sqlite');
      final db = await DriftBibleDB.open(file.path);
      addTearDown(db.close);
      final books = await db.books();
      // The source is 'KJV + Apocrypha' — all 81 books pass through.
      expect(books, hasLength(81));
      expect(books.first.id, 'gen');
      expect(books.first.name, 'Genesis');
      expect(books.last.id, 'prman');
      expect((await db.chapters('gen')), hasLength(50));
      // Original versification: Malachi ends at chapter 3.
      expect(await db.chapters('mal'), [1, 2, 3]);
      expect((await db.verses('john', 1)).last, 51);
      // Apocrypha books carry real text.
      expect(
        (await db.verseText('tob', 1)),
        isNotEmpty,
        reason: 'the 81-book file ships deuterocanonical text',
      );
      expect(
        (await db.verseText('gen', 1))[1],
        'In the beginning God created the heaven and the earth.',
      );
      final meta = await db.meta();
      expect(meta['id'], 'kjv');
      expect(meta['language'], 'eng');
    },
    skip: !File('assets/translations/kjv.sqlite').existsSync()
        ? 'run: dart run tool/publish_translation.dart --source <kjv.sqlite> --id kjv'
        : null,
  );

  test(
    'the published ASV file carries its own text',
    () async {
      final file = File('assets/translations/asv.sqlite');
      final db = await DriftBibleDB.open(file.path);
      addTearDown(db.close);
      expect(
        (await db.verseText('gen', 1))[1],
        'In the beginning God created the heavens and the earth.',
      );
      expect((await db.chapters('ps')), hasLength(150));
      expect(await db.books(), hasLength(66), reason: 'no apocrypha in ASV');
    },
    skip: !File('assets/translations/asv.sqlite').existsSync()
        ? 'run: dart run tool/publish_translation.dart --source <asv.sqlite> --id asv'
        : null,
  );
}
