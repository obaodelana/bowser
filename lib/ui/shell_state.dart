import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/fixtures.dart';
import '../domain/models/study_space.dart';
import '../domain/models/study_tab.dart';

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

final documentProvider = Provider<ReadingDocument?>(
  (ref) => fixtureDocumentFor(ref.watch(activeTabProvider)),
);

/// A position in the reading path of the active space. Anchors are tab ids,
/// or null for the new-tab view. Restoring to the exact location within a tab
/// is described by the tab's location, not by the history.
class ReadingHistoryState {
  ReadingHistoryState(List<String?> entries, this.index)
    : entries = List.unmodifiable(entries),
      assert(entries.isNotEmpty, 'The history always has a current entry.'),
      assert(index >= 0 && index < entries.length, 'Index out of bounds.');

  final List<String?> entries;
  final int index;

  String? get current => entries[index];
  bool get canGoBack => index > 0;
  bool get canGoForward => index < entries.length - 1;

  ReadingHistoryState withEntry(String? tabId) =>
      ReadingHistoryState([...entries.sublist(0, index + 1), tabId], index + 1);
}

/// Navigates through what was opened, most recent last, branchable like a
/// browser path. Switching spaces resets it: the build watches only the
/// active space id, so reaching back into another space is not possible.
class ReadingHistory extends Notifier<ReadingHistoryState> {
  @override
  ReadingHistoryState build() {
    ref.watch(studySessionProvider.select((state) => state.activeSpaceId));
    return ReadingHistoryState([
      ref.read(studySessionProvider).space.activeTabId,
    ], 0);
  }

  void select(String? tabId) {
    if (state.current == tabId) return;
    final session = ref.read(studySessionProvider.notifier);
    if (!session.exists(tabId)) return;
    session.selectTab(tabId);
    state = state.withEntry(tabId);
  }

  void back() => _move(-1);

  void forward() => _move(1);

  void _move(int delta) {
    final next = state.index + delta;
    if (next < 0 || next > state.entries.length - 1) return;
    final tabId = state.entries[next];
    final session = ref.read(studySessionProvider.notifier);
    if (!session.exists(tabId)) return;
    state = ReadingHistoryState(state.entries, next);
    session.selectTab(tabId);
  }
}

final readingHistoryProvider =
    NotifierProvider<ReadingHistory, ReadingHistoryState>(ReadingHistory.new);
