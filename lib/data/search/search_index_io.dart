import 'dart:async';
import 'dart:io';
import 'dart:isolate';

import 'package:sqlite3/sqlite3.dart';

import '../../models/search_index.dart';
import '../../models/verse_hit.dart';
import '../../models/verse_markup.dart';
import 'fts_query.dart';
import 'verse_normalizer.dart';

/// The native arm of the verse search index: one app-owned writable
/// `search.sqlite` in the app support directory, fed from the installed
/// published translations. Pure derived state — deleting the file is
/// always safe; the next reconciliation rebuilds it.
///
/// The connection lives in a background isolate and answers one command
/// at a time (installs are rare and sub-second; searches queue behind
/// them — the documented v1 simplification; WAL plus separate readers is
/// the upgrade path). This file imports `dart:io` and ffi-backed sqlite —
/// import `search_index.dart` (the platform gateway), never this file
/// directly.
final class SearchIndexImpl implements SearchIndex {
  SearchIndexImpl._(this._commands);

  final SendPort _commands;

  /// Opens (creating when absent) the index at [path] and reconciles it
  /// against [sources] — the currently installed translations with their
  /// content stamps and languages. Stamp deltas replace or drop
  /// documents; a tokenizer identity change (all-English earns the
  /// Porter stemmer, anything else does not) rebuilds from scratch.
  ///
  /// Answers null when FTS5 is unavailable or the file cannot be
  /// recovered — the caller surfaces full-text search as quietly
  /// unavailable, never mid-rebuild.
  static Future<SearchIndexImpl?> open(
    String path,
    List<SourceTranslation> sources,
  ) async {
    final entry = ReceivePort();
    final errors = ReceivePort();
    final isolate = await Isolate.spawn(
      _entry,
      [entry.sendPort, path],
      onError: errors.sendPort,
      errorsAreFatal: false,
    );
    final first = await entry.first;
    entry.close();
    errors.close();
    if (first is! SendPort) {
      isolate.kill();
      return null;
    }
    final index = SearchIndexImpl._(first);
    try {
      await index._reconcile(sources);
      return index;
    } catch (_) {
      // A reconciliation failure leaves the index unusable: shut it down
      // and answer unavailable rather than half-indexed.
      await index.close();
      return null;
    }
  }

  @override
  Future<List<VerseHit>> search(
    String raw, {
    required String sourceId,
    int limit = 20,
  }) async {
    final tokens = tokensOf(raw);
    if (tokens.isEmpty) return const [];
    final reply = await _ask(['search', tokens, sourceId, limit]);
    return reply is List && reply.first == 'ok' && reply[1] is List
        ? List<VerseHit>.from(reply[1])
        : const [];
  }

  @override
  Future<void> install({
    required String id,
    required String path,
    required String contentSha256,
    required String language,
  }) => _expectOk(_ask(['install', id, path, contentSha256, language]));

  @override
  Future<void> remove(String id) => _expectOk(_ask(['remove', id]));

  @override
  Future<Map<String, String>> indexedShas() async {
    final reply = await _ask(['indexed']);
    if (reply is List && reply.first == 'ok' && reply[1] is Map) {
      return {
        for (final entry in (reply[1] as Map).entries)
          '${entry.key}': '${entry.value}',
      };
    }
    throw StateError('The search index did not answer its sources.');
  }

  @override
  Future<void> close() async {
    await _ask(['close']);
  }

  Future<Object?> _ask(List<Object?> command) {
    final port = ReceivePort();
    _commands.send([command, port.sendPort]);
    final answered = Completer<Object?>();
    port.listen((message) {
      port.close();
      answered.complete(message);
    });
    return answered.future;
  }

  Future<void> _expectOk(Future<Object?> reply) async {
    final answer = await reply;
    if (answer is List && answer.first == 'error') {
      throw StateError('${answer[1]}');
    }
  }

  /// The single write trigger (the maintenance guide's §5): every install
  /// is one immediate transaction over a read-only attached published
  /// file; removals drop a source's documents (the delete trigger clears
  /// the contentless FTS rows); a tokenizer or normalizer identity change
  /// wipes and rebuilds first, which re-installs everything.
  Future<void> _reconcile(List<SourceTranslation> sources) async {
    var known = await indexedShas();
    final installed = sources.map((source) => source.id).toSet();
    for (final id in known.keys.toList()) {
      if (!installed.contains(id)) await remove(id);
    }
    final tokenizer = sources.every((source) => source.language == 'eng')
        ? _porterTokenizer
        : _plainTokenizer;
    if (!await _configMatches([
      ('tokenizer', tokenizer),
      ('normalizer', archaicEngNormalizerVersion),
    ])) {
      await _expectOk(_ask(['rebuild', tokenizer]));
      known = {}; // the rebuild wiped the sources table
    }
    for (final source in sources) {
      if (known[source.id] != source.contentSha256) {
        await install(
          id: source.id,
          path: source.path,
          contentSha256: source.contentSha256,
          language: source.language,
        );
      }
    }
  }

  /// Whether every recorded config value already equals its expected one.
  Future<bool> _configMatches(List<(String, String)> expected) async {
    for (final (key, value) in expected) {
      final reply = await _ask(['config', key]);
      final current = reply is List && reply.first == 'ok' && reply[1] != null
          ? '${reply[1]}'
          : null;
      if (current != value) return false;
    }
    return true;
  }
}

const _porterTokenizer = 'porter unicode61';
const _plainTokenizer = 'unicode61';
const _schemaVersion = '3';

void _entry(List<Object?> init) async {
  final ready = init[0] as SendPort;
  final path = init[1] as String;
  Database? db;
  try {
    db = _openRecovered(path);
  } catch (_) {
    ready.send('unavailable');
    Isolate.exit();
  }
  // The feed's normalizer as a scalar SQL function, so the install stays
  // INSERT ... SELECT and the feed side normalizes exactly what the query
  // side will (dispatch on the bound language argument).
  db.createFunction(
    functionName: 'normalize_verse',
    argumentCount: const AllowedArgumentCount(2),
    deterministic: true,
    function: (args) =>
        verseNormalizerFor('${args[1]}').normalizeText('${args[0]}'),
  );
  // Markup-bearing translations (the BAB) index their reading text without
  // tags, footnote markers or attached notes — tag names stay out of the
  // vocabulary.
  db.createFunction(
    functionName: 'plain_verse',
    argumentCount: const AllowedArgumentCount(1),
    deterministic: true,
    function: (args) => plainVerseText('${args[0]}'),
  );
  final commands = ReceivePort();
  ready.send(commands.sendPort);
  await for (final message in commands) {
    if (message case ['stop']) break;
    if (message case [List<Object?> command, SendPort reply]) {
      reply.send(await _run(db, command));
      if (command.first == 'close') break;
    }
  }
  db.close();
  Isolate.exit();
}

/// Opens the index, deleting and rebuilding when the file is corrupt (the/// guide's §10): rust never ships forward.
Database _openRecovered(String path) {
  Database open() => sqlite3.open(
    path,
    // URI mode so the published files ATTACH read-only (mode=ro).
    uri: true,
  );
  try {
    final db = open();
    _ensureSchema(db);
    return db;
  } on SqliteException {
    try {
      File(path).deleteSync();
    } catch (_) {
      // A file that cannot even be deleted fails again below; the open
      // then answers 'unavailable', which is the honest failure.
    }
    final db = open();
    _ensureSchema(db);
    return db;
  }
}

bool _hasShape(Database db) {
  if (!_hasTable(db, 'search_config')) return false;
  final rows = db.select(
    "SELECT value FROM search_config WHERE key = 'schema_version'",
  );
  if (rows.isEmpty || rows.first['value'] != _schemaVersion) return false;
  return _hasTable(db, 'verse_search') &&
      _hasTable(db, 'sources') &&
      _hasTable(db, 'documents');
}

/// Creates the canonical shape when the file is fresh or outdated.
/// Creating the FTS5 contentless table doubles as the feature test
/// (guide §3): a sqlite without FTS5 or contentless_delete fails here,
/// and open answers 'unavailable' — a quiet degradation, never a throw
/// mid-rebuild.
void _ensureSchema(Database db) {
  if (!_hasShape(db)) {
    db
      ..execute('DROP TRIGGER IF EXISTS documents_ad')
      ..execute('DROP TABLE IF EXISTS verse_search')
      ..execute('DROP TABLE IF EXISTS documents')
      ..execute('DROP TABLE IF EXISTS sources')
      ..execute('DROP TABLE IF EXISTS search_config')
      ..execute(_createSources)
      ..execute(_createDocuments)
      ..execute('''
        CREATE VIRTUAL TABLE verse_search USING fts5(
          text,
          content='',
          contentless_delete=1,
          tokenize = "$_porterTokenizer"
        )
      ''')
      ..execute(_createConfig)
      ..execute(
        "INSERT INTO search_config (key, value) VALUES "
        "('schema_version', '$_schemaVersion'), "
        "('tokenizer', '$_porterTokenizer'), "
        "('normalizer', '$archaicEngNormalizerVersion')",
      );
  }
  db
    ..execute(
      'CREATE INDEX IF NOT EXISTS documents_ref ON documents(book_id, chapter)',
    )
    ..execute('''
      CREATE TRIGGER IF NOT EXISTS documents_ad AFTER DELETE ON documents
      BEGIN
        DELETE FROM verse_search WHERE rowid = old.id;
      END
    ''');
}

const _createSources = '''
  CREATE TABLE sources (
    id TEXT PRIMARY KEY,
    content_sha256 TEXT NOT NULL,
    language TEXT NOT NULL,
    verse_count INTEGER NOT NULL,
    indexed_at TEXT NOT NULL
  )
''';

const _createDocuments = '''
  CREATE TABLE documents (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    source_id TEXT NOT NULL REFERENCES sources(id) ON DELETE CASCADE,
    book_id TEXT NOT NULL,
    book_order INTEGER NOT NULL,
    chapter INTEGER NOT NULL,
    verse_start INTEGER NOT NULL,
    verse_end INTEGER NOT NULL
  )
''';

const _createConfig = '''
  CREATE TABLE IF NOT EXISTS search_config (
    key TEXT PRIMARY KEY,
    value TEXT NOT NULL
  )
''';

bool _hasTable(Database db, String name) => db.select(
  "SELECT 1 FROM sqlite_master WHERE type IN ('table','view') AND name = ?",
  [name],
).isNotEmpty;

/// Answers ['ok', result] or ['error', message] for one command.
Future<List<Object?>> _run(Database db, List<Object?> command) async {
  try {
    return switch (command) {
      [
        'search',
        final List<Object?> tokens,
        final String sourceId,
        final int limit,
      ] =>
        _search(db, List<String>.from(tokens), sourceId, limit),
      [
        'install',
        final String id,
        final String path,
        final String sha,
        final String language,
      ] =>
        await _install(db, id, path, sha, language),
      ['remove', final String id] => _remove(db, id),
      ['indexed'] => [
        'ok',
        {
          for (final row in db.select('SELECT id, content_sha256 FROM sources'))
            row['id'] as String: row['content_sha256'] as String,
        },
      ],
      ['config', final String key] => () {
        final rows = db.select(
          'SELECT value FROM search_config WHERE key = ?',
          [key],
        );
        return ['ok', rows.isEmpty ? null : rows.first['value']];
      }(),
      ['rebuild', final String tokenizer] => _rebuild(db, tokenizer),
      ['close'] => const ['ok', null],
      _ => throw StateError('Unknown search index command: $command'),
    };
  } on SqliteException catch (error) {
    return ['error', error.message];
  } on StateError catch (error) {
    return ['error', error.message];
  } on FileSystemException catch (error) {
    return ['error', error.message];
  } catch (error) {
    return ['error', '$error'];
  }
}

/// One search: the tokens normalize with the source's own normalizer
/// (English earns the archaic rule set, everything else stays identity),
/// then compile to the plain-mode MATCH string and rank by bm25 score
/// first, canonically (book order, chapter, verse) for ties.
List<Object?> _search(
  Database db,
  List<String> tokens,
  String sourceId,
  int limit,
) {
  final language = db.select('SELECT language FROM sources WHERE id = ?', [
    sourceId,
  ]).firstOrNull?['language'];
  final normalizer = verseNormalizerFor(language ?? '');
  final match = matchString([
    for (final token in tokens) normalizer.normalize(token),
  ]);
  if (match == null) return const ['ok', <VerseHit>[]];
  final rows = db.select(
    '''
    SELECT d.book_id, d.chapter, d.verse_start, d.verse_end,
           bm25(verse_search) AS score
    FROM verse_search
    JOIN documents d ON d.id = verse_search.rowid
    WHERE verse_search MATCH ? AND d.source_id = ?
    ORDER BY score ASC, d.book_order ASC, d.chapter ASC, d.verse_start ASC
    LIMIT ?
    ''',
    [match, sourceId, limit],
  );
  return [
    'ok',
    [
      for (final row in rows)
        VerseHit(
          sourceId: sourceId,
          bookId: row['book_id'] as String,
          chapter: row['chapter'] as int,
          verseStart: row['verse_start'] as int,
          verseEnd: row['verse_end'] as int,
          score: (row['score'] as num).toDouble(),
        ),
    ],
  ];
}

Future<List<Object?>> _install(
  Database db,
  String id,
  String path,
  String sha,
  String language,
) async {
  // The library ATTACHes read-only; the URI filename form needs
  // the connection's open-time URI flag, which the isolate sets.
  db.execute("ATTACH DATABASE '${Uri.file(path)}?mode=ro' AS src");
  try {
    db.execute('BEGIN IMMEDIATE');
    try {
      // Fresh rowids for the replacement documents: the delete trigger
      // clears the contentless FTS rows of the old ones. With
      // contentless_delete=1 the rows leave by an ordinary rowid DELETE
      // (verified against SQLite: the special 'delete' command is
      // rejected on such tables); 'rebuild' is unavailable for
      // contentless tables either way.
      db
        ..execute('DELETE FROM documents WHERE source_id = ?', [id])
        ..execute('DELETE FROM sources WHERE id = ?', [id])
        ..execute(
          'INSERT INTO sources (id, content_sha256, language, verse_count, '
          "indexed_at) VALUES (?, ?, ?, (SELECT COUNT(*) FROM src.verses "
          "WHERE translation_id = ?), datetime('now'))",
          [id, sha, language, id],
        )
        ..execute(
          '''
          INSERT INTO documents
            (source_id, book_id, book_order, chapter, verse_start, verse_end)
          SELECT ?, v.book_id,
                 b.book_order,
                 v.chapter, v.verse_start, v.verse_end
          FROM src.verses v
          JOIN src.books b
            ON b.book_id = v.book_id AND b.translation_id = v.translation_id
          WHERE v.translation_id = ?
          ORDER BY b.book_order, v.chapter, v.verse_start
          ''',
          [id, id],
        )
        ..execute(
          '''
          INSERT INTO verse_search (rowid, text)
          SELECT d.id, normalize_verse(plain_verse(v.body), ?)
          FROM documents d
          JOIN src.verses v
            ON v.book_id = d.book_id AND v.chapter = d.chapter
           AND v.verse_start = d.verse_start
          WHERE d.source_id = ? AND v.translation_id = ?
          ''',
          [language, id, id],
        );
      // Guide §5: the transaction verifies its own count before commit.
      final verses =
          db.select(
                'SELECT COUNT(*) AS n FROM src.verses WHERE translation_id = ?',
                [id],
              ).first['n']
              as int;
      final documents =
          db.select('SELECT COUNT(*) AS n FROM documents WHERE source_id = ?', [
                id,
              ]).first['n']
              as int;
      if (documents != verses) {
        throw StateError('Indexing $id wrote $documents of $verses rows.');
      }
      db.execute('COMMIT');
      return ['ok', documents];
    } catch (error) {
      db.execute('ROLLBACK');
      rethrow;
    }
  } finally {
    db.execute('DETACH DATABASE src');
  }
}

List<Object?> _remove(Database db, String id) {
  db.execute('BEGIN IMMEDIATE');
  try {
    // The contentless-delete trigger clears the FTS rows.
    db
      ..execute('DELETE FROM documents WHERE source_id = ?', [id])
      ..execute('DELETE FROM sources WHERE id = ?', [id])
      ..execute('COMMIT');
  } catch (error) {
    db.execute('ROLLBACK');
    rethrow;
  }
  return const ['ok', null];
}

List<Object?> _rebuild(Database db, String tokenizer) {
  db.execute('BEGIN IMMEDIATE');
  try {
    db
      ..execute('DROP TRIGGER IF EXISTS documents_ad')
      ..execute('DROP TABLE IF EXISTS verse_search')
      ..execute('DELETE FROM documents')
      ..execute('DELETE FROM sources')
      ..execute('''
        CREATE VIRTUAL TABLE verse_search USING fts5(
          text,
          content='',
          contentless_delete=1,
          tokenize = "$tokenizer"
        )
        ''')
      ..execute(
        "INSERT INTO search_config (key, value) VALUES ('tokenizer', ?), "
        "('normalizer', ?) "
        'ON CONFLICT(key) DO UPDATE SET value = excluded.value',
        [tokenizer, archaicEngNormalizerVersion],
      )
      ..execute('''
        CREATE TRIGGER documents_ad AFTER DELETE ON documents
        BEGIN
          DELETE FROM verse_search WHERE rowid = old.id;
        END
      ''')
      ..execute('COMMIT');
  } catch (error) {
    db.execute('ROLLBACK');
    rethrow;
  }
  return const ['ok', null];
}
