import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/fixtures.dart';
import '../domain/models/page_store.dart';
import '../domain/models/study_library.dart';
import '../domain/models/study_space.dart';
import '../domain/models/tab.dart';
import '../domain/models/tab_page.dart';

/// Whether the reading shell uses the dark theme.
class DarkMode extends Notifier<bool> {
  @override
  bool build() => false;

  void toggle() => state = !state;
}

final darkModeProvider = NotifierProvider<DarkMode, bool>(DarkMode.new);

/// Preview-only session state; it owns the mutable [StudyLibrary] it seeds.
/// Nothing is written to storage or fetched.
class StudySession extends Notifier<StudyLibrary> {
  @override
  StudyLibrary build() {
    // Seeded once per provider: each container gets its own fresh library,
    // and the session keeps mutating that instance without re-seeding.
    return ref.read(studyLibraryProvider);
  }

  var _openedCount = 0;

  /// Activates [tabId] within the current space; unknown ids are ignored.
  void selectTab(String? tabId) {
    if (tabId != null && !state.space.tabs.any((tab) => tab.uuid == tabId)) {
      return;
    }
    state.space.selectTab(tabId);
    _notify();
  }

  /// Opens the study tab carried by a reference link, appending it to the
  /// current space when it is not open there yet. Spaces stay distinct: the
  /// anchor comes from the link, never from another space.
  void openTab(StudyTab anchor) {
    final existing = state.space.tabs
        .where((tab) => tab.currentStudyTab == anchor)
        .firstOrNull;
    if (existing case final tab?) {
      state.space.selectTab(tab.uuid);
    } else {
      final tab = Tab(uuid: 'sample-${_openedCount++}', history: [anchor]);
      state.space
        ..addTab(tab)
        ..selectTab(tab.uuid);
    }
    _notify();
  }

  /// Changes which space is shown; unknown ids are ignored.
  void selectSpace(String spaceId) {
    if (!state.spaces.any((space) => space.uuid == spaceId)) return;
    state.selectSpace(spaceId);
    _notify();
  }

  /// Mutations are in place on the mutable library, so listeners must be
  /// told explicitly — see AGENTS.md for the rebuild contract.
  void _notify() => ref.notifyListeners();
}

final studySessionProvider = NotifierProvider<StudySession, StudyLibrary>(
  StudySession.new,
);

/// The study library that seeds the session. A fresh mutable library per
/// provider container; a live connection or local storage is only another
/// implementation of this seam.
final studyLibraryProvider = Provider<StudyLibrary>(
  (ref) => buildFixtureLibrary(),
);

/// The one place to swap preview retrieval for the real mechanism. Distinct
/// from [studyLibraryProvider]: this seam serves content, not sessions.
final pageStoreProvider = Provider<PageStore>((ref) => fixturePageStore);

/// Anchors the reference menu offers to open, in menu order.
final linkTabsProvider = Provider<List<StudyTab>>((ref) => fixtureLinkTabs);

final activeSpaceProvider = Provider<StudySpace>(
  (ref) => ref.watch(studySessionProvider).space,
);

// Watches the session directly, not via [activeSpaceProvider]: the library
// and its spaces mutate in place, so an identity-inspecting derivation
// would never see a change it did not cause itself.
final activeTabProvider = Provider<Tab?>(
  (ref) => ref.watch(studySessionProvider).space.activeTab,
);

final pageProvider = Provider<TabPage?>((ref) {
  final tab = ref.watch(activeTabProvider);
  if (tab == null) return null;
  return ref.watch(pageStoreProvider).pageFor(tab.currentStudyTab);
});

/// A link anchor the reference menu offers, resolved to its page.
final class TabDestination {
  const TabDestination({
    required this.anchor,
    required this.page,
    required this.resourceName,
  });

  final StudyTab anchor;
  final TabPage page;

  /// Preview-only display name of the anchor's resource.
  final String resourceName;
}

final tabDestinationsProvider = Provider<List<TabDestination>>((ref) {
  final store = ref.watch(pageStoreProvider);
  return [
    for (final anchor in ref.watch(linkTabsProvider))
      if (store.pageFor(anchor) case final page?)
        TabDestination(
          anchor: anchor,
          page: page,
          resourceName:
              fixtureResourceNames[anchor.resourceId] ?? anchor.resourceId,
        ),
  ];
});
