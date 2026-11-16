import 'tab.dart';

/// How many visits a study space remembers. The oldest fall off the bottom
/// — a space's log is a window on where the reader has been, not an
/// archive.
const spaceHistoryLimit = 200;

/// One place the reader has been inside a study space: the anchor, when it
/// was last visited, and how many times it has been visited.
///
/// A value object: the log records where the reader went, never what the
/// page said — the content is resolved through `PageStore`.
final class SpaceHistoryEntry {
  SpaceHistoryEntry({
    required this.studyTab,
    required this.lastVisited,
    this.visits = 1,
  });

  /// The anchor that was on screen.
  final StudyTab studyTab;

  /// When it was last on screen.
  final DateTime lastVisited;

  /// How many times it has been visited.
  final int visits;

  /// A copy visited again at [time]: one more visit, and a later time.
  SpaceHistoryEntry visit(DateTime time) => SpaceHistoryEntry(
    studyTab: studyTab,
    lastVisited: time,
    visits: visits + 1,
  );

  @override
  bool operator ==(Object other) =>
      other is SpaceHistoryEntry &&
      other.studyTab == studyTab &&
      other.lastVisited == lastVisited &&
      other.visits == visits;

  @override
  int get hashCode => Object.hash(studyTab, lastVisited, visits);

  Map<String, dynamic> toJson() => {
    'studyTab': studyTab.toJson(),
    'lastVisited': lastVisited.toIso8601String(),
    'visits': visits,
  };

  factory SpaceHistoryEntry.fromJson(Map<dynamic, dynamic> json) =>
      SpaceHistoryEntry(
        studyTab: StudyTab.fromJson(json['studyTab'] as Map<dynamic, dynamic>),
        lastVisited: DateTime.parse(json['lastVisited'] as String),
        visits: (json['visits'] as int?) ?? 1,
      );
}

/// A study space's visit log: every place the reader has been inside it,
/// most recent first.
///
/// Separate from a tab's own history on purpose, the way a browser keeps
/// them apart: `Tab.history` is the stack the Back/Forward arrows walk —
/// per tab, capped, with its forward entries dropped on a new push — while
/// this log is the space-wide record behind the history page. It survives
/// the tab being closed, keeps the time of each visit, and counts repeats.
///
/// An anchor visited again moves to the front rather than repeating, so the
/// log reads as "where have I been lately".
final class SpaceHistory {
  SpaceHistory({List<SpaceHistoryEntry> entries = const []})
    : entries = List.unmodifiable(entries.take(spaceHistoryLimit)) {
    final kept = this.entries;
    for (final (index, entry) in kept.indexed) {
      if (kept.indexWhere((other) => other.studyTab == entry.studyTab) !=
          index) {
        throw ArgumentError('Space history entries must not repeat an anchor.');
      }
    }
  }

  /// The visits, most recent first.
  final List<SpaceHistoryEntry> entries;

  /// Returns a copy where [anchor] was visited at [time]: a new entry, or
  /// the known one moved to the front with one more visit.
  SpaceHistory record(StudyTab anchor, DateTime time) {
    final known = entries
        .where((entry) => entry.studyTab == anchor)
        .firstOrNull;
    final entry =
        known?.visit(time) ??
        SpaceHistoryEntry(studyTab: anchor, lastVisited: time);
    return SpaceHistory(
      entries: [
        entry,
        for (final other in entries)
          if (other.studyTab != anchor) other,
      ],
    );
  }

  Map<String, dynamic> toJson() => {
    'entries': [for (final entry in entries) entry.toJson()],
  };

  factory SpaceHistory.fromJson(Map<dynamic, dynamic> json) => SpaceHistory(
    entries: [
      for (final item in (json['entries'] as List))
        SpaceHistoryEntry.fromJson(item as Map<dynamic, dynamic>),
    ],
  );
}
