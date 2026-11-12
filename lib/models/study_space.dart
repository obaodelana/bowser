import 'tab.dart';

/// An ordered collection of tabs and the currently active tab, if any.
///
/// Mutable: tabs are added and removed, and selection is rewritten, in
/// place. Anchors themselves (`StudyTab`) stay immutable; all invariants
/// are re-checked by the mutators.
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
  final String name;

  /// Open tabs, in opening order.
  final List<Tab> tabs;

  String? activeTabId;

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
