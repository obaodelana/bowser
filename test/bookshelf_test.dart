import 'package:bowser/data/bookshelf.dart';
import 'package:bowser/data/fake_bible_db.dart';
import 'package:bowser/models/bible_db.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('the walk steps inside a book, nearest chapter first', () async {
    final shelf = await loadBookshelf(const FakeBibleDB());
    expect(shelf.previous('ps', 23), ('ps', 22));
    expect(shelf.next('ps', 23), ('ps', 24));
    expect(shelf.previous('ps', 1), ('job', 42), reason: 'crosses to Job');
    expect(shelf.next('job', 42), (
      'ps',
      1,
    ), reason: 'a book end steps into the next book first');
  });

  test('the extremes answer nothing', () async {
    final shelf = await loadBookshelf(const FakeBibleDB());
    expect(shelf.previous('gen', 1), isNull);
    expect(shelf.next('rev', 22), isNull);
  });

  test('gaps keep their shape: only carried chapters are walked', () async {
    final shelf = Bookshelf(
      [
        const Book(id: 'a', name: 'Alpha', abbreviations: []),
        const Book(id: 'b', name: 'Beta', abbreviations: []),
      ],
      {
        'a': [1, 3],
        'b': [2],
      },
    );
    expect(shelf.next('a', 1), ('a', 3), reason: 'skips the missing chapter 2');
    expect(shelf.previous('b', 2), ('a', 3));
    expect(shelf.next('a', 3), ('b', 2));
    expect(shelf.previous('a', 1), isNull);
    expect(shelf.next('b', 2), isNull);
  });

  test('books without chapters are stepped over', () async {
    final shelf = Bookshelf(
      [
        const Book(id: 'a', name: 'Alpha', abbreviations: []),
        const Book(id: 'empty', name: 'Empty', abbreviations: []),
        const Book(id: 'b', name: 'Beta', abbreviations: []),
      ],
      {
        'a': [1],
        'b': [1],
      },
    );
    expect(shelf.next('a', 1), ('b', 1));
    expect(shelf.previous('b', 1), ('a', 1));
  });
}
