/// The identity and state of an open tab, independent of content retrieval.
sealed class StudyTab<L extends Location> {
  const StudyTab({
    required this.id,
    this.title,
    this.isPinned = false,
    required this.resourceId,
    required this.location,
  });

  final String id;
  final String? title;
  final bool isPinned;
  final String resourceId;
  final L location;
}

final class BibleTab extends StudyTab<BibleLocation> {
  const BibleTab({
    required super.id,
    super.title,
    super.isPinned,
    required super.resourceId,
    required super.location,
  });
}

final class CommentaryTab extends StudyTab<CommentaryLocation> {
  const CommentaryTab({
    required super.id,
    super.title,
    super.isPinned,
    required super.resourceId,
    required super.location,
  });
}

final class SearchTab extends StudyTab<SearchLocation> {
  const SearchTab({
    required super.id,
    super.title,
    super.isPinned,
    required super.resourceId,
    required this.query,
    super.location = const SearchLocation(),
  });

  final String query;
}

/// A content anchor, not a viewport-dependent pixel offset.
sealed class Location {
  const Location({this.characterOffset = 0}) : assert(characterOffset >= 0);

  final int characterOffset;
}

final class BibleLocation extends Location {
  const BibleLocation({
    required this.bookId,
    required this.chapter,
    this.verse = 1,
    super.characterOffset,
  }) : assert(chapter > 0),
       assert(verse > 0);

  final String bookId;
  final int chapter;
  final int verse;
}

final class CommentaryLocation extends Location {
  const CommentaryLocation({required this.entryId, super.characterOffset});

  final String entryId;
}

final class SearchLocation extends Location {
  const SearchLocation({this.resultId, super.characterOffset});

  final String? resultId;
}
