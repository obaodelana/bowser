import 'package:bowser/data/book_trie.dart';
import 'package:bowser/data/fake_bible_db.dart';
import 'package:bowser/data/passage_suggester.dart';
import 'package:bowser/models/search_history.dart';
import 'package:bowser/models/tab.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late PassageSuggester suggester;

  setUp(() async {
    suggester = PassageSuggester(
      db: const FakeBibleDB(),
      index: BookIndex(await const FakeBibleDB().books()),
    );
  });

  test('an empty query shows nothing without history', () async {
    expect(await suggester.suggest(''), isEmpty);
  });

  test('an empty query shows recent searches with counts', () async {
    final history = SearchHistory().record(
      const StudyTab(
        title: 'Genesis 2',
        kind: StudyTabKind.bible,
        resourceId: 'kjv',
        location: Location(bookId: 'gen', chapter: 2),
      ),
      DateTime(2026),
    );
    final rows = await suggester.suggest('', history: history);
    expect(rows.single.label, 'Genesis 2');
    expect(rows.single.detail, '1 search');
    expect(rows.single.anchor!.location!.chapter, 2);
  });

  test('history rows re-target the chosen translation', () async {
    // The suggester always serves the user's chosen translation; the
    // recorded one is provenance, not the one to open next.
    final asvDb = const FakeBibleDB(resourceId: 'asv');
    final retargeted = PassageSuggester(
      db: asvDb,
      index: BookIndex(await asvDb.books()),
      resourceId: 'asv',
    );
    final history = SearchHistory().record(
      const StudyTab(
        title: 'Genesis 2',
        kind: StudyTabKind.bible,
        resourceId: 'kjv',
        location: Location(bookId: 'gen', chapter: 2),
      ),
      DateTime(2026),
    );

    // Recents: the row keeps its hit count but opens in the chosen
    // translation.
    final recents = await retargeted.suggest('', history: history);
    expect(recents.single.label, 'Genesis 2');
    expect(recents.single.detail, '1 search');
    expect(recents.single.anchor!.resourceId, 'asv');

    // Book-stage history rows: same re-target.
    final staged = await retargeted.suggest('gen', history: history);
    expect(staged.first.label, 'Genesis 2');
    expect(staged.first.detail, '1 search');
    expect(staged.first.anchor!.resourceId, 'asv');
  });

  test('book queries open the first chapters, no bare book row', () async {
    final rows = await suggester.suggest('gen');
    expect(rows.map((row) => row.label), [
      'Genesis 1',
      'Genesis 2',
      'Genesis 3',
      'Genesis 4',
      'Genesis 5',
    ]);
    final anchor = rows.first.anchor!;
    expect(anchor.location!.bookId, 'gen');
    expect(anchor.location!.chapter, 1);
    expect(anchor.location!.verse, 1);
    expect(anchor.title, 'Genesis 1 KJV');
  });

  test(
    'book queries surface history chapters, generated rows dedupe',
    () async {
      final history = SearchHistory().record(
        const StudyTab(
          title: 'Genesis 2',
          kind: StudyTabKind.bible,
          resourceId: 'kjv',
          location: Location(bookId: 'gen', chapter: 2),
        ),
        DateTime(2026),
      );
      final rows = await suggester.suggest('gen', history: history);
      expect(rows.map((row) => row.label), [
        'Genesis 2',
        'Genesis 1',
        'Genesis 3',
        'Genesis 4',
        'Genesis 5',
      ], reason: 'history ranks first; generated rows skip covered chapters');
      expect(rows.first.detail, '1 search');
    },
  );

  test('short prefixes show every matching book with a chapter', () async {
    final rows = await suggester.suggest('jo');
    // 'jo' is one of John's abbreviations, so John ranks first; the rest
    // follow by name length. The shared 'john' alias drags 1–3 John in
    // as well. Every matched book shows chapter 1 before chapter 2 of
    // any book; one-chapter books (2–3 John) end with their first, and
    // the global cap trims the third level partway.
    expect(rows.map((row) => row.label), [
      'John 1',
      'Job 1',
      'Joel 1',
      'Jonah 1',
      '1 John 1',
      '2 John 1',
      '3 John 1',
      'Joshua 1',
      'John 2',
      'Job 2',
      'Joel 2',
      'Jonah 2',
      '1 John 2',
      'Joshua 2',
      'John 3',
      'Job 3',
      'Joel 3',
      'Jonah 3',
      '1 John 3',
      'Joshua 3',
    ]);
  });

  test('chapter queries complete by number prefix', () async {
    final rows = await suggester.suggest('genesis 2');
    expect(rows.first.label, 'Genesis 2');
    expect(rows.map((row) => row.label), contains('Genesis 20'));
    expect(rows.map((row) => row.label), contains('Genesis 21'));
    // The prefix family caps at ten rows: 2, then 20 through 28.
    expect(rows, hasLength(10));
  });

  test('chapter rows know their verse bounds', () async {
    final rows = await suggester.suggest('genesis 2');
    final chapter = rows.firstWhere((row) => row.label == 'Genesis 2');
    final verses = await suggester.db.verses('gen', 2);
    expect(chapter.detail, '${verses.length} verses');
  });

  test('verse queries complete within the chapter bound', () async {
    final rows = await suggester.suggest('genesis 2:1');
    expect(rows.first.label, 'Genesis 2:1');
    expect(rows.first.detail, 'KJV');
    // Verse-1 anchors are chapter tops, so the anchor itself is chapter-level.
    expect(rows.first.anchor!.title, 'Genesis 2 KJV');
    // Prefix completion reaches multi-digit verses too.
    final verses = await suggester.db.verses('gen', 2);
    if (verses.last >= 10) {
      expect(
        (await suggester.suggest('genesis 2:1')).map((row) => row.label),
        contains('Genesis 2:10'),
      );
    }
  });

  test('verse rows anchor their tab at chapter-granular titles', () async {
    final rows = await suggester.suggest('genesis 2:3');
    final anchor = rows.firstWhere((row) => row.label == 'Genesis 2:3').anchor!;
    // The menu row names the verse, but the anchor names the chapter (and
    // its translation): the tab menu and page header drop the verse, the
    // location keeps it so the reading view scrolls to it.
    expect(anchor.title, 'Genesis 2 KJV');
    expect(anchor.location!.verse, 3);
  });

  test('long verse prefix families cap their rows too', () async {
    // Psalms 119 has well over twenty mock verses, so the '1' family
    // (1, 10, 11, …) overflows the per-stage cap.
    final rows = await suggester.suggest('psalms 119:1');
    expect(rows, hasLength(10));
    expect(rows.first.label, 'Psalms 119:1');
  });

  test('huge chapter prefix families cap their rows', () async {
    // 'psalms 2' prefix-matches 62 chapters (2, 20–29, 200–250); the menu
    // shows the first ten and never a three-digit chapter.
    final rows = await suggester.suggest('psalms 2');
    expect(rows, hasLength(10));
    expect(rows.first.label, 'Psalms 2');
    expect(rows.map((row) => row.label), contains('Psalms 20'));
    expect(rows.map((row) => row.label), isNot(contains('Psalms 200')));
  });

  test('out-of-range chapters answer with a bound hint', () async {
    final rows = await suggester.suggest('genesis 51');
    expect(rows, hasLength(1));
    expect(rows.single.anchor, isNull);
    expect(rows.single.detail, 'Genesis has 50 chapters');
  });

  test('out-of-range verses answer with a bound hint', () async {
    final rows = await suggester.suggest('genesis 2:99');
    expect(rows, hasLength(1));
    expect(
      rows.single.detail,
      'Genesis 2 has ${(await suggester.db.verses('gen', 2)).length} verses',
    );
  });

  test('misspellings answer with a no-match hint', () async {
    final rows = await suggester.suggest('generis');
    expect(rows.single.anchor, isNull);
    expect(rows.single.detail, 'No matching book');
  });

  test('history hits rank their rows first', () async {
    final history = SearchHistory()
        .record(
          const StudyTab(
            title: 'John 3',
            kind: StudyTabKind.bible,
            resourceId: 'kjv',
            location: Location(bookId: 'john', chapter: 3),
          ),
          DateTime(2026),
        )
        .record(
          const StudyTab(
            title: 'John 3',
            kind: StudyTabKind.bible,
            resourceId: 'kjv',
            location: Location(bookId: 'john', chapter: 3),
          ),
          DateTime(2026, 1, 2),
        );
    final rows = await suggester.suggest('john 3', history: history);
    expect(rows.first.label, 'John 3');
    expect(rows.first.hits, 2);
    expect(rows.first.detail, '2 searches');
  });

  // Regression for issue #12: history hits (`John 10`, `3 John 1`) used to
  // bury the exact `John 1` row in third place. The exact parsed reference
  // must outrank history; history still orders the remaining rows.
  test('exact reference outranks history hits', () async {
    StudyTab tabFor(String bookId, int chapter) => StudyTab(
      title: '$bookId $chapter',
      kind: StudyTabKind.bible,
      resourceId: 'kjv',
      location: Location(bookId: bookId, chapter: chapter),
    );
    final history = SearchHistory()
        .record(tabFor('john', 10), DateTime(2026))
        .record(tabFor('john', 1), DateTime(2026, 1, 2))
        .record(tabFor('3john', 1), DateTime(2026, 1, 3));
    final rows = await suggester.suggest('john 1', history: history);
    expect(rows.first.label, 'John 1');
    expect(rows.first.anchor?.location?.bookId, 'john');
    expect(rows.first.anchor?.location?.chapter, 1);
  });

  test('cross-translation history entries dedupe by (bookId, chapter) and aggregate hits', () async {
    StudyTab tabFor(String resourceId, String bookId, int chapter) => StudyTab(
      title: '$bookId $chapter ${resourceId.toUpperCase()}',
      kind: StudyTabKind.bible,
      resourceId: resourceId,
      location: Location(bookId: bookId, chapter: chapter),
    );

    // Six entries covering 5 distinct chapters: John 1 appears in both BAB
    // (2 hits) and KJV (1 hit).
    final history = SearchHistory()
        .record(tabFor('kjv', 'gen', 1), DateTime(2026, 1, 1))
        .record(tabFor('kjv', 'exod', 1), DateTime(2026, 1, 2))
        .record(tabFor('kjv', 'ps', 23), DateTime(2026, 1, 3))
        .record(tabFor('kjv', 'rom', 8), DateTime(2026, 1, 4))
        .record(tabFor('bab', 'john', 1), DateTime(2026, 1, 5))
        .record(tabFor('bab', 'john', 1), DateTime(2026, 1, 6))
        .record(tabFor('kjv', 'john', 1), DateTime(2026, 1, 7));

    // Empty query: deduplicates before capping at 5, so Genesis 1 still
    // fits and John 1 appears once with combined 3 searches.
    final recents = await suggester.suggest('', history: history);
    expect(recents.map((r) => r.label), [
      'John 1',
      'Romans 8',
      'Psalms 23',
      'Exodus 1',
      'Genesis 1',
    ]);
    expect(recents.first.hits, 3);
    expect(recents.first.detail, '3 searches');

    // Book-prefix stage: John 1 also appears once with combined hits.
    final bookRows = await suggester.suggest('john', history: history);
    final john1Rows = bookRows.where((r) => r.label == 'John 1').toList();
    expect(john1Rows, hasLength(1));
    expect(john1Rows.single.hits, 3);
    expect(john1Rows.single.detail, '3 searches');
  });
}
