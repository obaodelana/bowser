import 'study_tab.dart';

/// An ordered collection of tabs and the currently active tab, if any.
final class StudySpace {
  StudySpace({
    required this.id,
    required this.name,
    required List<StudyTab> tabs,
    this.activeTabId,
  }) : tabs = List.unmodifiable(tabs) {
    if (tabs.map((tab) => tab.id).toSet().length != tabs.length) {
      throw ArgumentError('Tab IDs must be unique within a study space.');
    }
    if (activeTabId != null && !tabs.any((tab) => tab.id == activeTabId)) {
      throw ArgumentError('The active tab must belong to the study space.');
    }
  }

  final String id;
  final String name;
  final List<StudyTab> tabs;
  final String? activeTabId;

  StudyTab? get activeTab =>
      tabs.where((tab) => tab.id == activeTabId).firstOrNull;

  Iterable<StudyTab> get pinnedTabs => tabs.where((tab) => tab.isPinned);
  Iterable<StudyTab> get openTabs => tabs.where((tab) => !tab.isPinned);

  /// Returns a copy with [tab] appended.
  StudySpace addTab(StudyTab tab) {
    if (tabs.any((existing) => existing.id == tab.id)) {
      throw ArgumentError('Tab "${tab.id}" is already open in this space.');
    }
    return _copy(tabs: [...tabs, tab], activeTabId: activeTabId);
  }

  /// Returns a copy without the tab. If the removed tab was active, the
  /// nearest remaining tab becomes active, or no tab is active at all.
  StudySpace removeTab(String tabId) {
    final index = tabs.indexWhere((tab) => tab.id == tabId);
    if (index == -1) {
      throw ArgumentError('Tab "$tabId" is not open in this space.');
    }
    final remaining = [...tabs]..removeAt(index);
    final nextActiveId = activeTabId == tabId
        ? (index < remaining.length ? remaining[index] : remaining.lastOrNull)
              ?.id
        : activeTabId;
    return _copy(tabs: remaining, activeTabId: nextActiveId);
  }

  /// Returns a copy with [tabId] as the active tab, or null for no active tab.
  StudySpace selectTab(String? tabId) {
    if (tabId == activeTabId) return this;
    if (tabId != null && !tabs.any((tab) => tab.id == tabId)) {
      throw ArgumentError('Tab "$tabId" is not open in this space.');
    }
    return _copy(activeTabId: tabId);
  }

  StudySpace _copy({List<StudyTab>? tabs, String? activeTabId}) => StudySpace(
    id: id,
    name: name,
    tabs: tabs ?? this.tabs,
    activeTabId: activeTabId,
  );
}
