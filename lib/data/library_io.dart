/// The app-owned scripture library: one file, `library.sqlite`, holding
/// the text of every installed translation. Unlike the search index it is
/// not a throwaway cache that gets deleted and rebuilt when a source
/// changes; it is merged per translation.
///
/// Contents:
///
/// ```
/// translations  translation_id TEXT PRIMARY KEY, ... content_sha256, verse_count
/// books         translation_id TEXT NOT NULL, book_id TEXT NOT NULL, ...
/// verses        translation_id TEXT NOT NULL, book_id TEXT NOT NULL, ...
/// ```
///
/// The library is append-only at the *translation* level: an installed
/// translation is replaced wholesale (its rows are deleted and re-inserted
/// from the source, atomically), so a merge can never produce a
/// half-old, half-new blend.
///
/// Everything here uses raw sqlite3, not drift: the tool has no business
/// knowing the app's drift layer, and the app reads this through its own
/// view rather than through the drift schema.
library;

import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:sqlite3/sqlite3.dart';

String _basenameWithoutExtension(String path) {
  final name = path.split('/').last;
  final dot = name.lastIndexOf('.');
  return dot <= 0 ? name : name.substring(0, dot);
}

/// The shape every library file carries. Bumping [libraryUserVersion]
/// means "rebuild from the sources" — always safe, no migration story.
const libraryUserVersion = 4;

const librarySchema = '''
CREATE TABLE translations (
  translation_id TEXT PRIMARY KEY,
  title TEXT NOT NULL,
  language TEXT NOT NULL,
  versification TEXT NOT NULL,
  license TEXT NOT NULL,
  build_date TEXT NOT NULL DEFAULT '',
  content_sha256 TEXT NOT NULL,
  verse_count INTEGER NOT NULL,
  file_sha256 TEXT NOT NULL
);
CREATE TABLE books (
  translation_id TEXT NOT NULL,
  book_id TEXT NOT NULL,
  name TEXT NOT NULL,
  book_order INTEGER NOT NULL,
  usfm TEXT NOT NULL,
  PRIMARY KEY (translation_id, book_id)
);
CREATE TABLE verses (
  translation_id TEXT NOT NULL,
  book_id TEXT NOT NULL,
  chapter INTEGER NOT NULL,
  verse_start INTEGER NOT NULL,
  verse_end INTEGER NOT NULL,
  body TEXT NOT NULL,
  PRIMARY KEY (translation_id, book_id, chapter, verse_start)
);
CREATE INDEX verses_translation_book_chapter
  ON verses (translation_id, book_id, chapter);
''';

/// What a merge did with one source file.
final class LibraryMergeResult {
  const LibraryMergeResult._({this.id, required this.ok, this.reason});

  factory LibraryMergeResult.merged(String id) =>
      LibraryMergeResult._(id: id, ok: true);

  factory LibraryMergeResult.refused(String id, String reason) =>
      LibraryMergeResult._(id: id, ok: false, reason: reason);

  final String? id;
  final bool ok;
  final String? reason;
}

/// The app-owned library. Speak raw sqlite3 here — the isolate that serves
/// reads opens its own connection and runs its own queries.
final class Library {
  Library._(this._db);

  final Database _db;

  /// Opens (creating if needed) the library at [path]. When [sources] are
  /// given the library is brought up to date from them: from scratch if
  /// the file is absent or its schema moved, otherwise per-translation
  /// merges for whichever sources changed.
  static Library open(String path, {List<String> sources = const []}) {
    _ensureAt(path, sources);
    return Library._(sqlite3.open(path, uri: true));
  }

  /// Stamp the library fresh from scratch: drop the file (if any), then
  /// create it and merge every source. All-or-nothing — a refusal throws.
  static void rebuild(String path, List<String> sources) {
    final target = File(path);
    if (target.existsSync()) target.deleteSync();
    _openAt(path);
    final db = sqlite3.open(path, uri: true);
    try {
      db.execute(librarySchema);
      for (final source in sources) {
        final result = _mergeSource(db, source);
        if (!result.ok) {
          throw StateError(
            'Refusing to build with ${result.id}: ${result.reason}',
          );
        }
      }
      db.execute('PRAGMA user_version = $libraryUserVersion');
    } finally {
      db.close();
    }
  }

  /// The translations installed in this library, by id.
  List<String> installed() => [
    for (final row in _db.select(
      'SELECT translation_id FROM translations ORDER BY translation_id',
    ))
      row['translation_id'] as String,
  ];

  /// One translation's identity row — title, license, language, counts and
  /// its own build-time provenance.
  Map<String, String>? meta(String translationId) {
    final rows = _db.select(
      'SELECT * FROM translations WHERE translation_id = ?',
      [translationId],
    );
    if (rows.isEmpty) return null;
    return {for (final key in rows.first.keys) key: '${rows.first[key] ?? ''}'};
  }

  /// Runs a query — an escape hatch, e.g. for the CLI tool's `--report`.
  List<Row> query(String query, [List<Object?> values = const []]) =>
      _db.select(query, values);

  /// Close the connection.
  void close() => _db.close();

  static void _ensureAt(String path, List<String> sources) {
    final file = File(path);
    if (!file.existsSync()) {
      rebuild(path, sources);
      return;
    }
    final probe = sqlite3.open(path, uri: true);
    try {
      final version = probe.select('PRAGMA user_version').first['user_version'];
      if (version != libraryUserVersion) {
        probe.close();
        rebuild(path, sources);
        return;
      }
      // Top up incrementally: which sources moved on since the last merge?
      final known = <String, String?>{};
      for (final row in probe.select(
        'SELECT translation_id, file_sha256 FROM translations',
      )) {
        known[row['translation_id'] as String] = row['file_sha256'] as String?;
      }
      for (final source in sources) {
        final id = _sourceTranslationId(source);
        if (id == null) {
          stderr.writeln('$source is not a source translation — skipped.');
          continue;
        }
        final sha = _fileSha(source);
        if (known[id] == sha) continue;
        final result = _mergeSource(probe, source);
        if (!result.ok) {
          stderr.writeln('Refusing ${result.id}: ${result.reason}');
        }
      }
    } finally {
      probe.close();
    }
  }

  static void _openAt(String path) {
    final file = File(path);
    file.parent.createSync(recursive: true);
    if (!file.existsSync()) file.createSync();
  }

  /// Copies one translation into the open library [db]: rows replaced
  /// wholly, verified by row count, content sha recorded from the source's
  /// own meta.
  static LibraryMergeResult _mergeSource(Database db, String sourcePath) {
    final escaped = sourcePath.replaceAll("'", "''");
    db.execute("ATTACH DATABASE '$escaped' AS src");
    try {
      final meta = {
        for (final row in db.select(
          'SELECT meta_key, meta_value FROM src.meta',
        ))
          row['meta_key'] as String: row['meta_value'] as String,
      };
      final id = meta['id'];
      if (id == null || id.isEmpty) {
        db.execute('DETACH src');
        return LibraryMergeResult.refused(
          _basenameWithoutExtension(sourcePath),
          'source has no meta.id — not a canonical translation file',
        );
      }
      final srcVerses =
          db.select('SELECT COUNT(*) AS n FROM src.verses').first['n'] as int;
      db.execute('BEGIN IMMEDIATE');
      try {
        db
          ..execute('DELETE FROM verses WHERE translation_id = ?', [id])
          ..execute('DELETE FROM books WHERE translation_id = ?', [id])
          ..execute('DELETE FROM translations WHERE translation_id = ?', [id])
          ..execute(
            'INSERT INTO translations (translation_id, title, language, '
            'versification, license, build_date, content_sha256, verse_count, '
            "file_sha256) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)",
            [
              id,
              meta['title'] ?? id,
              meta['language'] ?? '',
              meta['versification'] ?? '',
              meta['license'] ?? '',
              meta['build_date'] ?? '',
              meta['content_sha256'] ?? '',
              srcVerses,
              _fileSha(sourcePath),
            ],
          )
          ..execute(
            'INSERT INTO books (translation_id, book_id, name, book_order, usfm) '
            'SELECT ?, book_id, name, book_order, usfm FROM src.books',
            [id],
          )
          ..execute(
            'INSERT INTO verses (translation_id, book_id, chapter, verse_start, verse_end, body) '
            'SELECT ?, book_id, chapter, verse_start, verse_end, body FROM src.verses',
            [id],
          );
        final verses =
            db.select(
                  'SELECT COUNT(*) AS n FROM verses WHERE translation_id = ?',
                  [id],
                ).first['n']
                as int;
        if (verses != srcVerses) {
          throw StateError('Installed $verses of $srcVerses verses for $id');
        }
        db.execute('COMMIT');
        db.execute('DETACH src');
        return LibraryMergeResult.merged(id);
      } catch (error) {
        db.execute('ROLLBACK');
        rethrow;
      }
    } finally {
      // Detach runs only in the error paths above; harmless to run again.
      try {
        db.execute('DETACH src');
      } on SqliteException {
        // already detached
      }
    }
  }

  static String? _sourceTranslationId(String sourcePath) {
    final escaped = sourcePath.replaceAll("'", "''");
    Database db = sqlite3.open(':memory:');
    try {
      db.execute("ATTACH DATABASE '$escaped' AS src");
      final row = db
          .select("SELECT meta_value FROM src.meta WHERE meta_key = 'id'")
          .firstOrNull;
      return row?['meta_value'] as String?;
    } finally {
      db.close();
    }
  }

  static String _fileSha(String path) =>
      sha256.convert(File(path).readAsBytesSync()).toString();
}
