import 'package:drift/drift.dart';

part 'translation_database.g.dart';

/// The canonical schema every published translation file follows. One file
/// holds one translation; the translation id lives in the `meta` table and
/// in the file name, not in the rows. The publishing tool
/// (`tool/publish_translation.dart`) emits exactly this schema from the
/// source translation databases.
@DataClassName('BookRow')
class Books extends Table {
  /// The app's book id ('genesis', '1samuel') — matches `Location.bookId`.
  TextColumn get bookId => text()();

  /// The book's display name ('Genesis').
  TextColumn get name => text()();

  /// Canonical position, 1-based.
  IntColumn get bookOrder => integer()();

  /// The USFM code ('Gen', '1Sam') the source files key verses by.
  TextColumn get usfm => text()();

  @override
  Set<Column> get primaryKey => {bookId};
}

@DataClassName('VerseRow')
class Verses extends Table {
  TextColumn get bookId => text()();

  IntColumn get chapter => integer()();

  /// First verse the row's text covers.
  IntColumn get verseStart => integer()();

  /// Last verse the row's text covers; equals [verseStart] for a single
  /// verse. One row carries its text once — verses inside a span are not
  /// duplicated.
  IntColumn get verseEnd => integer()();

  TextColumn get body => text()();

  @override
  Set<Column> get primaryKey => {bookId, chapter, verseStart};
}

/// Self-describing metadata: id, title, language, versification, license,
/// build date and content hash. Read by the translation registry without
/// opening the verses.
@DataClassName('MetaRow')
class Meta extends Table {
  TextColumn get metaKey => text()();

  TextColumn get metaValue => text()();

  @override
  Set<Column> get primaryKey => {metaKey};
}

@DriftDatabase(tables: [Books, Verses, Meta])
class TranslationDatabase extends _$TranslationDatabase {
  TranslationDatabase(super.e);

  @override
  int get schemaVersion => 3;
}
