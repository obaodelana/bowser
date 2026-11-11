import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/book_trie.dart';
import '../data/fake_bible_db.dart';
import '../data/fixtures.dart';
import '../data/passage_suggester.dart';
import '../domain/models/bible_db.dart';
import '../domain/models/page_store.dart';
import '../domain/models/search_history.dart';
import '../domain/models/search_suggestion.dart';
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

  /// Opens the study tab carried by a reference link or surfaced by search,
  /// appending it to the current space when it is not open there yet.
  /// Spaces stay distinct: the anchor comes from its source, never from
  /// another space.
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

/// The Bible retrieval seam the search index and page store read through.
final bibleDbProvider = Provider<BibleDB>((ref) => const FakeBibleDB());

/// The one place to swap preview retrieval for the real mechanism. Distinct
/// from [studyLibraryProvider]: this seam serves content, not sessions.
final pageStoreProvider = Provider<PageStore>(
  (ref) => FixturePageStore(ref.watch(bibleDbProvider)),
);

/// The searchable book catalog: names and abbreviations indexed by prefix.
final bookIndexProvider = Provider<BookIndex>(
  (ref) => BookIndex(ref.watch(bibleDbProvider).books()),
);

/// The passage search engine over [bibleDbProvider] and [bookIndexProvider].
final suggesterProvider = Provider<PassageSuggester>(
  (ref) => PassageSuggester(
    db: ref.watch(bibleDbProvider),
    index: ref.watch(bookIndexProvider),
  ),
);

/// The record of study tabs surfaced by search, in memory like every other
/// preview state. Verse-level searches open their verse but are recorded at
/// chapter granularity: history tracks chapters, never verses.
class SearchHistoryState extends Notifier<SearchHistory> {
  @override
  SearchHistory build() => SearchHistory();

  void record(StudyTab anchor) {
    if (anchor.kind != StudyTabKind.bible) return;
    final location = anchor.location;
    if (location == null) return;
    final book = ref.read(bookIndexProvider).byId(location.bookId);
    if (book == null) return;
    state = state.record(
      StudyTab(
        title: '${book.name} ${location.chapter}',
        kind: anchor.kind,
        resourceId: anchor.resourceId,
        location: Location(bookId: location.bookId, chapter: location.chapter),
      ),
      DateTime.now(),
    );
  }
}

final searchHistoryProvider =
    NotifierProvider<SearchHistoryState, SearchHistory>(SearchHistoryState.new);

/// The search menu's rows for a query. Keyed by the query text — families
/// are auto-disposed in Riverpod 3, so stale keystrokes are dropped.
final searchSuggestionsProvider =
    Provider.family<List<SearchSuggestion>, String>((ref, query) {
      return ref
          .watch(suggesterProvider)
          .suggest(query, history: ref.watch(searchHistoryProvider));
    });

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
