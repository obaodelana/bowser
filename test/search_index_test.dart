import 'dart:io';

import 'package:bowser/data/search/search_index_io.dart';
import 'package:bowser/models/search_index.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqlite3/sqlite3.dart';

/// The io arm over real temp files: a canonical published translation is
/// built with raw sqlite3, indexed, searched, replaced, removed, and
/// recovered from corruption — the plan's data-layer milestone tests.
void main() {
  late Directory temp;
  late String indexPath;

  setUp(() {
    temp = Directory.systemTemp.createTempSync('bowser_search');
    indexPath = '${temp.path}/search.sqlite';
  });

  tearDown(() {
    if (temp.existsSync()) temp.deleteSync(recursive: true);
  });

  /// A minimal canonical published translation in the app schema. When
  /// [lightText] differs the content stamp should too — reconciliation
  /// keys on it.
  String publish(String id, {String? wordOverride}) {
    final path = '${temp.path}/$id.sqlite';
    final existing = File(path);
    if (existing.existsSync()) existing.deleteSync();
    final db = sqlite3.open(path);
    db
      ..execute('''
        CREATE TABLE books (
          book_id TEXT PRIMARY KEY, name TEXT NOT NULL,
          book_order INTEGER NOT NULL, usfm TEXT NOT NULL)
      ''')
      ..execute("INSERT INTO books VALUES ('gen', 'Genesis', 1, 'Gen')")
      ..execute('''
        CREATE TABLE verses (
          book_id TEXT NOT NULL, chapter INTEGER NOT NULL,
          verse_start INTEGER NOT NULL, verse_end INTEGER NOT NULL,
          body TEXT NOT NULL,
          PRIMARY KEY (book_id, chapter, verse_start))
      ''')
      ..execute(
        "INSERT INTO verses VALUES "
        "('gen', 1, 1, 1, 'In the beginning God created the heaven.')",
      )
      ..execute(
        "INSERT INTO verses VALUES "
        "('gen', 1, 2, 2, 'And the earth was without form, and void.')",
      )
      // One span row: verses 3–4 carry a single text.
      ..execute(
        "INSERT INTO verses VALUES "
        "('gen', 1, 3, 4, 'And God said, Let there be light: and there was light.')",
      );
    if (wordOverride case final word?) {
      db.execute("INSERT INTO verses VALUES ('gen', 1, 5, 5, ?)", [
        'The $word gathered together unto one place.',
      ]);
    }
    db
      ..execute(
        'CREATE TABLE meta (meta_key TEXT PRIMARY KEY, meta_value TEXT NOT NULL)',
      )
      ..execute("INSERT INTO meta VALUES ('id', '$id')")
      ..close();
    return path;
  }

  /// A richer translation for the ranking and normalization tests: [books]
  /// places book ids in canonical order (deliberately not alphabetical),
  /// [verses] adds rows `(bookId, chapter, start, end, text)`.
  String publishBooks(
    String id, {
    Map<String, int> books = const {'gen': 1},
    List<(String, int, int, int, String)> verses = const [],
  }) {
    final path = '${temp.path}/$id.sqlite';
    final existing = File(path);
    if (existing.existsSync()) existing.deleteSync();
    final db = sqlite3.open(path);
    db
      ..execute('''
        CREATE TABLE books (
          book_id TEXT PRIMARY KEY, name TEXT NOT NULL,
          book_order INTEGER NOT NULL, usfm TEXT NOT NULL)
      ''')
      ..execute('''
        CREATE TABLE verses (
          book_id TEXT NOT NULL, chapter INTEGER NOT NULL,
          verse_start INTEGER NOT NULL, verse_end INTEGER NOT NULL,
          body TEXT NOT NULL,
          PRIMARY KEY (book_id, chapter, verse_start))
      ''');
    for (final MapEntry(:key, :value) in books.entries) {
      db.execute("INSERT INTO books VALUES (?, ?, ?, 'X')", [key, key, value]);
    }
    for (final (bookId, chapter, start, end, text) in verses) {
      db.execute('INSERT INTO verses VALUES (?, ?, ?, ?, ?)', [
        bookId,
        chapter,
        start,
        end,
        text,
      ]);
    }
    db
      ..execute(
        'CREATE TABLE meta (meta_key TEXT PRIMARY KEY, meta_value TEXT NOT NULL)',
      )
      ..execute("INSERT INTO meta VALUES ('id', '$id')")
      ..close();
    return path;
  }

  Future<SearchIndexImpl?> open(
    List<({String id, String path, String sha, String language})> sources,
  ) => SearchIndexImpl.open(indexPath, [
    for (final source in sources)
      SourceTranslation(
        id: source.id,
        path: source.path,
        contentSha256: source.sha,
        language: source.language,
      ),
  ]);

  test('indexes a translation and answers keyword searches', () async {
    final kjv = publish('kjv');
    final index = await open([
      (id: 'kjv', path: kjv, sha: 'sha-1', language: 'eng'),
    ]);
    addTearDown(index!.close);

    final hits = await index.search('beginning', sourceId: 'kjv');
    expect(hits, hasLength(1));
    expect(hits.single.bookId, 'gen');
    expect(hits.single.chapter, 1);
    expect(hits.single.verseStart, 1);
    expect(hits.single.verseEnd, 1);

    // Porter earns morphology recall: 'creating' finds 'created'.
    expect(await index.search('creating', sourceId: 'kjv'), hasLength(1));

    // A span hit keeps its range intact: verses 3–4 answer as one row.
    final span = await index.search('there was light', sourceId: 'kjv');
    expect(span.single.verseStart, 3);
    expect(span.single.verseEnd, 4);

    // The final token completes by prefix, the type-ahead contract.
    expect(await index.search('beg', sourceId: 'kjv'), hasLength(1));

    // Scope: another translation answers nothing, even installed.
    expect(await index.search('beginning', sourceId: 'asv'), isEmpty);
    // And a query of digits alone is not verse text.
    expect(await index.search('23', sourceId: 'kjv'), isEmpty);
  });

  test('a stamp change replaces the documents', () async {
    final v1 = publish('kjv');
    final first = await open([
      (id: 'kjv', path: v1, sha: 'sha-1', language: 'eng'),
    ]);
    await first!.close();

    // Same id, new stamp, a new word in the file: reconciliation replaces.
    final v2 = publish('kjv', wordOverride: 'waters');
    final second = await open([
      (id: 'kjv', path: v2, sha: 'sha-2', language: 'eng'),
    ]);
    addTearDown(second!.close);
    expect(await second.indexedShas(), containsPair('kjv', 'sha-2'));
    expect(await second.search('waters', sourceId: 'kjv'), hasLength(1));
    // No stale rowids: the replaced set answers once.
    final hits = await second.search('beginning', sourceId: 'kjv');
    expect(hits, hasLength(1));
  });

  test('a source that is no longer installed is removed', () async {
    final kjv = publish('kjv');
    final asv = publish('asv', wordOverride: 'waters');
    final first = await open([
      (id: 'kjv', path: kjv, sha: 'sha-kjv', language: 'eng'),
      (id: 'asv', path: asv, sha: 'sha-asv', language: 'eng'),
    ]);
    final shas = await first!.indexedShas();
    expect(shas, containsPair('asv', 'sha-asv'));
    await first.close();

    final second = await open([
      (id: 'kjv', path: kjv, sha: 'sha-kjv', language: 'eng'),
    ]);
    addTearDown(second!.close);
    expect(await second.indexedShas(), {
      'kjv': 'sha-kjv',
    }, reason: 'the uninstalled translation dropped out of the index');
    expect(await second.search('waters', sourceId: 'asv'), isEmpty);
  });

  test('a corrupt file is deleted and rebuilt', () async {
    File(indexPath).writeAsBytesSync(List.filled(512, 7));
    final index = await open([
      (id: 'kjv', path: publish('kjv'), sha: 'sha-1', language: 'eng'),
    ]);
    addTearDown(index!.close);
    expect(await index.search('beginning', sourceId: 'kjv'), hasLength(1));
  });

  test('a non-English install flips the tokenizer and rebuilds', () async {
    final kjv = publish('kjv');
    final english = await open([
      (id: 'kjv', path: kjv, sha: 'sha-1', language: 'eng'),
    ]);
    await english!.close();

    // Adding a French translation changes the identity: never an English
    // stemmer for other languages (guide §3) — the index rebuilds on
    // plain unicode61 and reinstalls everything.
    final fra = publish('fra', wordOverride: 'eaux');
    final mixed = await open([
      (id: 'kjv', path: kjv, sha: 'sha-1', language: 'eng'),
      (id: 'fra', path: fra, sha: 'sha-fra', language: 'fra'),
    ]);
    addTearDown(mixed!.close);
    expect(
      await mixed.search('beginning', sourceId: 'kjv'),
      hasLength(1),
      reason: 'the rebuild reinstalls the unchanged source too',
    );
    expect(await mixed.search('eaux', sourceId: 'fra'), hasLength(1));

    // Back to all-English: the Porter identity returns.
    final back = await open([
      (id: 'kjv', path: kjv, sha: 'sha-1', language: 'eng'),
    ]);
    addTearDown(back!.close);
    expect(await back.search('creating', sourceId: 'kjv'), hasLength(1));
  });

  test(
    'the archaic normalizer unifies KJV forms with modern queries',
    () async {
      final kjv = publishBooks(
        'kjv',
        verses: [
          ('gen', 1, 1, 1, 'Whosoever believeth in him should not perish.'),
          ('gen', 1, 2, 2, 'For thou art my lamp, O LORD.'),
          (
            'gen',
            1,
            3,
            3,
            'He that hath the key of David. He that runneth to it.',
          ),
          (
            'gen',
            1,
            4,
            4,
            'And the men said unto me, we spake of the children.',
          ),
        ],
      );
      final index = await open([
        (id: 'kjv', path: kjv, sha: 'sha-1', language: 'eng'),
      ]);
      addTearDown(index!.close);

      // -eth verbs Porter never touches: the strip's pseudo-stem reaches
      // the same stem the modern query reaches.
      expect(await index.search('believe', sourceId: 'kjv'), hasLength(1));
      expect(await index.search('run', sourceId: 'kjv'), hasLength(1));
      // The irregular dictionary: thou/thee → you, hath → have.
      expect(
        await index.search('you are my lamp', sourceId: 'kjv'),
        hasLength(1),
      );
      expect(await index.search('have the key', sourceId: 'kjv'), hasLength(1));
      expect(await index.search('has', sourceId: 'kjv'), hasLength(1));
      // Modern irregulars Porter misses.
      expect(await index.search('say', sourceId: 'kjv'), hasLength(1));
      expect(await index.search('man', sourceId: 'kjv'), hasLength(1));
      // The strip guards keep the false positives out: no verse here
      // contains 'dig' or 'pri', and the guards keep it that way even for
      // an '-est'-shaped query.
      expect(await index.search('digest', sourceId: 'kjv'), isEmpty);
      expect(await index.search('priest', sourceId: 'kjv'), isEmpty);
    },
  );

  test('ties rank canonically: book order, then chapter, then verse', () async {
    // Book ids sort alphabetically 'gen' < 'zzz', but canonically 'zzz'
    // is the first book — the ranking must follow the file's orders.
    final kjv = publishBooks(
      'kjv',
      books: {'zzz': 1, 'gen': 2},
      verses: [
        ('zzz', 1, 1, 1, 'truth'),
        ('gen', 2, 3, 3, 'truth'),
        ('gen', 3, 1, 1, 'truth'),
      ],
    );
    final index = await open([
      (id: 'kjv', path: kjv, sha: 'sha-1', language: 'eng'),
    ]);
    addTearDown(index!.close);

    // Three single-token documents carry identical bm25 scores, so the
    // canonical tiebreak alone decides the order: first book, then
    // chapter, then verse — never the alphabetical id order.
    final hits = await index.search('truth', sourceId: 'kjv');
    expect(hits.map((hit) => (hit.bookId, hit.chapter, hit.verseStart)), [
      ('zzz', 1, 1),
      ('gen', 2, 3),
      ('gen', 3, 1),
    ]);
  });

  test('a legacy schema file is dropped and rebuilt', () async {
    // A v1-shaped file (no language, no book_order): the shape test
    // rejects it, the open recreates the schema and reconciliation
    // reinstalls from the published files — derived state, self-healing.
    final db = sqlite3.open(indexPath);
    db
      ..execute(
        'CREATE TABLE sources (id TEXT PRIMARY KEY, content_sha256 TEXT NOT '
        'NULL, verse_count INTEGER NOT NULL, indexed_at TEXT NOT NULL)',
      )
      ..execute(
        'CREATE TABLE documents (id INTEGER PRIMARY KEY AUTOINCREMENT, '
        'source_id TEXT NOT NULL, book_id TEXT NOT NULL, chapter INTEGER '
        'NOT NULL, verse_start INTEGER NOT NULL, verse_end INTEGER NOT NULL)',
      )
      ..execute("INSERT INTO sources VALUES ('kjv', 'old-sha', 0, 'yesterday')")
      ..execute(
        'CREATE TABLE search_config (key TEXT PRIMARY KEY, value TEXT NOT NULL)',
      )
      ..execute(
        "INSERT INTO search_config (key, value) VALUES ('schema_version', '1')",
      )
      ..close();

    final index = await open([
      (id: 'kjv', path: publish('kjv'), sha: 'sha-1', language: 'eng'),
    ]);
    addTearDown(index!.close);
    expect(await index.search('beginning', sourceId: 'kjv'), hasLength(1));
    expect(await index.indexedShas(), containsPair('kjv', 'sha-1'));
  });
}
