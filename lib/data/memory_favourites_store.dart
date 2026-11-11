import '../models/favourites.dart';
import '../models/tab.dart';

/// The in-memory [FavouritesStore]: nothing survives a reload, which is
/// exactly the preview's (and widget tests') contract. Writes answer as
/// already-complete futures; the list keeps most-recent-first order.
final class MemoryFavouritesStore implements FavouritesStore {
  final List<StudyTab> _entries = [];

  @override
  Future<List<StudyTab>> load() async => List.of(_entries);

  @override
  Future<void> add(StudyTab favourite) {
    final twin = chapterTwin(favourite);
    _entries
      ..removeWhere((saved) => sameChapter(saved, twin))
      ..insert(0, twin);
    return Future.value();
  }

  @override
  Future<void> remove(StudyTab favourite) {
    _entries.removeWhere((saved) => sameChapter(saved, favourite));
    return Future.value();
  }

  @override
  Future<void> close() => Future.value();
}
