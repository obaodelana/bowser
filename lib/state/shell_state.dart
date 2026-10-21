import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/fixtures.dart';
import '../domain/models/page_store.dart';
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
  StudySessionState build() => StudySessionState(
    spaces: List.of(fixtureSpaces),
    activeSpaceId: fixtureSpaces.first.id,
  );

  /// Whether [tabId] is open in the active space, or is a known sample tab.
  bool exists(String? tabId) =>
      tabId == null ||
      state.space.tabs.any((tab) => tab.id == tabId) ||
      fixtureTabs.any((tab) => tab.id == tabId);

  /// Activates [tabId], opening its sample tab first if it is not open yet.
  void selectTab(String? tabId) {
    var updated = state.space;
    if (tabId != null && !updated.tabs.any((tab) => tab.id == tabId)) {
      // Sample links can open a fixture that is not yet in this space.
      final tab = fixtureTabs.where((tab) => tab.id == tabId).firstOrNull;
      if (tab == null) return;
      updated = updated.addTab(tab);
    }
    state = state.withSpace(updated.selectTab(tabId));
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

/// The one place to swap preview retrieval for the real mechanism.
final pageStoreProvider = Provider<PageStore>((ref) => fixturePageStore);

final pageProvider = Provider<TabPage?>((ref) {
  final tab = ref.watch(activeTabProvider);
  if (tab == null) return null;
  return ref.watch(pageStoreProvider).pageFor(tab);
});
