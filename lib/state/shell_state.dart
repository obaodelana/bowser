import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/fixtures.dart';
import '../domain/models/page_store.dart';
import '../domain/models/study_library.dart';
import '../domain/models/study_space.dart';
import '../domain/models/study_tab.dart';
import '../domain/models/tab_page.dart';

/// Whether the reading shell uses the dark theme.
class DarkMode extends Notifier<bool> {
  @override
  bool build() => false;

  void toggle() => state = !state;
}

final darkModeProvider = NotifierProvider<DarkMode, bool>(DarkMode.new);

/// All study spaces of the session and which one is shown.
class StudySessionState {
  StudySessionState({
    required List<StudySpace> spaces,
    required this.activeSpaceId,
  }) : spaces = List.unmodifiable(spaces) {
    if (!spaces.any((space) => space.id == activeSpaceId)) {
      throw ArgumentError('The active space must belong to the session.');
    }
  }

  final List<StudySpace> spaces;
  final String activeSpaceId;

  StudySpace get space =>
      spaces.firstWhere((space) => space.id == activeSpaceId);

  /// A copy where [replacement] takes the place of the space with its ID.
  StudySessionState withSpace(StudySpace replacement) => StudySessionState(
    spaces: [
      for (final space in spaces)
        space.id == replacement.id ? replacement : space,
    ],
    activeSpaceId: activeSpaceId,
  );

  StudySessionState withActiveSpace(String spaceId) =>
      StudySessionState(spaces: spaces, activeSpaceId: spaceId);
}

/// Preview-only session state. Nothing is written to storage or fetched.
class StudySession extends Notifier<StudySessionState> {
  @override
  StudySessionState build() {
    // Seeded once: the session owns all further mutation, so a changing
    // library cannot reset opened tabs underneath it.
    final spaces = ref.read(studyLibraryProvider).spaces();
    return StudySessionState(
      spaces: List.of(spaces),
      activeSpaceId: spaces.first.id,
    );
  }

  /// Activates [tabId] within the current space; unknown ids are ignored.
  void selectTab(String? tabId) {
    if (tabId != null && !state.space.tabs.any((tab) => tab.id == tabId)) {
      return;
    }
    state = state.withSpace(state.space.selectTab(tabId));
  }

  /// Opens the tab carried by a reference link, appending it to the current
  /// space when it is not open there yet. Spaces stay distinct: the tab
  /// definition comes from the link, never from another space.
  void openTab(StudyTab tab) {
    var updated = state.space;
    if (!updated.tabs.any((existing) => existing.id == tab.id)) {
      updated = updated.addTab(tab);
    }
    state = state.withSpace(updated.selectTab(tab.id));
  }

  void selectSpace(String spaceId) {
    if (!state.spaces.any((space) => space.id == spaceId)) return;
    state = state.withActiveSpace(spaceId);
  }
}

final studySessionProvider = NotifierProvider<StudySession, StudySessionState>(
  StudySession.new,
);

final activeSpaceProvider = Provider<StudySpace>(
  (ref) => ref.watch(studySessionProvider).space,
);

final activeTabProvider = Provider<StudyTab?>(
  (ref) => ref.watch(activeSpaceProvider).activeTab,
);

/// The study spaces that exist. Preview fixtures today; a live connection or
/// local storage is only another implementation of this seam.
final studyLibraryProvider = Provider<StudyLibrary>((ref) => fixtureLibrary);

/// The one place to swap preview retrieval for the real mechanism. Distinct
/// from [studyLibraryProvider]: this seam serves content, not sessions.
final pageStoreProvider = Provider<PageStore>((ref) => fixturePageStore);

/// Tabs the reference menu offers to open, in menu order.
final linkTabsProvider = Provider<List<StudyTab>>((ref) => fixtureLinkTabs);

final pageProvider = Provider<TabPage?>((ref) {
  final tab = ref.watch(activeTabProvider);
  if (tab == null) return null;
  return ref.watch(pageStoreProvider).pageFor(tab);
});

/// A tab the reference menu offers, resolved to its page and resource name.
final class TabDestination {
  const TabDestination({
    required this.tab,
    required this.page,
    required this.resourceName,
  });

  final StudyTab tab;
  final TabPage page;
  final String resourceName;
}

final tabDestinationsProvider = Provider<List<TabDestination>>((ref) {
  final store = ref.watch(pageStoreProvider);
  return [
    for (final tab in ref.watch(linkTabsProvider))
      if (store.pageFor(tab) case final page?)
        TabDestination(
          tab: tab,
          page: page,
          resourceName: store.resource(tab.resourceId)?.name ?? tab.resourceId,
        ),
  ];
});

/// Sidebar presentation for every tab of the active space, by tab id.
final class TabSummary {
  const TabSummary({required this.title, required this.attribution});

  final String title;
  final String? attribution;
}

final tabSummariesProvider = Provider<Map<String, TabSummary>>((ref) {
  final space = ref.watch(activeSpaceProvider);
  final store = ref.watch(pageStoreProvider);
  final summaries = <String, TabSummary>{};
  for (final tab in space.tabs) {
    final resource = store.resource(tab.resourceId);
    final resolvedTitle = switch (tab) {
      CommentaryTab() => resource?.name,
      _ => store.pageFor(tab)?.title,
    };
    summaries[tab.id] = TabSummary(
      title: tab.title ?? resolvedTitle ?? tab.id,
      attribution: tab.isPinned ? resource?.blurb : null,
    );
  }
  return summaries;
});
