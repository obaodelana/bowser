import 'package:bowser/domain/models/passage_query.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('parses book names alone', () {
    final query = PassageQuery.parse('  Genesis ');
    expect(query.bookText, 'genesis');
    expect(query.chapter, isNull);
    expect(query.verse, isNull);
  });

  test('parses book, chapter and verse across separators', () {
    for (final raw in ['gen 2:7', 'gen 2.7', 'gen 2 : 7', 'GEN 2:7']) {
      final query = PassageQuery.parse(raw);
      expect(query.bookText, 'gen', reason: raw);
      expect(query.chapter, 2, reason: raw);
      expect(query.verse, 7, reason: raw);
    }
  });

  test('parses a chapter without a verse', () {
    for (final raw in ['genesis 2', 'genesis 2:', 'genesis 2.']) {
      final query = PassageQuery.parse(raw);
      expect(query.bookText, 'genesis', reason: raw);
      expect(query.chapter, 2, reason: raw);
      expect(query.verse, isNull, reason: raw);
    }
  });

  test('a number opening the query names the book', () {
    final query = PassageQuery.parse('1 sam 3');
    expect(query.bookText, '1 sam');
    expect(query.chapter, 3);
    expect(query.verse, isNull);
  });

  test('numbered book with verse', () {
    final query = PassageQuery.parse('1 cor 13:4');
    expect(query.bookText, '1 cor');
    expect(query.chapter, 13);
    expect(query.verse, 4);
  });

  test('an unfinished numbered book stays book text', () {
    final query = PassageQuery.parse('2 the');
    expect(query.bookText, '2 the');
    expect(query.chapter, isNull);

    final bare = PassageQuery.parse('1');
    expect(bare.bookText, '1');
    expect(bare.chapter, isNull);
  });

  test('roman-numeral prefixes become digits', () {
    final query = PassageQuery.parse('I kgs 3');
    expect(query.bookText, '1 kgs');
    expect(query.chapter, 3);
  });

  test('range tails are dropped for now', () {
    final query = PassageQuery.parse('psalm 23:1-6');
    expect(query.bookText, 'psalm');
    expect(query.chapter, 23);
    expect(query.verse, isNull);
  });

  test('free text is book text the engine must reject', () {
    final query = PassageQuery.parse('in the beginning');
    expect(query.bookText, 'in the beginning');
    expect(query.chapter, isNull);
    expect(query.isEmpty, isFalse);
  });

  test('an empty query is empty', () {
    expect(PassageQuery.parse('   ').isEmpty, isTrue);
    expect(PassageQuery.parse('').isEmpty, isTrue);
  });
}
