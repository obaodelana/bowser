import 'package:bowser/data/search/fts_query.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('tokensOf lowercases, prunes punctuation, drops pure digits', () {
    expect(tokensOf('In the Beginning'), ['in', 'the', 'beginning']);
    expect(tokensOf('“love,” — surely!'), ['love', 'surely']);
    // Chapter/verse digits belong to references, not verse prose.
    expect(tokensOf('psalm 23'), ['psalm']);
    expect(tokensOf('23'), isEmpty);
    expect(tokensOf('1 cor 13 4'), ['cor']);
    expect(tokensOf(''), isEmpty);
  });

  test('tokensOf strips the quotes that would break FTS quoting', () {
    expect(tokensOf('say "hello"'), ['say', 'hello']);
  });

  test('matchString quotes, ANDs, and stars the final token', () {
    expect(matchString(['in', 'the', 'begin']), '"in" "the" "begin"*');
    // Quoting neutralizes FTS operators: 'AND' stays a literal token.
    expect(matchString(['and']), '"and"*');
    expect(matchString(['not', 'a', 'phrase']), '"not" "a" "phrase"*');
    expect(matchString([]), isNull);
  });

  test('the snippet windows around the first token occurrence', () {
    const text =
        'In the beginning God created the heaven and the earth. '
        'And the earth was without form, and void.';
    final snippet = verseSnippet(text, ['beginning']);
    expect(snippet, contains('beginning'));
    expect(snippet, isNot(startsWith('…')));
    final missed = verseSnippet(text, ['shepherd'], window: 10);
    expect(missed, endsWith(' …'));
    final tail = verseSnippet(text, ['void'], window: 24);
    expect(tail, startsWith('… '));
    expect(tail, contains('void'));
    expect(
      tail,
      isNot(endsWith(' …')),
      reason: 'the window ends with the text',
    );
  });
}
