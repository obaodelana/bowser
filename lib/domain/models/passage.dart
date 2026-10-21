/// A verse or an inclusive range of verses, with its text content.
final class Passage {
  const Passage({
    required this.verseStart,
    required this.verseEnd,
    required this.text,
    this.heading,
  }) : assert(verseStart > 0),
       assert(verseEnd >= verseStart);

  /// The first verse covered, counted within the containing chapter.
  final int verseStart;

  /// The last verse covered, inclusive; equals [verseStart] for a single verse.
  final int verseEnd;

  final String text;

  /// An optional section heading shown before the text, as in commentaries
  /// and prose Bibles.
  final String? heading;
}
