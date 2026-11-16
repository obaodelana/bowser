import 'search_history.dart';
import 'space_history.dart';

/// What one study space remembers between sessions: where the reader has
/// been (the visit log) and what they searched for (the recents).
///
/// Both live on the space — a space is a world of its own — and both are
/// persisted in one store, one key per space id.
final class SpaceRecords {
  SpaceRecords({SpaceHistory? visits, SearchHistory? recents})
    : visits = visits ?? SpaceHistory(),
      recents = recents ?? SearchHistory();

  final SpaceHistory visits;
  final SearchHistory recents;

  Map<String, dynamic> toJson() => {
    'visits': visits.toJson(),
    'recents': recents.toJson(),
  };

  factory SpaceRecords.fromJson(Map<dynamic, dynamic> json) => SpaceRecords(
    visits: json['visits'] == null
        ? null
        : SpaceHistory.fromJson(json['visits'] as Map<dynamic, dynamic>),
    recents: json['recents'] == null
        ? null
        : SearchHistory.fromJson(json['recents'] as Map<dynamic, dynamic>),
  );
}

/// The persistence seam for what a study space remembers.
///
/// One store for every space: the records are keyed by space id, so a
/// space's memory is written and dropped as one piece — and never another
/// space's.
abstract interface class SpaceRecordsStore {
  /// Loads every space's records, keyed by space id.
  Future<Map<String, SpaceRecords>> load();

  /// Persists [records] for [spaceId], replacing what was there.
  Future<void> save(String spaceId, SpaceRecords records);

  /// Drops [spaceId]'s records — the space is gone.
  Future<void> delete(String spaceId);

  /// Releases store resources.
  Future<void> close();
}
