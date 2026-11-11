/// A parsed passage query: the leading book text plus optional chapter and
/// verse numbers, e.g. 'gen 2:7' parses to book 'gen', chapter 2, verse 7.
///
/// Pure parsing, no catalog or trie knowledge. The rules, in order:
/// - roman-numeral book prefixes (i, ii, iii) become digits;
/// - ':', '.', ',' and whitespace separate numbers interchangeably;
/// - digits before letters name the book ('1 sam 3' is the book '1 sam' at
///   chapter 3), digits after the book text are chapter and verse;
/// - a query of numbers only stays book text ('1' completes to the numbered
///   books);
/// - non-numeric tails ('23:1-6' ranges) are dropped for now.
///
/// [bookText] stays human-readable (lowercase letters, digits, spaces); the
/// trie index normalizes it further when matching.
final class PassageQuery {
  const PassageQuery({
    required this.raw,
    required this.bookText,
    this.chapter,
    this.verse,
  });

  final String raw;

  /// The leading book portion, lowercased; may be empty for a bare number.
  final String bookText;

  /// The chapter number, when one follows the book text.
  final int? chapter;

  /// The verse number, when one follows the chapter.
  final int? verse;

  factory PassageQuery.parse(String raw) {
    var text = raw.trim().toLowerCase();
    text = text.replaceFirstMapped(
      _romanPrefix,
      (match) => '${match.group(1)!.length}',
    );
    text = text.replaceAll(_separators, ' ');
    final tokens = text
        .split(_whitespace)
        .where((token) => token.isNotEmpty)
        .toList();
    final numbers = [
      for (final (index, token) in tokens.indexed)
        if (_number.hasMatch(token) && token.length < 5) index,
    ];

    // Numbers only ('1', '2 2'): the leading number may grow into a
    // numbered book name, so it stays book text.
    if (numbers.isNotEmpty && numbers.length == tokens.length) {
      return PassageQuery(raw: raw, bookText: tokens.join(' '));
    }
    // No numbers at all: the whole query is book text.
    if (numbers.isEmpty) {
      return PassageQuery(raw: raw, bookText: tokens.join(' '));
    }

    final leadingDigit = numbers.first == 0;
    if (leadingDigit) {
      // '1 sam 3': everything up to the chapter number names the book.
      // '2 the' (still no chapter): everything names the book so far.
      final hasChapter = numbers.length > 1;
      final bookEnd = hasChapter ? numbers[1] : tokens.length;
      return PassageQuery(
        raw: raw,
        bookText: tokens.sublist(0, bookEnd).join(' '),
        chapter: hasChapter ? int.tryParse(tokens[numbers[1]]) : null,
        verse: numbers.length > 2 ? int.tryParse(tokens[numbers[2]]) : null,
      );
    }

    // 'genesis 2:7': letters first, then chapter, then optional verse.
    return PassageQuery(
      raw: raw,
      bookText: tokens.sublist(0, numbers.first).join(' '),
      chapter: int.tryParse(tokens[numbers.first]),
      verse: numbers.length > 1 ? int.tryParse(tokens[numbers[1]]) : null,
    );
  }

  /// Whether the query carries anything to match against the catalog.
  bool get isEmpty => bookText.isEmpty && chapter == null;

  static final _romanPrefix = RegExp(r'^(i|ii|iii)(\b| )');
  static final _separators = RegExp(r'[:.,;·]');
  static final _whitespace = RegExp(r'\s+');
  static final _number = RegExp(r'^\d+$');
}
