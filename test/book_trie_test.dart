import 'package:bowser/data/book_trie.dart';
import 'package:bowser/data/fake_bible_db.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final db = FakeBibleDB();
  late BookIndex index;

  setUp(() {
    index = BookIndex(db.books());
  });

  test('prefixes complete to books across names and abbreviations', () {
    expect(index.matching('gen').map((book) => book.id), ['genesis']);
    expect(index.matching('gn').map((book) => book.id), ['genesis']);
    expect(index.matching('ps').first.id, 'psalms');
    expect(index.matching('jn').map((book) => book.id), ['john']);
  });

  test('bare names surface both volumes of split books', () {
    expect(index.matching('samuel').map((book) => book.id), [
      '1samuel',
      '2samuel',
    ]);
    expect(index.matching('kings').map((book) => book.id), [
      '1kings',
      '2kings',
    ]);
  });

  test('john completes to the gospel and its epistles', () {
    expect(
      index.matching('john').map((book) => book.id),
      containsAllInOrder(['john', '1john']),
    );
  });

  test('an exact match outranks longer partials', () {
    // 'jo' matches job, joel, john, joshua; shortest names come first.
    expect(
      index.matching('jo').map((book) => book.id),
      containsAllInOrder(['job', 'joel']),
    );
  });

  test('misspellings complete to nothing', () {
    expect(index.matching('generis'), isEmpty);
    expect(index.matching(''), isEmpty);
  });

  test('the fake catalog carries real chapter bounds', () {
    expect(db.chapters('genesis').length, 50);
    expect(db.chapters('psalms').length, 150);
    expect(db.chapters('revelation').last, 22);
    expect(db.chapters('narnia'), isEmpty);
  });

  test('verse bounds exist for every chapter, real text where loaded', () {
    expect(db.verses('genesis', 2), isNotEmpty);
    expect(db.verses('genesis', 51), isEmpty);
    expect(db.verses('narnia', 1), isEmpty);
    // Loaded chapters bound at their shipped text.
    final john1 = db.verses('john', 1);
    expect(john1.first, 1);
    expect(john1, everyElement(inExclusiveRange(0, 15)));
    expect(db.verseText('john', 1)[1], contains('In the beginning'));
    expect(db.verseText('genesis', 2), isEmpty);
  });
}
