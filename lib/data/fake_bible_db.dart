import '../models/bible_db.dart';
import '../models/passage.dart';
import 'book_pack.dart';
import 'fixtures.dart';

/// The preview's [BibleDB]: real book names, abbreviations and chapter
/// bounds; verse counts and text are mock data. Chapter text loads only for
/// the chapters the fixture pages ship; everything else answers honestly
/// empty so the UI can show the placeholder page. Serves as the in-memory
/// stand-in for the real Drift layer in widget tests and on the web.
///
/// The fixture text is KJV excerpts for every [resourceId] — the point of
/// the parameter is per-translation metadata (title, license), so the UI
/// shows the right attribution per translation.
final class FakeBibleDB implements BibleDB {
  const FakeBibleDB({this.resourceId = 'kjv'});

  /// The translation this fake answers for; keys `meta()`.
  final String resourceId;

  @override
  Future<List<Book>> books() async {
    final names = await loadBookPack('eng');
    return [
      for (final bookId in _chapterCounts.keys)
        Book(
          id: bookId,
          name: names.nameFor(bookId, fallback: bookId),
          abbreviations: names.abbreviationsFor(bookId, fallback: [bookId]),
        ),
    ];
  }

  @override
  Future<List<int>> chapters(String bookId) async {
    final count = _chapterCounts[bookId];
    if (count == null) return const [];
    return [for (var chapter = 1; chapter <= count; chapter++) chapter];
  }

  @override
  Future<List<int>> verses(String bookId, int chapter) async {
    if (!_chapterCounts.containsKey(bookId)) return const [];
    if (chapter < 1 || chapter > _chapterCounts[bookId]!) return const [];
    final rows = await verseRows(bookId, chapter);
    if (rows.isNotEmpty) {
      final numbers = <int>{};
      for (final row in rows) {
        for (var verse = row.start; verse <= row.end; verse++) {
          numbers.add(verse);
        }
      }
      return numbers.toList()..sort();
    }
    // Mock bounds for chapters without shipped text, deterministic per
    // book and chapter so repeat sessions agree.
    final bookIndex = _chapterCounts.keys.toList().indexOf(bookId);
    final count = 12 + (bookIndex * 7 + chapter * 13) % 24;
    return [for (var verse = 1; verse <= count; verse++) verse];
  }

  /// Sample chapter keys → fixture pages. The KJV excerpts the web preview
  /// serves for every translation; meta() still answers per resource so the
  /// attribution reads correctly.
  static const _fixtureChapters = {
    ('gen', 1): 'genesis',
    ('john', 1): 'john',
    ('ps', 23): 'psalm',
    ('rom', 8): 'romans',
  };

  @override
  Future<List<Passage>> verseRows(String bookId, int chapter) async {
    final pageKey = _fixtureChapters[(bookId, chapter)];
    final page = pageKey == null ? null : pages[pageKey];
    if (page == null) return const [];
    return [...page.passages]..sort((a, b) => a.start.compareTo(b.start));
  }

  static const _attribution = {
    'kjv': ('King James Version', 'Public domain'),
    'asv': ('American Standard Version', 'Public domain'),
    'bsb': (
      'Berean Standard Bible',
      'Public domain (joined with Berean Bible)',
    ),
    'bab': (
      'Berean Annotated Bible (BAB)',
      'Public domain (dedicated by AnnotatedBible.com)',
    ),
  };

  @override
  Future<Map<String, String>> meta() async => {
    'id': resourceId,
    'title': _attribution[resourceId]?.$1 ?? resourceId.toUpperCase(),
    'language': 'eng',
    'license': _attribution[resourceId]?.$2 ?? 'Public domain',
  };
}

/// Chapter counts per book, canonical order, KJV. Book ids are the lowercase
/// source codes, matching the translation files.
const _chapterCounts = <String, int>{
  'gen': 50,
  'exod': 40,
  'lev': 27,
  'num': 36,
  'deut': 34,
  'josh': 24,
  'judg': 21,
  'ruth': 4,
  '1sam': 31,
  '2sam': 24,
  '1kgs': 22,
  '2kgs': 25,
  '1chr': 29,
  '2chr': 36,
  'ezra': 10,
  'neh': 13,
  'esth': 10,
  'job': 42,
  'ps': 150,
  'prov': 31,
  'eccl': 12,
  'song': 8,
  'isa': 66,
  'jer': 52,
  'lam': 5,
  'ezek': 48,
  'dan': 12,
  'hos': 14,
  'joel': 3,
  'amos': 9,
  'obad': 1,
  'jonah': 4,
  'mic': 7,
  'nah': 3,
  'hab': 3,
  'zeph': 3,
  'hag': 2,
  'zech': 14,
  'mal': 4,
  'matt': 28,
  'mark': 16,
  'luke': 24,
  'john': 21,
  'acts': 28,
  'rom': 16,
  '1cor': 16,
  '2cor': 13,
  'gal': 6,
  'eph': 6,
  'phil': 4,
  'col': 4,
  '1thess': 5,
  '2thess': 3,
  '1tim': 6,
  '2tim': 4,
  'titus': 3,
  'phlm': 1,
  'heb': 13,
  'jas': 5,
  '1pet': 5,
  '2pet': 3,
  '1john': 5,
  '2john': 1,
  '3john': 1,
  'jude': 1,
  'rev': 22,
};
