import 'tab.dart';

/// A study tab surfaced by search, tracked for recency: how many times it
/// has been hit and when it was last accessed.
///
/// Model only for now — search itself is out of preview scope, so nothing
/// reads this yet.
final class SearchEntry {
  SearchEntry({
    required this.studyTab,
    required this.hits,
    required this.lastAccessed,
  });

  final StudyTab studyTab;

  /// How many times this study tab has surfaced from search.
  final int hits;

  /// When this entry was last surfaced.
  final DateTime lastAccessed;

  /// Returns a copy one hit newer at [time]; the anchor itself is fixed,
  /// only its recency changes.
  SearchEntry hit(DateTime time) =>
      SearchEntry(studyTab: studyTab, hits: hits + 1, lastAccessed: time);

  @override
  bool operator ==(Object other) =>
      other is SearchEntry &&
      other.studyTab == studyTab &&
      other.hits == hits &&
      other.lastAccessed == lastAccessed;

  @override
  int get hashCode => Object.hash(studyTab, hits, lastAccessed);

  Map<String, dynamic> toJson() => {
    'studyTab': studyTab.toJson(),
    'hits': hits,
    'lastAccessed': lastAccessed.toIso8601String(),
  };

  factory SearchEntry.fromJson(Map<dynamic, dynamic> json) => SearchEntry(
    studyTab: StudyTab.fromJson(json['studyTab'] as Map<dynamic, dynamic>),
    hits: json['hits'] as int,
    lastAccessed: DateTime.parse(json['lastAccessed'] as String),
  );
}

/// The recency-ranked record of study tabs added by searching. The most
/// recently accessed entry comes first.
final class SearchHistory {
  SearchHistory({List<SearchEntry> entries = const []})
    : entries = List.unmodifiable(entries) {
    for (final (index, entry) in entries.indexed) {
      if (entries.indexWhere((other) => other.studyTab == entry.studyTab) !=
          index) {
        throw ArgumentError('Search entries must not repeat a study tab.');
      }
    }
  }

  final List<SearchEntry> entries;

  int indexWhere(StudyTab studyTab) =>
      entries.indexWhere((entry) => entry.studyTab == studyTab);

  /// Returns a copy where [studyTab] is recorded as surfaced at [time]:
  /// newly searched anchors start at one hit; known ones add a hit and move
  /// to the front.
  SearchHistory record(StudyTab studyTab, DateTime time) {
    final index = indexWhere(studyTab);
    final entry = index == -1
        ? SearchEntry(studyTab: studyTab, hits: 1, lastAccessed: time)
        : entries[index].hit(time);
    final rest = [
      for (final existing in entries)
        if (existing.studyTab != studyTab) existing,
    ];
    return SearchHistory(entries: [entry, ...rest]);
  }

  Map<String, dynamic> toJson() => {
    'entries': [for (final entry in entries) entry.toJson()],
  };

  factory SearchHistory.fromJson(Map<dynamic, dynamic> json) => SearchHistory(
    entries: [
      for (final item in (json['entries'] as List))
        SearchEntry.fromJson(item as Map<dynamic, dynamic>),
    ],
  );
}

/// The persistence seam for search history.
abstract interface class SearchHistoryStore {
  /// Loads the persisted search history, or an empty history.
  Future<SearchHistory> load();

  /// Persists [history].
  Future<void> save(SearchHistory history);

  /// Releases store resources.
  Future<void> close();
}
