/// The plain-mode FTS query builder and the snippet helper — pure, shared
/// by every index implementation (the io arm feeds SQL, the fake matches
/// tokens in Dart).
library;

/// The searchable tokens of a raw query: lowercase, split on whitespace,
/// punctuation-pruned. Tokens carry no FTS syntax — quoting happens in
/// [matchString], so a query can never inject operators.
List<String> tokensOf(String raw) {
  final tokens = raw
      .toLowerCase()
      .split(RegExp(r'\s+'))
      .map(
        (token) => token.replaceAll(
          RegExp(r'^[^\p{L}\p{N}]+|[^\p{L}\p{N}]+$', unicode: true),
          '',
        ),
      )
      .where((token) => token.isNotEmpty)
      .toList();
  // Digits are noise for verse *text*: chapter/verse numbers live in
  // reference anchors, not in passage prose. A number-only query has no
  // text to search.
  return [
    for (final token in tokens)
      if (!RegExp(r'^\d+$').hasMatch(token)) token,
  ];
}

/// The FTS5 `MATCH` string for [tokens]: every token double-quoted (an
/// escape against FTS syntax — 'and' stays a literal), ANDed, the final
/// token starred for live type-ahead. A single '*' applies prefix
/// completion to the whole phrase token.
///
/// Empty input answers null — the caller skips the query entirely rather
/// than feeding `MATCH ''` to FTS5 (a syntax error).
String? matchString(List<String> tokens) {
  if (tokens.isEmpty) return null;
  final quoted = [
    for (final (index, token) in tokens.indexed)
      // The final token carries the star for type-ahead: 'resurr' finds
      // 'resurrection' before it is finished.
      index == tokens.length - 1 ? '"$token"*' : '"$token"',
  ];
  return quoted.join(' ');
}

/// A naive first-occurrence snippet of [text] around the first of
/// [tokens] found — a quiet preview line, not a highlighter. Long texts
/// are windowed from the match; when no token matches, the opening window
/// stands in. Ellipses mark the window's edges, not the match.
String verseSnippet(String text, List<String> tokens, {int window = 56}) {
  final lower = text.toLowerCase();
  int? at;
  for (final token in tokens) {
    final found = lower.indexOf(token);
    if (found != -1) {
      at = found;
      break;
    }
  }
  final begin = at == null ? 0 : (at - window ~/ 4).clamp(0, text.length);
  final end = (begin + window).clamp(0, text.length);
  final head = text
      .substring(begin, end)
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();
  final prefix = begin > 0 ? '… ' : '';
  final suffix = end < text.length ? ' …' : '';
  return '$prefix$head$suffix';
}
