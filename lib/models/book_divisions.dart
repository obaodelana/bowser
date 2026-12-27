import 'bible_db.dart';

/// Broad canonical testament grouping used by the full-screen reference
/// selector (desktop two-column split and mobile segmented switch).
enum Testament { oldTestament, newTestament }

/// Literary divisions displayed as section headings in the canonical book
/// index. Prophets are split into Major and Minor Prophets, and Epistles into
/// Pauline and General Epistles.
enum BookDivision {
  law('Law', Testament.oldTestament),
  history('History', Testament.oldTestament),
  poetry('Poetry & Wisdom', Testament.oldTestament),
  majorProphets('Major Prophets', Testament.oldTestament),
  minorProphets('Minor Prophets', Testament.oldTestament),
  deuterocanon('Deuterocanon', Testament.oldTestament),
  gospelsAndActs('Gospels & Acts', Testament.newTestament),
  paulineEpistles('Pauline Epistles', Testament.newTestament),
  generalEpistles('General Epistles', Testament.newTestament),
  apocalyptic('Apocalyptic', Testament.newTestament),
  other('Other', Testament.oldTestament);

  const BookDivision(this.label, this.testament);

  final String label;
  final Testament testament;
}

/// One non-empty division of books in the active translation's canonical order.
final class BookDivisionGroup {
  const BookDivisionGroup({required this.division, required this.books});

  final BookDivision division;
  final List<Book> books;
}

const _bookDivisions = <String, BookDivision>{
  // Law (Pentateuch)
  'gen': BookDivision.law,
  'exod': BookDivision.law,
  'lev': BookDivision.law,
  'num': BookDivision.law,
  'deut': BookDivision.law,
  // History
  'josh': BookDivision.history,
  'judg': BookDivision.history,
  'ruth': BookDivision.history,
  '1sam': BookDivision.history,
  '2sam': BookDivision.history,
  '1kgs': BookDivision.history,
  '2kgs': BookDivision.history,
  '1chr': BookDivision.history,
  '2chr': BookDivision.history,
  'ezra': BookDivision.history,
  'neh': BookDivision.history,
  'esth': BookDivision.history,
  // Poetry & Wisdom
  'job': BookDivision.poetry,
  'ps': BookDivision.poetry,
  'prov': BookDivision.poetry,
  'eccl': BookDivision.poetry,
  'song': BookDivision.poetry,
  // Major Prophets
  'isa': BookDivision.majorProphets,
  'jer': BookDivision.majorProphets,
  'lam': BookDivision.majorProphets,
  'ezek': BookDivision.majorProphets,
  'dan': BookDivision.majorProphets,
  // Minor Prophets
  'hos': BookDivision.minorProphets,
  'joel': BookDivision.minorProphets,
  'amos': BookDivision.minorProphets,
  'obad': BookDivision.minorProphets,
  'jonah': BookDivision.minorProphets,
  'mic': BookDivision.minorProphets,
  'nah': BookDivision.minorProphets,
  'hab': BookDivision.minorProphets,
  'zeph': BookDivision.minorProphets,
  'hag': BookDivision.minorProphets,
  'zech': BookDivision.minorProphets,
  'mal': BookDivision.minorProphets,
  // Deuterocanon / Apocrypha
  'tob': BookDivision.deuterocanon,
  'jdt': BookDivision.deuterocanon,
  'addesth': BookDivision.deuterocanon,
  'wis': BookDivision.deuterocanon,
  'sir': BookDivision.deuterocanon,
  'bar': BookDivision.deuterocanon,
  'epjer': BookDivision.deuterocanon,
  'prazar': BookDivision.deuterocanon,
  'sus': BookDivision.deuterocanon,
  'bel': BookDivision.deuterocanon,
  '1macc': BookDivision.deuterocanon,
  '2macc': BookDivision.deuterocanon,
  '1esd': BookDivision.deuterocanon,
  '2esd': BookDivision.deuterocanon,
  'prman': BookDivision.deuterocanon,
  // Gospels & Acts
  'matt': BookDivision.gospelsAndActs,
  'mark': BookDivision.gospelsAndActs,
  'luke': BookDivision.gospelsAndActs,
  'john': BookDivision.gospelsAndActs,
  'acts': BookDivision.gospelsAndActs,
  // Pauline Epistles
  'rom': BookDivision.paulineEpistles,
  '1cor': BookDivision.paulineEpistles,
  '2cor': BookDivision.paulineEpistles,
  'gal': BookDivision.paulineEpistles,
  'eph': BookDivision.paulineEpistles,
  'phil': BookDivision.paulineEpistles,
  'col': BookDivision.paulineEpistles,
  '1thess': BookDivision.paulineEpistles,
  '2thess': BookDivision.paulineEpistles,
  '1tim': BookDivision.paulineEpistles,
  '2tim': BookDivision.paulineEpistles,
  'titus': BookDivision.paulineEpistles,
  'phlm': BookDivision.paulineEpistles,
  // General Epistles
  'heb': BookDivision.generalEpistles,
  'jas': BookDivision.generalEpistles,
  '1pet': BookDivision.generalEpistles,
  '2pet': BookDivision.generalEpistles,
  '1john': BookDivision.generalEpistles,
  '2john': BookDivision.generalEpistles,
  '3john': BookDivision.generalEpistles,
  'jude': BookDivision.generalEpistles,
  // Apocalyptic
  'rev': BookDivision.apocalyptic,
};

/// Resolves the canonical [BookDivision] for [bookId].
BookDivision bookDivisionFor(String bookId) =>
    _bookDivisions[bookId] ?? BookDivision.other;

/// Resolves the [Testament] for [bookId].
Testament bookTestamentFor(String bookId) => bookDivisionFor(bookId).testament;

/// Singular/editorial category label for a single book (e.g. `Gospel`,
/// `Major Prophet`, `Pauline Epistle`). Used for both the Bible tab eyebrow
/// subtitle and the reference selector's selected-book hero.
String bookHeroGenreLabel(String bookId) {
  if (bookId == 'acts') return 'History';
  return switch (bookDivisionFor(bookId)) {
    BookDivision.law => 'Law',
    BookDivision.history => 'History',
    BookDivision.poetry => 'Poetry & Wisdom',
    BookDivision.majorProphets => 'Major Prophet',
    BookDivision.minorProphets => 'Minor Prophet',
    BookDivision.deuterocanon => 'Deuterocanon',
    BookDivision.gospelsAndActs => 'Gospel',
    BookDivision.paulineEpistles => 'Pauline Epistle',
    BookDivision.generalEpistles => 'General Epistle',
    BookDivision.apocalyptic => 'Apocalyptic',
    BookDivision.other => 'Book',
  };
}

/// Subtitle shown in the Bible reading tab's chapter eyebrow: the book's
/// literary category for known canonical books, falling back to [Book.name]
/// for uncategorized books.
String bookCategorySubtitle(Book book) =>
    bookDivisionFor(book.id) == BookDivision.other
    ? book.name
    : bookHeroGenreLabel(book.id);

/// Groups [books] into ordered Old and New Testament literary divisions,
/// preserving the translation's own book ordering within each division.
({List<BookDivisionGroup> oldTestament, List<BookDivisionGroup> newTestament})
groupBooksByDivision(List<Book> books) {
  final buckets = <BookDivision, List<Book>>{};
  for (final book in books) {
    final division = bookDivisionFor(book.id);
    (buckets[division] ??= <Book>[]).add(book);
  }
  final ot = <BookDivisionGroup>[];
  final nt = <BookDivisionGroup>[];
  for (final division in BookDivision.values) {
    final list = buckets[division];
    if (list == null || list.isEmpty) continue;
    final group = BookDivisionGroup(
      division: division,
      books: List.unmodifiable(list),
    );
    if (division.testament == Testament.oldTestament) {
      ot.add(group);
    } else {
      nt.add(group);
    }
  }
  return (oldTestament: ot, newTestament: nt);
}
