import 'tab.dart';

/// The chapter anchor a user saved — a chapter-level [StudyTab]. The seam
/// for user state implementations (in-memory now, Hive-backed later); it
/// names operations, never storage.
abstract interface class FavouritesStore {
  /// The saved favourites, most recent first.
  Future<List<StudyTab>> load();

  /// Saves [favourite]; no-op when its chapter is already saved.
  Future<void> add(StudyTab favourite);

  /// Removes the saved favourite for [favourite]'s chapter, if any.
  Future<void> remove(StudyTab favourite);

  /// Releases the store's resources (flush, compact, close).
  Future<void> close();
}

/// The chapter twin of [anchor]: the same resource and book at the same
/// chapter, seated at verse 1. Favourites and history both track chapters,
/// never verses — this is the canonicalizer.
StudyTab chapterTwin(StudyTab anchor) {
  final location = anchor.location;
  if (anchor.kind != StudyTabKind.bible ||
      location == null ||
      location.verse <= 1) {
    return anchor;
  }
  return StudyTab(
    title: anchor.title,
    kind: anchor.kind,
    resourceId: anchor.resourceId,
    location: Location(bookId: location.bookId, chapter: location.chapter),
  );
}

/// Whether two anchors name the same chapter of the same resource — the
/// identity favourites recognise regardless of verse.
bool sameChapter(StudyTab a, StudyTab b) =>
    a.kind == b.kind &&
    a.resourceId == b.resourceId &&
    a.location?.bookId == b.location?.bookId &&
    a.location?.chapter == b.location?.chapter;
