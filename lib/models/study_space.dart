import 'tab.dart';

/// How long a study space's name may be.
const studySpaceNameLimit = 48;

/// An ordered collection of tabs and the currently active tab, if any.
///
/// Mutable: tabs are added and removed, the name is rewritten, and
/// selection is rewritten, in place. Anchors themselves (`StudyTab`) stay
/// immutable; all invariants are re-checked by the mutators.
///
/// The constructor does not police the name: a space read back from a
/// damaged file keeps whatever it was saved with rather than taking the
/// whole library down with it. Names are checked where they are chosen —
/// on creation and on [rename].
final class StudySpace {
  StudySpace({
    required this.uuid,
    required this.name,
    required List<Tab> tabs,
    this.activeTabId,
  }) : tabs = List.of(tabs) {
    if (tabs.map((tab) => tab.uuid).toSet().length != tabs.length) {
      throw ArgumentError('Tab UUIDs must be unique within a study space.');
    }
    if (activeTabId != null && !tabs.any((tab) => tab.uuid == activeTabId)) {
      throw ArgumentError('The active tab must belong to the study space.');
    }
  }

  final String uuid;

  /// The space's name. Mutable: a space can be renamed, and the mutator
  /// re-checks the invariant — a name is never blank.
  String name;

  /// Open tabs, in opening order.
  final List<Tab> tabs;

  String? activeTabId;

  /// Renames the space to [name]. A blank name is not a name, and a name
  /// longer than [studySpaceNameLimit] is not a name either.
  void rename(String name) {
    final trimmed = name.trim();
    if (trimmed.isEmpty) {
      throw ArgumentError('A study space must have a name.');
    }
    if (trimmed.length > studySpaceNameLimit) {
      throw ArgumentError(
        'A study space name is at most $studySpaceNameLimit characters.',
      );
    }
    this.name = trimmed;
  }

  Tab? get activeTab =>
      tabs.where((tab) => tab.uuid == activeTabId).firstOrNull;

  /// Adds [tab] to the open tabs; it does not become active until selected.
  void addTab(Tab tab) {
    if (tabs.any((existing) => existing.uuid == tab.uuid)) {
      throw ArgumentError('Tab "${tab.uuid}" is already open in this space.');
    }
    tabs.add(tab);
  }

  /// Removes the tab. If the removed tab was active, the tab to its left
  /// becomes active — or, when it was the leftmost, the one taking its
  /// place; with no tabs left, none is active.
  void removeTab(String tabId) {
    final index = tabs.indexWhere((tab) => tab.uuid == tabId);
    if (index == -1) {
      throw ArgumentError('Tab "$tabId" is not open in this space.');
    }
    final removed = tabs.removeAt(index);
    if (activeTabId == tabId) {
      final neighbor = index > 0
          ? tabs[index - 1]
          : (tabs.isNotEmpty ? tabs.first : null);
      activeTabId = neighbor?.uuid;
    }
    assert(activeTabId != removed.uuid, 'the removed tab never stays active');
  }

  /// Makes [tabId] the active tab, or null for no active tab.
  void selectTab(String? tabId) {
    if (tabId != null && !tabs.any((tab) => tab.uuid == tabId)) {
      throw ArgumentError('Tab "$tabId" is not open in this space.');
    }
    activeTabId = tabId;
  }

  /// Moves the tab at [oldIndex] to [newIndex] in place without changing
  /// [activeTabId]. Both indices must be valid positions in [tabs].
  void reorderTab(int oldIndex, int newIndex) {
    RangeError.checkValidIndex(oldIndex, tabs, 'oldIndex');
    RangeError.checkValidIndex(newIndex, tabs, 'newIndex');
    if (oldIndex == newIndex) return;
    final tab = tabs.removeAt(oldIndex);
    tabs.insert(newIndex, tab);
  }

  Map<String, dynamic> toJson() => {
    'uuid': uuid,
    'name': name,
    'activeTabId': activeTabId,
    'tabs': [for (final tab in tabs) tab.toJson()],
  };

  factory StudySpace.fromJson(Map<dynamic, dynamic> json) => StudySpace(
    uuid: json['uuid'] as String,
    name: json['name'] as String,
    activeTabId: json['activeTabId'] as String?,
    tabs: [
      for (final item in (json['tabs'] as List))
        Tab.fromJson(item as Map<dynamic, dynamic>),
    ],
  );
}
