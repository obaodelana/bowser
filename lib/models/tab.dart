/// What kind of content a study tab refers to. Drives chrome and rendering
/// policy; resolution happens through `PageStore`, never through this enum.
enum StudyTabKind { bible, commentary, notes }

/// How far a tab's history can reach before its oldest anchors fall off.
const studyHistoryLimit = 25;

/// An open tab: its identity and the history of study tabs it navigated
/// through. A new study tab is appended whenever the tab moves from one
/// scripture to another; the cap on these anchors is [studyHistoryLimit].
/// `currentStudyTab` is what the tab shows now.
///
/// Mutable: navigation rewrites [historyIndex] and appends anchors in
/// place. The anchors themselves ([StudyTab]) stay immutable.
final class Tab {
  Tab({required this.uuid, required List<StudyTab> history, int? historyIndex})
    : history = List.of(history),
      historyIndex = historyIndex ?? history.length - 1 {
    if (history.isEmpty) {
      throw ArgumentError('A tab must hold at least one study tab.');
    }
    if (historyIndex case final index?
        when index < 0 || index >= history.length) {
      throw ArgumentError('The history index must identify a study tab.');
    }
  }

  final String uuid;

  /// The visited anchors, oldest first. Grows as the tab navigates, capped
  /// at [studyHistoryLimit].
  final List<StudyTab> history;

  /// The position in [history] the tab is showing now.
  int historyIndex;

  /// What the tab shows now: the top of the history stack.
  StudyTab get currentStudyTab => history[historyIndex];

  /// The very first study tab ever opened in this tab: the bottom of stack
  /// at birth (it may fall off once the [studyHistoryLimit] is exceeded).
  StudyTab get firstStudyTab => history.first;

  bool get canBack => historyIndex > 0;
  bool get canForward => historyIndex < history.length - 1;

  /// Appends [next] as the new current study tab, truncating any forward
  /// anchors beyond the current index. Beyond [studyHistoryLimit], the
  /// oldest anchors fall off the bottom.
  void push(StudyTab next) {
    history
      ..removeRange(historyIndex + 1, history.length)
      ..add(next);
    historyIndex++;
    final dropped = history.length - studyHistoryLimit;
    if (dropped > 0) {
      history.removeRange(0, dropped);
      historyIndex -= dropped;
    }
  }

  /// Steps one anchor back in history.
  void back() {
    if (!canBack) throw StateError('No earlier study tab in history.');
    historyIndex--;
  }

  /// Steps one anchor forward in history.
  void forward() {
    if (!canForward) throw StateError('No later study tab in history.');
    historyIndex++;
  }

  Map<String, dynamic> toJson() => {
    'uuid': uuid,
    'historyIndex': historyIndex,
    'history': [for (final anchor in history) anchor.toJson()],
  };

  factory Tab.fromJson(Map<dynamic, dynamic> json) => Tab(
    uuid: json['uuid'] as String,
    historyIndex: json['historyIndex'] as int?,
    history: [
      for (final item in (json['history'] as List))
        StudyTab.fromJson(item as Map<dynamic, dynamic>),
    ],
  );
}

/// The content anchor of one reading position inside a tab.
///
/// A value object: carried in a tab's history, never holding content or
/// retrieval logic — see `PageStore` for the seam that resolves it. The title
/// is the sidebar display name of the anchor itself.
final class StudyTab {
  const StudyTab({
    required this.title,
    required this.kind,
    required this.resourceId,
    this.location,
  }) : assert(kind != StudyTabKind.notes || location == null),
       assert(kind == StudyTabKind.notes || location != null);

  final String title;
  final StudyTabKind kind;

  /// Which resource the anchor reads from (e.g. a Bible translation path).
  final String resourceId;

  /// The anchored reading position. Null for notes, which have no fixed
  /// scripture location.
  final Location? location;

  @override
  bool operator ==(Object other) =>
      other is StudyTab &&
      other.title == title &&
      other.kind == kind &&
      other.resourceId == resourceId &&
      other.location == location;

  @override
  int get hashCode => Object.hash(title, kind, resourceId, location);

  Map<String, dynamic> toJson() => {
    'title': title,
    'kind': kind.name,
    'resourceId': resourceId,
    if (location != null) 'location': location!.toJson(),
  };

  factory StudyTab.fromJson(Map<dynamic, dynamic> json) => StudyTab(
    title: json['title'] as String,
    kind: StudyTabKind.values.byName(json['kind'] as String),
    resourceId: json['resourceId'] as String,
    location: json['location'] == null
        ? null
        : Location.fromJson(json['location'] as Map<dynamic, dynamic>),
  );
}

/// A reading position inside a resource: book, chapter, and verse, counted
/// the same way for Bibles and commentaries. A content anchor, not a
/// viewport-dependent pixel offset.
final class Location {
  const Location({required this.bookId, required this.chapter, this.verse = 1})
    : assert(chapter > 0),
      assert(verse > 0);

  final String bookId;

  /// Counted from one.
  final int chapter;

  /// Counted from one; the first verse by default.
  final int verse;

  @override
  bool operator ==(Object other) =>
      other is Location &&
      other.bookId == bookId &&
      other.chapter == chapter &&
      other.verse == verse;

  @override
  int get hashCode => Object.hash(bookId, chapter, verse);

  Map<String, dynamic> toJson() => {
    'bookId': bookId,
    'chapter': chapter,
    'verse': verse,
  };

  factory Location.fromJson(Map<dynamic, dynamic> json) => Location(
    bookId: json['bookId'] as String,
    chapter: json['chapter'] as int,
    verse: (json['verse'] as int?) ?? 1,
  );
}
