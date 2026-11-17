import '../models/bible_db.dart';
import '../models/passage.dart';
import 'book_names.dart';
import 'book_pack.dart';
import 'library.dart';

/// A [BibleDB] for one translation, backed by the shared library. The
/// library file does not know which view asked — every query carries the
/// translation's id, so the connection stays one.
final class LibraryBibleDB implements BibleDB {
  LibraryBibleDB(this._library, this.resourceId);

  final Library _library;
  final String resourceId;

  Future<BookNames>? _names;

  @override
  Future<List<Book>> books() async {
    final names = await _namesForTranslation();
    return [
      for (final row in _library.query(
        'SELECT book_id, name, usfm FROM books '
        'WHERE translation_id = ? ORDER BY book_order',
        [resourceId],
      ))
        Book(
          id: row['book_id'] as String,
          // The names and search abbreviations come from the language
          // pack; the file only carries the id and order.
          name: names.nameFor(
            row['book_id'] as String,
            fallback: row['name'] as String,
          ),
          abbreviations: names.abbreviationsFor(
            row['book_id'] as String,
            fallback: [(row['usfm'] as String)],
          ),
        ),
    ];
  }

  Future<BookNames> _namesForTranslation() async {
    final language = _library.meta(resourceId)?['language'];
    return _names ??= loadBookPack(
      language == null || language.isEmpty ? 'eng' : language,
    );
  }

  @override
  Future<List<int>> chapters(String bookId) async => [
    for (final row in _library.query(
      'SELECT DISTINCT chapter FROM verses '
      'WHERE translation_id = ? AND book_id = ? ORDER BY chapter',
      [resourceId, bookId],
    ))
      row['chapter'] as int,
  ];

  @override
  Future<List<int>> verses(String bookId, int chapter) async {
    // Expanded spans, like the drift layer did: spans contribute every
    // verse they cover, but the text is stored once.
    final numbers = <int>{};
    for (final row in _library.query(
      'SELECT verse_start, verse_end FROM verses '
      'WHERE translation_id = ? AND book_id = ? AND chapter = ?',
      [resourceId, bookId, chapter],
    )) {
      final end = row['verse_end'] as int;
      for (var verse = row['verse_start'] as int; verse <= end; verse++) {
        numbers.add(verse);
      }
    }
    return numbers.toList()..sort();
  }

  @override
  Future<List<Passage>> verseRows(String bookId, int chapter) async => [
    for (final row in _library.query(
      'SELECT verse_start, verse_end, body FROM verses '
      'WHERE translation_id = ? AND book_id = ? AND chapter = ? '
      'ORDER BY verse_start',
      [resourceId, bookId, chapter],
    ))
      Passage(
        start: row['verse_start'] as int,
        end: row['verse_end'] as int,
        text: row['body'] as String,
      ),
  ];

  @override
  Future<Map<String, String>> meta() async {
    final meta = _library.meta(resourceId);
    if (meta == null) {
      throw StateError('Unknown translation: $resourceId');
    }
    return meta;
  }
}
