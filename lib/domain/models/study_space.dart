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

  Iterable<Tab> get pinnedTabs => tabs.where((tab) => tab.pinned);
  Iterable<Tab> get openTabs => tabs.where((tab) => !tab.pinned);

  /// Adds [tab] to the open tabs; it does not become active until selected.
  void addTab(Tab tab) {
    if (tabs.any((existing) => existing.uuid == tab.uuid)) {
      throw ArgumentError('Tab "${tab.uuid}" is already open in this space.');
    }
    tabs.add(tab);
  }

  /// Removes the tab. If the removed tab was active, the nearest remaining
  /// tab becomes active, or no tab is active at all.
  void removeTab(String tabId) {
    final index = tabs.indexWhere((tab) => tab.uuid == tabId);
    if (index == -1) {
      throw ArgumentError('Tab "$tabId" is not open in this space.');
    }
    final removed = tabs.removeAt(index);
    if (activeTabId == tabId) {
      activeTabId = (index < tabs.length ? tabs[index] : tabs.lastOrNull)?.uuid;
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
}
