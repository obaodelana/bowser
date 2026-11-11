import '../domain/models/bible_db.dart';
import 'fixtures.dart';

/// The preview's [BibleDB]: real book names, abbreviations and chapter
/// bounds; verse counts and text are mock data. Chapter text loads only for
/// the chapters the fixture pages ship; everything else answers honestly
/// empty so the UI can show the placeholder page.
final class FakeBibleDB implements BibleDB {
  const FakeBibleDB();

  @override
  List<Book> books() => _books;

  @override
  List<int> chapters(String bookId) {
    final count = _chapterCounts[bookId];
    if (count == null) return const [];
    return [for (var chapter = 1; chapter <= count; chapter++) chapter];
  }

  @override
  List<int> verses(String bookId, int chapter) {
    if (!_chapterCounts.containsKey(bookId)) return const [];
    if (chapter < 1 || chapter > _chapterCounts[bookId]!) return const [];
    final text = verseText(bookId, chapter);
    if (text.isNotEmpty) return text.keys.toList()..sort();
    // Mock bounds for chapters without shipped text, deterministic per
    // book and chapter so repeat sessions agree.
    final bookIndex = _chapterCounts.keys.toList().indexOf(bookId);
    final count = 12 + (bookIndex * 7 + chapter * 13) % 24;
    return [for (var verse = 1; verse <= count; verse++) verse];
  }

  @override
  Map<int, String> verseText(String bookId, int chapter) {
    final page = switch ((bookId, chapter)) {
      ('genesis', 1) => pages['genesis'],
      ('john', 1) => pages['john'],
      ('psalms', 23) => pages['psalm'],
      ('romans', 8) => pages['romans'],
      _ => null,
    };
    if (page == null) return const {};
    return {
      for (final passage in page.passages)
        for (var verse = passage.start; verse <= passage.end; verse++)
          verse: passage.text,
    };
  }
}

const _books = <Book>[
  Book(id: 'genesis', name: 'Genesis', abbreviations: ['gen', 'ge', 'gn']),
  Book(id: 'exodus', name: 'Exodus', abbreviations: ['ex', 'exo', 'exod']),
  Book(id: 'leviticus', name: 'Leviticus', abbreviations: ['lev', 'le', 'lv']),
  Book(id: 'numbers', name: 'Numbers', abbreviations: ['num', 'nu', 'nm']),
  Book(
    id: 'deuteronomy',
    name: 'Deuteronomy',
    abbreviations: ['deut', 'de', 'dt'],
  ),
  Book(id: 'joshua', name: 'Joshua', abbreviations: ['josh', 'jsh', 'jos']),
  Book(id: 'judges', name: 'Judges', abbreviations: ['judg', 'jdgs', 'jd']),
  Book(id: 'ruth', name: 'Ruth', abbreviations: ['ruth', 'ru', 'rt']),
  Book(
    id: '1samuel',
    name: '1 Samuel',
    abbreviations: ['1sam', '1sa', '1sm', '1s', 'samuel'],
  ),
  Book(
    id: '2samuel',
    name: '2 Samuel',
    abbreviations: ['2sam', '2sa', '2sm', '2s', 'samuel'],
  ),
  Book(
    id: '1kings',
    name: '1 Kings',
    abbreviations: ['1kgs', '1ki', '1k', 'kings'],
  ),
  Book(
    id: '2kings',
    name: '2 Kings',
    abbreviations: ['2kgs', '2ki', '2k', 'kings'],
  ),
  Book(
    id: '1chronicles',
    name: '1 Chronicles',
    abbreviations: ['1chr', '1ch', '1chron', 'chronicles'],
  ),
  Book(
    id: '2chronicles',
    name: '2 Chronicles',
    abbreviations: ['2chr', '2ch', '2chron', 'chronicles'],
  ),
  Book(id: 'ezra', name: 'Ezra', abbreviations: ['ezr', 'ez']),
  Book(id: 'nehemiah', name: 'Nehemiah', abbreviations: ['neh', 'ne']),
  Book(id: 'esther', name: 'Esther', abbreviations: ['esth', 'est', 'es']),
  Book(id: 'job', name: 'Job', abbreviations: ['job', 'jb']),
  Book(
    id: 'psalms',
    name: 'Psalms',
    abbreviations: ['psalm', 'ps', 'psa', 'psms', 'pss'],
  ),
  Book(id: 'proverbs', name: 'Proverbs', abbreviations: ['prov', 'pr', 'pv']),
  Book(
    id: 'ecclesiastes',
    name: 'Ecclesiastes',
    abbreviations: ['eccl', 'ecc', 'ec'],
  ),
  Book(
    id: 'songofsolomon',
    name: 'Song of Solomon',
    abbreviations: ['song', 'sos', 'songofsongs'],
  ),
  Book(id: 'isaiah', name: 'Isaiah', abbreviations: ['isa', 'is']),
  Book(id: 'jeremiah', name: 'Jeremiah', abbreviations: ['jer', 'jr']),
  Book(id: 'lamentations', name: 'Lamentations', abbreviations: ['lam', 'la']),
  Book(id: 'ezekiel', name: 'Ezekiel', abbreviations: ['ezek', 'eze']),
  Book(id: 'daniel', name: 'Daniel', abbreviations: ['dan', 'dn']),
  Book(id: 'hosea', name: 'Hosea', abbreviations: ['hos', 'ho']),
  Book(id: 'joel', name: 'Joel', abbreviations: ['joel', 'jl']),
  Book(id: 'amos', name: 'Amos', abbreviations: ['amos', 'am']),
  Book(id: 'obadiah', name: 'Obadiah', abbreviations: ['obad', 'ob']),
  Book(id: 'jonah', name: 'Jonah', abbreviations: ['jonah', 'jon']),
  Book(id: 'micah', name: 'Micah', abbreviations: ['mic', 'mi']),
  Book(id: 'nahum', name: 'Nahum', abbreviations: ['nah', 'na']),
  Book(id: 'habakkuk', name: 'Habakkuk', abbreviations: ['hab', 'hb']),
  Book(id: 'zephaniah', name: 'Zephaniah', abbreviations: ['zeph', 'zep']),
  Book(id: 'haggai', name: 'Haggai', abbreviations: ['hag', 'hg']),
  Book(id: 'zechariah', name: 'Zechariah', abbreviations: ['zech', 'zec']),
  Book(id: 'malachi', name: 'Malachi', abbreviations: ['mal', 'ml']),
  Book(id: 'matthew', name: 'Matthew', abbreviations: ['matt', 'mat', 'mt']),
  Book(id: 'mark', name: 'Mark', abbreviations: ['mark', 'mrk', 'mk']),
  Book(id: 'luke', name: 'Luke', abbreviations: ['luke', 'lk', 'lu']),
  Book(id: 'john', name: 'John', abbreviations: ['john', 'jn', 'jo']),
  Book(id: 'acts', name: 'Acts', abbreviations: ['acts', 'ac']),
  Book(id: 'romans', name: 'Romans', abbreviations: ['rom', 'ro', 'rm']),
  Book(
    id: '1corinthians',
    name: '1 Corinthians',
    abbreviations: ['1cor', '1co', '1c', 'corinthians'],
  ),
  Book(
    id: '2corinthians',
    name: '2 Corinthians',
    abbreviations: ['2cor', '2co', '2c', 'corinthians'],
  ),
  Book(id: 'galatians', name: 'Galatians', abbreviations: ['gal', 'ga']),
  Book(id: 'ephesians', name: 'Ephesians', abbreviations: ['eph', 'ep']),
  Book(
    id: 'philippians',
    name: 'Philippians',
    abbreviations: ['phil', 'php', 'ph'],
  ),
  Book(id: 'colossians', name: 'Colossians', abbreviations: ['col']),
  Book(
    id: '1thessalonians',
    name: '1 Thessalonians',
    abbreviations: ['1thess', '1th', '1ts', 'thessalonians'],
  ),
  Book(
    id: '2thessalonians',
    name: '2 Thessalonians',
    abbreviations: ['2thess', '2th', '2ts', 'thessalonians'],
  ),
  Book(
    id: '1timothy',
    name: '1 Timothy',
    abbreviations: ['1tim', '1ti', '1t', 'timothy'],
  ),
  Book(
    id: '2timothy',
    name: '2 Timothy',
    abbreviations: ['2tim', '2ti', '2t', 'timothy'],
  ),
  Book(id: 'titus', name: 'Titus', abbreviations: ['titus', 'ti', 'tt']),
  Book(
    id: 'philemon',
    name: 'Philemon',
    abbreviations: ['philem', 'phlm', 'phile'],
  ),
  Book(id: 'hebrews', name: 'Hebrews', abbreviations: ['heb', 'he']),
  Book(id: 'james', name: 'James', abbreviations: ['james', 'jas', 'jm']),
  Book(
    id: '1peter',
    name: '1 Peter',
    abbreviations: ['1pet', '1pe', '1p', 'peter'],
  ),
  Book(
    id: '2peter',
    name: '2 Peter',
    abbreviations: ['2pet', '2pe', '2p', 'peter'],
  ),
  Book(
    id: '1john',
    name: '1 John',
    abbreviations: ['1john', '1jn', '1jo', '1j', 'john'],
  ),
  Book(
    id: '2john',
    name: '2 John',
    abbreviations: ['2john', '2jn', '2jo', '2j', 'john'],
  ),
  Book(
    id: '3john',
    name: '3 John',
    abbreviations: ['3john', '3jn', '3jo', '3j', 'john'],
  ),
  Book(id: 'jude', name: 'Jude', abbreviations: ['jude', 'jud', 'jd']),
  Book(id: 'revelation', name: 'Revelation', abbreviations: ['rev', 'rv']),
];

/// Chapter counts per book, canonical order, KJV.
const _chapterCounts = <String, int>{
  'genesis': 50,
  'exodus': 40,
  'leviticus': 27,
  'numbers': 36,
  'deuteronomy': 34,
  'joshua': 24,
  'judges': 21,
  'ruth': 4,
  '1samuel': 31,
  '2samuel': 24,
  '1kings': 22,
  '2kings': 25,
  '1chronicles': 29,
  '2chronicles': 36,
  'ezra': 10,
  'nehemiah': 13,
  'esther': 10,
  'job': 42,
  'psalms': 150,
  'proverbs': 31,
  'ecclesiastes': 12,
  'songofsolomon': 8,
  'isaiah': 66,
  'jeremiah': 52,
  'lamentations': 5,
  'ezekiel': 48,
  'daniel': 12,
  'hosea': 14,
  'joel': 3,
  'amos': 9,
  'obadiah': 1,
  'jonah': 4,
  'micah': 7,
  'nahum': 3,
  'habakkuk': 3,
  'zephaniah': 3,
  'haggai': 2,
  'zechariah': 14,
  'malachi': 4,
  'matthew': 28,
  'mark': 16,
  'luke': 24,
  'john': 21,
  'acts': 28,
  'romans': 16,
  '1corinthians': 16,
  '2corinthians': 13,
  'galatians': 6,
  'ephesians': 6,
  'philippians': 4,
  'colossians': 4,
  '1thessalonians': 5,
  '2thessalonians': 3,
  '1timothy': 6,
  '2timothy': 4,
  'titus': 3,
  'philemon': 1,
  'hebrews': 13,
  'james': 5,
  '1peter': 5,
  '2peter': 3,
  '1john': 5,
  '2john': 1,
  '3john': 1,
  'jude': 1,
  'revelation': 22,
};
