import 'package:bowser/data/book_trie.dart';
import 'package:bowser/data/fake_bible_db.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late BookIndex index;

  setUp(() async {
    index = BookIndex(await const FakeBibleDB().books());
  });

  test('prefixes complete to books across names and abbreviations', () {
    expect(index.matching('gen').map((book) => book.id), ['gen']);
    expect(index.matching('gn').map((book) => book.id), ['gen']);
    expect(index.matching('ps').first.id, 'ps');
    expect(index.matching('jn').map((book) => book.id), ['john']);
  });

  test('bare names surface both volumes of split books', () {
    expect(index.matching('samuel').map((book) => book.id), ['1sam', '2sam']);
    expect(index.matching('kings').map((book) => book.id), ['1kgs', '2kgs']);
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
}
