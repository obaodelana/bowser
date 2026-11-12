/// One verse row a keyword search matched: where the verse lives (source,
/// book, chapter, span) and how well it ranked. A value object — the row's
/// text never travels with the hit; hydration reads it from the target
/// translation's own database.
final class VerseHit {
  const VerseHit({
    required this.sourceId,
    required this.bookId,
    required this.chapter,
    required this.verseStart,
    required this.verseEnd,
    required this.score,
  }) : assert(verseEnd >= verseStart);

  /// The translation id the hit was found in (`d.source_id`).
  final String sourceId;

  final String bookId;
  final int chapter;

  /// The spanning row's first verse — hits keep spans intact, so a hit on
  /// a '1–2' row reports 1 here and 2 in [verseEnd].
  final int verseStart;
  final int verseEnd;

  /// bm25 score, lower is better.
  final double score;

  @override
  bool operator ==(Object other) =>
      other is VerseHit &&
      other.sourceId == sourceId &&
      other.bookId == bookId &&
      other.chapter == chapter &&
      other.verseStart == verseStart &&
      other.verseEnd == verseEnd;

  @override
  int get hashCode =>
      Object.hash(sourceId, bookId, chapter, verseStart, verseEnd);

  @override
  String toString() =>
      'VerseHit($sourceId $bookId $chapter:$verseStart-$verseEnd @$score)';
}
