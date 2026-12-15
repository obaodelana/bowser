/// Publishes a translation file: reads a source translation database (the
/// eBible-derived `books`/`verses`/`metadata` schema) and writes the
/// canonical schema the app opens — one file per translation.
///
/// Usage:
/// ```
/// dart run tool/publish_translation.dart --source <path.sqlite> --id <friendly-id>
/// ```
/// Writes `assets/translations/<id>.sqlite` by default. Output is
/// deterministic: same source, same bytes.
///
/// The tool is the only component that knows the source schema. Book ids
/// are the source's own codes, lowercased ('Gen' → 'gen') — no mapping, no
/// canon filter: every book the source carries passes through, apocrypha
/// included. Display names come from the language pack
/// (`assets/book-names/<language>.json`) when it knows the language and the
/// code; otherwise the raw code stands in.
library;

// A dev-machine publisher: its stdout is the operator's log.
// ignore_for_file: avoid_print
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:bowser/data/book_names.dart';
import 'package:crypto/crypto.dart';
import 'package:sqlite3/sqlite3.dart';

void main(List<String> args) {
  final source = _option(args, '--source');
  final id = _option(args, '--id');
  final outIndex = args.indexOf('--out');
  final out = outIndex >= 0 && outIndex + 1 < args.length
      ? args[outIndex + 1]
      : 'assets/translations/$id.sqlite';

  final db = sqlite3.open(source, mode: OpenMode.readOnly);
  try {
    _publish(db, id, out);
  } finally {
    db.close();
  }
}

void _publish(Database source, String id, String out) {
  final meta = _sourceMeta(source);
  final language = '${meta['language'] ?? ''}';
  final names = _namesFor(language);

  // Books pass through as-is: the id is the source's own code, lowercased,
  // the order is the source's sequence, and the name comes from the
  // language pack when it knows the code.
  final books = <(String bookId, int bookOrder, String usfm, String name)>[];
  for (final row in source.select(
    'SELECT code, sequence, title FROM books ORDER BY sequence',
  )) {
    final code = row['code'] as String;
    final bookId = code.toLowerCase();
    books.add((
      bookId,
      row['sequence'] as int,
      code,
      names.nameFor(bookId, fallback: code),
    ));
  }

  // Verses pass through as spans: the source may carry one text aligned to
  // verse_start..verse_end, and the canonical schema keeps it that way —
  // one row, one text, no per-verse duplication. The UI labels a span
  // '1–2'. Ranges never cross chapters in the source format; refuse them if
  // that ever changes.
  // Section headings are optional in the source: only translations whose
  // source carries a `heading` column (the BAB) have them; older sources
  // publish an empty heading, which the reader shows as no heading.
  final hasHeading = source
      .select('PRAGMA table_info(verses)')
      .any((row) => row['name'] == 'heading');
  final verses =
      <
        (
          String bookId,
          int chapter,
          int verseStart,
          int verseEnd,
          String text,
          String heading,
        )
      >[];
  final order = {
    for (final (bookId, bookOrder, _, _) in books) bookId: bookOrder,
  };
  for (final row in source.select(
    'SELECT book, chapter, verse_start, chapter_end, '
    'verse_end, text${hasHeading ? ', heading' : ", '' AS heading"} '
    'FROM verses ORDER BY id',
  )) {
    final bookId = (row['book'] as String).toLowerCase();
    final chapter = row['chapter'] as int;
    final chapterEnd = row['chapter_end'] as int;
    final verseStart = row['verse_start'] as int;
    final verseEnd = row['verse_end'] as int;
    final text = row['text'] as String;
    final heading = (row['heading'] as String? ?? '').trim();
    if (chapter != chapterEnd) {
      throw StateError(
        'Cross-chapter range in source: ${row['book']} '
        '$chapter:$verseStart-$chapterEnd:$verseEnd',
      );
    }
    verses.add((bookId, chapter, verseStart, verseEnd, text, heading));
  }
  verses.sort((a, b) {
    final byBook = order[a.$1]!.compareTo(order[b.$1]!);
    if (byBook != 0) return byBook;
    final byChapter = a.$2.compareTo(b.$2);
    if (byChapter != 0) return byChapter;
    return a.$3.compareTo(b.$3);
  });

  // Deterministic output: fresh file, fixed insert order, no timestamps.
  final outFile = File(out);
  if (outFile.existsSync()) outFile.deleteSync();
  outFile.parent.createSync(recursive: true);
  final target = sqlite3.open(out);
  try {
    target.execute('PRAGMA journal_mode = OFF');
    target.execute('BEGIN');
    target.execute(
      'CREATE TABLE books ('
      'book_id TEXT PRIMARY KEY, name TEXT NOT NULL, '
      'book_order INTEGER NOT NULL, usfm TEXT NOT NULL)',
    );
    target.execute(
      'CREATE TABLE verses ('
      'book_id TEXT NOT NULL, chapter INTEGER NOT NULL, '
      'verse_start INTEGER NOT NULL, verse_end INTEGER NOT NULL, '
      'body TEXT NOT NULL, heading TEXT NOT NULL DEFAULT \'\', '
      'PRIMARY KEY (book_id, chapter, verse_start))',
    );
    target.execute(
      'CREATE TABLE meta ('
      'meta_key TEXT PRIMARY KEY, meta_value TEXT NOT NULL)',
    );

    final insertBook = target.prepare(
      'INSERT INTO books (book_id, name, book_order, usfm) VALUES (?, ?, ?, ?)',
    );
    final insertVerse = target.prepare(
      'INSERT INTO verses '
      '(book_id, chapter, verse_start, verse_end, body, heading) '
      'VALUES (?, ?, ?, ?, ?, ?)',
    );
    // The canonical content hash: verse rows in final order, one line each
    // (a span is one line). Deterministic input → deterministic hash,
    // usable later as the download-verification stamp.
    final content = BytesBuilder(copy: false);
    try {
      for (final (bookId, bookOrder, usfm, name) in books) {
        insertBook.execute([bookId, name, bookOrder, usfm]);
      }
      for (final (
            bookId,
            chapter,
            verseStart,
            verseEnd,
            text,
            heading,
          )
          in verses) {
        insertVerse.execute([
          bookId,
          chapter,
          verseStart,
          verseEnd,
          text,
          heading,
        ]);
        content.add(
          utf8.encode('$bookId|$chapter|$verseStart|$verseEnd|$text\n'),
        );
      }
    } finally {
      insertBook.close();
      insertVerse.close();
    }
    final contentSha = sha256.convert(content.toBytes()).toString();

    final insertMeta = target.prepare(
      'INSERT INTO meta (meta_key, meta_value) VALUES (?, ?)',
    );
    final metaRows = <String, String>{
      'id': id,
      'source_id': '${meta['id'] ?? id}',
      'title': '${meta['title'] ?? id}',
      'language': language,
      'versification': '${meta['versification'] ?? ''}',
      'license': _license(meta),
      'build_date': '${meta['build_date'] ?? ''}',
      'schema_version': '4',
      'content_sha256': contentSha,
    };
    try {
      for (final MapEntry(:key, :value) in metaRows.entries) {
        insertMeta.execute([key, value]);
      }
    } finally {
      insertMeta.close();
    }
    target.execute('COMMIT');
    target.execute('VACUUM');
    // Declare the schema version in the file itself, so the library can
    // recognize a source at a glance instead of after attempting to parse it.
    target.execute('PRAGMA user_version = 4');
  } finally {
    target.close();
  }

  final size = outFile.lengthSync();
  print(
    'published $id: ${books.length} books, ${verses.length} verses, '
    '${(size / 1024 / 1024).toStringAsFixed(1)} MB → $out',
  );
  final unnamed = [
    for (final (bookId, _, _, _) in books)
      if (!names.knows(bookId)) bookId,
  ];
  if (unnamed.isNotEmpty) {
    print(
      'books outside the language pack (named by their code): '
      '${unnamed.join(', ')}',
    );
  }
}

/// The language pack for [language], from the repo's assets. A missing or
/// unknown language yields an empty pack — every book falls back to its
/// code as the name.
BookNames _namesFor(String language) {
  final file = File('assets/book-names/$language.json');
  if (!file.existsSync()) {
    print(
      'no book pack for language "$language" — books keep their codes '
      'as names',
    );
    return const BookNames.empty();
  }
  return BookNames.parse(file.readAsStringSync());
}

/// Reads the source `metadata` table, decoding each JSON value.
Map<String, Object?> _sourceMeta(Database source) {
  final meta = <String, Object?>{};
  for (final row in source.select('SELECT key, value_json FROM metadata')) {
    meta[row['key'] as String] = jsonDecode(row['value_json'] as String);
  }
  return meta;
}

/// A human-readable license line from the source rights object.
String _license(Map<String, Object?> meta) {
  final rights = meta['rights'];
  if (rights is! Map) return '';
  final basis = rights['basis'];
  return basis == null ? '' : '$basis';
}

String _option(List<String> args, String name) {
  final index = args.indexOf(name);
  if (index < 0 || index + 1 >= args.length) {
    throw StateError('missing $name <value>');
  }
  return args[index + 1];
}
