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
}
