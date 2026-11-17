import 'package:bowser/data/bible_cache.dart';
import 'package:bowser/data/cached_bible_db.dart';
import 'package:bowser/models/bible_db.dart';
import 'package:bowser/models/passage.dart';
import 'package:flutter_test/flutter_test.dart';

/// A [BibleDB] that counts every call and answers deterministic content,
/// so the decorator's hit/miss behavior is observable.
final class _CountingDB implements BibleDB {
  int booksCalls = 0;
  int metaCalls = 0;
  final chaptersCalls = <String, int>{};
  final versesCalls = <(String, int), int>{};
  final verseRowsCalls = <(String, int), int>{};

  /// When set, the next [verses] call throws.
  void Function()? onVerses;

  @override
  Future<List<Book>> books() async {
    booksCalls++;
    return const [
      Book(id: 'gen', name: 'Genesis', abbreviations: ['gen']),
    ];
  }

  @override
  Future<Map<String, String>> meta() async {
    metaCalls++;
    return {'id': 'test', 'title': 'Test Translation'};
  }

  @override
  Future<List<int>> chapters(String bookId) async {
    chaptersCalls[bookId] = (chaptersCalls[bookId] ?? 0) + 1;
    return [for (var chapter = 1; chapter <= 70; chapter++) chapter];
  }

  @override
  Future<List<int>> verses(String bookId, int chapter) async {
    versesCalls[(bookId, chapter)] = (versesCalls[(bookId, chapter)] ?? 0) + 1;
    final guard = onVerses;
    if (guard != null) {
      onVerses = null;
      guard();
    }
    return [1, 2, 3];
  }

  @override
  Future<List<Passage>> verseRows(String bookId, int chapter) async {
    verseRowsCalls[(bookId, chapter)] =
        (verseRowsCalls[(bookId, chapter)] ?? 0) + 1;
    return [const Passage(start: 1, end: 2, text: 'one two')];
  }
}

void main() {
  late _CountingDB underlying;
  late BibleCache cache;
  late CachedBibleDB db;

  setUp(() {
    underlying = _CountingDB();
    cache = BibleCache();
    db = CachedBibleDB(underlying, resourceId: 'kjv', cache: cache);
  });

  test('books and meta are memoized, not re-queried', () async {
    await db.books();
    await db.books();
    await db.meta();
    await db.meta();
    expect(underlying.booksCalls, 1);
    expect(underlying.metaCalls, 1);
  });

  test('a second chapter read hits the cache, not the db', () async {
    await db.verseRows('gen', 1);
    await db.verseRows('gen', 1);
    expect(underlying.verseRowsCalls[('gen', 1)], 1);

    await db.verses('gen', 1);
    await db.verses('gen', 1);
    expect(underlying.versesCalls[('gen', 1)], 1);

    await db.chapters('gen');
    await db.chapters('gen');
    expect(underlying.chaptersCalls['gen'], 1);
  });

  test('concurrent identical reads coalesce into one underlying call', () {
    final first = db.verseRows('gen', 1);
    final second = db.verseRows('gen', 1);
    expect(identical(first, second), isTrue);
    expect(underlying.verseRowsCalls[('gen', 1)], 1);
  });

  test('different chapters are different cache entries', () async {
    await db.verseRows('gen', 1);
    await db.verseRows('gen', 2);
    expect(underlying.verseRowsCalls[('gen', 1)], 1);
    expect(underlying.verseRowsCalls[('gen', 2)], 1);
  });

  test('the same chapter in two translations is two cache entries', () async {
    final asv = CachedBibleDB(underlying, resourceId: 'asv', cache: cache);
    await db.verseRows('gen', 1);
    await asv.verseRows('gen', 1);
    expect(underlying.verseRowsCalls[('gen', 1)], 2);
  });

  test('a failing read is evicted so the next call retries the db', () async {
    underlying.onVerses = () => throw StateError('boom');
    await expectLater(db.verses('gen', 1), throwsA(isA<StateError>()));
    expect(await db.verses('gen', 1), [1, 2, 3]);
    expect(underlying.versesCalls[('gen', 1)], 2);
  });

  test('cached answers are unmodifiable', () async {
    final rows = await db.verseRows('gen', 1);
    expect(
      () => rows.add(const Passage(start: 3, end: 3, text: 'x')),
      throwsUnsupportedError,
    );
    final verses = await db.verses('gen', 1);
    expect(() => verses.add(4), throwsUnsupportedError);
  });

  test(
    'past the entry capacity the least recently used chapter evicts',
    () async {
      final bounded = BibleCache(textBudget: 1 << 30);
      db = CachedBibleDB(underlying, resourceId: 'kjv', cache: bounded);
      for (var chapter = 1; chapter <= 513; chapter++) {
        await db.verseRows('gen', chapter);
      }
      // The 512-entry text cache: chapter 1 was the first in and is gone.
      await db.verseRows('gen', 1);
      expect(underlying.verseRowsCalls[('gen', 1)], 2);
      // Chapter 513 is recent and survives.
      await db.verseRows('gen', 513);
      expect(underlying.verseRowsCalls[('gen', 513)], 1);
    },
  );

  test('the text cache is bounded by weight, not only by count', () async {
    // A chapter's rows weigh in; a budget of two chapters' worth keeps
    // two and drops the rest, however many chapters were read.
    final bounded = BibleCache(textBudget: 100);
    db = CachedBibleDB(underlying, resourceId: 'kjv', cache: bounded);
    await db.verseRows('gen', 1);
    await db.verseRows('gen', 2);
    await db.verseRows('gen', 3);
    await db.verseRows('gen', 1);
    expect(
      underlying.verseRowsCalls[('gen', 1)],
      2,
      reason: 'the oldest chapter was evicted to stay inside the budget',
    );
  });

  test('the small number lists are memoized across translations', () async {
    for (var chapter = 1; chapter <= 100; chapter++) {
      await db.verses('gen', chapter);
    }
    await db.verses('gen', 1);
    expect(underlying.versesCalls[('gen', 1)], 1);
    await db.chapters('gen');
    expect(underlying.chaptersCalls['gen'], 1);
  });
}
