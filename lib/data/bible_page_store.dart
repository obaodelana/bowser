import '../models/bible_db.dart';
import '../models/page_store.dart';
import '../models/passage.dart';
import '../models/tab.dart';
import '../models/tab_page.dart';
import 'fixtures.dart';

/// Resolves study tabs into pages through the translation registry: a bible
/// tab reads its chapter from its own translation (`tab.resourceId`), the
/// commentary sample still ships as a fixture until commentary content is
/// selected. Unresolvable references yield null and fall through to the
/// new-tab state.
final class BiblePageStore implements PageStore {
  BiblePageStore({required this.dbFor});

  /// Resolves a tab's `resourceId` to its translation database, or null
  /// when the translation is unknown.
  final Future<BibleDB?> Function(String resourceId) dbFor;

  @override
  Future<TabPage?> pageFor(StudyTab tab) async {
    final location = tab.location;
    if (location == null) return null;
    if (tab.kind == StudyTabKind.commentary) {
      // The sample commentary page ships with the preview; it is anchored
      // to John 1 and nothing else.
      return tab.resourceId == 'matthew-henry' && _isJohn1(location)
          ? pages['commentary']
          : null;
    }
    final db = await dbFor(tab.resourceId);
    if (db == null) return null;
    final books = await db.books();
    final book = books.where((book) => book.id == location.bookId).firstOrNull;
    if (book == null) return null;
    final meta = await db.meta();
    String? attribution(String? value) =>
        value == null || value.isEmpty ? null : value;
    final sourceTitle = attribution(meta['title']);
    final sourceLicense = attribution(meta['license']);
    final text = await db.verseText(book.id, location.chapter);
    if (text.isEmpty) {
      // A known book whose chapter the translation does not carry — a
      // partial file. The honest placeholder, never a throw.
      return _placeholderPage(book, tab.title, sourceTitle, sourceLicense);
    }
    final verses = text.keys.toList()..sort();
    return TabPage(
      title: tab.title,
      subtitle: book.name,
      sourceTitle: sourceTitle,
      sourceLicense: sourceLicense,
      passages: [
        for (final verse in verses)
          Passage(start: verse, end: verse, text: text[verse]!),
      ],
    );
  }

  bool _isJohn1(Location location) =>
      location.bookId == 'john' && location.chapter == 1;
}

TabPage _placeholderPage(
  Book book,
  String title,
  String? sourceTitle,
  String? sourceLicense,
) => TabPage(
  title: title,
  subtitle: book.name,
  sourceTitle: sourceTitle,
  sourceLicense: sourceLicense,
  passages: const [
    Passage(
      start: 1,
      end: 1,
      text: 'Content for this chapter is not loaded in this preview.',
    ),
  ],
);
