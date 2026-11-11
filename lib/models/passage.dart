/// A verse or an inclusive range of verses, with its text content.
final class Passage {
  const Passage({
    required this.start,
    required this.end,
    required this.text,
    this.heading,
  }) : assert(start > 0),
       assert(end >= start);

  /// The first verse covered, counted within the containing chapter.
  final int start;

  /// The last verse covered, inclusive; equals [start] for a single verse.
  final int end;

  final String text;

  /// An optional section heading shown before the text, as in commentaries
  /// and prose Bibles.
  final String? heading;
}
