import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart'
    show TargetPlatform, defaultTargetPlatform, kIsWeb;
import 'package:flutter/rendering.dart' show RendererBinding;
import 'package:flutter/services.dart'
    show HardwareKeyboard, KeyDownEvent, KeyEvent;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/bible_page_store.dart';
import '../data/book_trie.dart';
import '../data/bookshelf.dart';
import '../data/bible_cache.dart';
import '../data/translation_bible_db.dart';
import '../data/translation_library.dart';
import '../data/fake_bible_db.dart';
import '../data/fake_search_index.dart';
import '../data/fixtures.dart';
import '../data/memory_favourites_store.dart';
import '../data/memory_space_records_store.dart';
import '../data/memory_study_library_store.dart';
import '../data/memory_user_prefs_store.dart';
import '../data/passage_suggester.dart';
import '../data/search/fts_query.dart';
import '../data/search/search_index.dart';
import '../data/translations.dart';
import '../models/bible_db.dart';
import '../models/favourites.dart';
import '../models/page_store.dart';
import '../models/passage_query.dart';
import '../models/search_index.dart';
import '../models/search_history.dart';
import '../models/search_suggestion.dart';
import '../models/space_history.dart';
import '../models/space_records.dart';
import '../models/study_library.dart';
import '../models/study_space.dart';
import '../models/tab.dart';
import '../models/tab_page.dart';
import '../models/user_prefs.dart';
import '../models/verse_markup.dart';
import '../models/verse_hit.dart';

/// The persistence seam for user prefs (theme, last chosen translation).
/// Plugs in here; state only speaks the interface. Override in tests to
/// isolate.
final userPrefsStoreProvider = Provider<UserPrefsStore>(
  (ref) => MemoryUserPrefsStore(),
);

/// Which theme the shell follows. The choice persists through
/// [userPrefsStoreProvider]: it is read once on startup and written on
/// every change (each write carries the other field — the two notifiers
/// share one prefs record).
class ThemeSettingState extends Notifier<ThemeSetting> {
  @override
  ThemeSetting build() {
    _load();
    return ThemeSetting.light;
  }

  Future<void> _load() async {
    try {
      final prefs = await ref.read(userPrefsStoreProvider).load();
      if (prefs != null) state = prefs.themeSetting;
    } catch (_) {
      // A store that cannot load answers the light theme; never a crash.
    }
  }

  /// Cycles light → dark → auto → light; every stop is persisted.
  void cycle() {
    state = switch (state) {
      ThemeSetting.light => ThemeSetting.dark,
      ThemeSetting.dark => ThemeSetting.auto,
      ThemeSetting.auto => ThemeSetting.light,
    };
    _save();
  }

  void _save() {
    unawaited(
      ref
          .read(userPrefsStoreProvider)
          .save(
            UserPrefs(
              themeSetting: state,
              translationId: ref.read(activeTranslationIdProvider),
            ),
          ),
    );
  }
}

final themeSettingProvider = NotifierProvider<ThemeSettingState, ThemeSetting>(
  ThemeSettingState.new,
);

/// Which way [StudySession.cycleTab] walks the open tabs.
enum TabCycleDirection { next, previous }

/// Snapshot of an in-progress deferred Ctrl+Tab recency walk.
///
/// While active, [entries] holds the current space's MRU order (`null` marks
/// the new-tab page) and [selectedIndex] is the highlighted card in the
/// switcher overlay. The underlying active tab stays untouched until
/// [StudySession.commitTabCycle] commits the choice (or
/// [StudySession.cancelTabCycle] dismisses it).
final class TabCycleState {
  const TabCycleState({
    required this.spaceId,
    required this.entries,
    required this.selectedIndex,
  });

  final String spaceId;
  final List<String?> entries;
  final int selectedIndex;

  String? get selectedTabId => entries[selectedIndex];
}

class TabCycleNotifier extends Notifier<TabCycleState?> {
  @override
  TabCycleState? build() => null;

  void update(TabCycleState? next) => state = next;
}

/// Non-null while a deferred Ctrl+Tab cycle is in progress.
final tabCycleProvider = NotifierProvider<TabCycleNotifier, TabCycleState?>(
  TabCycleNotifier.new,
);

/// Preview-only session state; it owns the mutable [StudyLibrary] it seeds.
/// Nothing is written to storage or fetched.
class StudySession extends Notifier<StudyLibrary> {
  @override
  StudyLibrary build() {
    // Seeded once per provider: each container gets its own fresh library,
    // and the session keeps mutating that instance without re-seeding.
    final library = ref.read(studyLibraryProvider);
    _openedCount = _computeNextOpenedCount(library);
    _mruBySpace.clear();
    for (final space in library.spaces) {
      _mruFor(space);
    }
    return library;
  }

  var _openedCount = 0;

  /// Per-space most-recently-used stack of destinations (index 0 is most
  /// recent; `null` represents the new-tab page). Kept in sync with open
  /// tabs and pruned on close or space deletion.
  final Map<String, List<String?>> _mruBySpace = {};

  List<String?> _mruFor(StudySpace space) {
    final stack = _mruBySpace.putIfAbsent(space.uuid, () {
      return [
        space.activeTabId,
        for (final tab in space.tabs)
          if (tab.uuid != space.activeTabId) tab.uuid,
        if (space.activeTabId != null) null,
      ];
    });
    final openIds = {for (final tab in space.tabs) tab.uuid};
    stack.removeWhere((id) => id != null && !openIds.contains(id));
    for (final tab in space.tabs) {
      if (!stack.contains(tab.uuid)) stack.add(tab.uuid);
    }
    if (!stack.contains(null)) stack.add(null);
    return stack;
  }

  void _touchMru(StudySpace space, String? targetId) {
    final stack = _mruFor(space);
    stack
      ..remove(targetId)
      ..insert(0, targetId);
  }

  /// Commits an in-progress deferred [cycleTab] walk, activating the
  /// highlighted destination and promoting it to the top of the space's
  /// recency stack. Called when the Ctrl modifier is released.
  void commitTabCycle() {
    final cycle = ref.read(tabCycleProvider);
    if (cycle == null) return;
    commitTabCycleTo(cycle.selectedTabId);
  }

  /// Commits an in-progress deferred [cycleTab] walk directly to [tabId]
  /// (e.g. clicking a card in the switcher overlay).
  void commitTabCycleTo(String? tabId) {
    final cycle = ref.read(tabCycleProvider);
    if (cycle == null) return;
    ref.read(tabCycleProvider.notifier).update(null);
    final space = state.spaces
        .where((candidate) => candidate.uuid == cycle.spaceId)
        .firstOrNull;
    if (space == null) return;
    if (tabId != null && !space.tabs.any((tab) => tab.uuid == tabId)) return;
    _mruFor(space);
    space.selectTab(tabId);
    _touchMru(space, tabId);
    _notify();
  }

  /// Dismisses an in-progress deferred [cycleTab] walk without switching
  /// tabs or reshuffling the recency stack (Escape or clicking the scrim).
  void cancelTabCycle() {
    if (ref.read(tabCycleProvider) == null) return;
    ref.read(tabCycleProvider.notifier).update(null);
  }

  static int _computeNextOpenedCount(StudyLibrary library) {
    var maxNum = -1;
    final pattern = RegExp(r'^sample-(\d+)$');
    for (final space in library.spaces) {
      for (final tab in space.tabs) {
        final match = pattern.firstMatch(tab.uuid);
        if (match != null) {
          final num = int.tryParse(match.group(1)!);
          if (num != null && num > maxNum) maxNum = num;
        }
      }
    }
    return maxNum + 1;
  }

  /// A fresh space id. Random rather than sequential: a space created after
  /// a deletion can never collide with the id the deleted one still carries
  /// on disk, and no counter has to be reconstructed from the library.
  static String _newSpaceId() {
    final random = Random.secure();
    final hex = [
      for (var i = 0; i < 16; i++)
        random.nextInt(256).toRadixString(16).padLeft(2, '0'),
    ].join();
    return 'space-$hex';
  }

  /// Activates [tabId] within the current space; unknown ids are ignored.
  void selectTab(String? tabId) {
    final space = state.space;
    if (tabId != null && !space.tabs.any((tab) => tab.uuid == tabId)) {
      return;
    }
    cancelTabCycle();
    _mruFor(space);
    space.selectTab(tabId);
    _touchMru(space, tabId);
    _notify();
  }

  /// Steps the highlighted destination in the current space's recency stack
  /// (including `null` for the new-tab page), wrapping at the ends —
  /// Ctrl+Tab's deferred walk. The underlying active tab stays calm until
  /// [commitTabCycle] is called on Ctrl release (or [cancelTabCycle] on Esc).
  /// A space without open tabs is a no-op.
  void cycleTab(TabCycleDirection direction) {
    final space = state.space;
    if (space.tabs.isEmpty) return;
    final stack = _mruFor(space);
    if (stack.length <= 1) return;
    final step = direction == TabCycleDirection.next ? 1 : -1;
    final activeCycle = ref.read(tabCycleProvider);
    final int current;
    if (activeCycle != null && activeCycle.spaceId == space.uuid) {
      current = activeCycle.selectedIndex % stack.length;
    } else {
      final found = stack.indexOf(space.activeTabId);
      current = found == -1 ? 0 : found;
    }
    final next = (current + step) % stack.length;
    ref
        .read(tabCycleProvider.notifier)
        .update(
          TabCycleState(
            spaceId: space.uuid,
            entries: List.unmodifiable(stack),
            selectedIndex: next,
          ),
        );
  }

  /// Closes a tab in the current space; unknown ids are ignored. Closing
  /// the active tab focuses the next entry in the space's recency stack
  /// (returning to the new-tab page when that was the previous destination).
  void closeTab(String tabId) {
    final space = state.space;
    if (!space.tabs.any((tab) => tab.uuid == tabId)) return;
    cancelTabCycle();
    final wasActive = space.activeTabId == tabId;
    final stack = _mruFor(space);
    stack.remove(tabId);
    space.removeTab(tabId);
    if (wasActive) {
      space.selectTab(stack.isNotEmpty ? stack.first : null);
    }
    ref.read(readingPositionsProvider).forget(tabId);
    // The panel belonged to the tab; it goes with it.
    ref.read(tabPanelProvider.notifier).forget(tabId);
    _notify();
  }

  /// Moves the tab at [oldIndex] to [newIndex] within the current space,
  /// keeping [StudySpace.activeTabId] unchanged. Out-of-range indices and
  /// no-op moves are ignored.
  void reorderTab(int oldIndex, int newIndex) {
    final tabs = state.space.tabs;
    if (oldIndex < 0 ||
        oldIndex >= tabs.length ||
        newIndex < 0 ||
        newIndex >= tabs.length ||
        oldIndex == newIndex) {
      return;
    }
    state.space.reorderTab(oldIndex, newIndex);
    _notify();
  }

  /// Opens the study tab carried by a reference link or surfaced by search,
  /// appending it to the current space when it is not open there yet.
  /// Spaces stay distinct: the anchor comes from its source, never from
  /// another space.
  ///
  /// An anchor that resolves to the same resource, book and chapter as an
  /// open tab navigates *that* tab — the verse is the same page read at a
  /// finer position, so it lands on the tab's back/forward history rather
  /// than a second tab titled like an existing one.
  ///
  /// The choice is also written to the space's recents: a reference the
  /// reader opened is a place they went, wherever the link came from.
  void openTab(StudyTab anchor) {
    cancelTabCycle();
    final space = state.space;
    _mruFor(space);
    if (space.tabs.where((tab) => tab.currentStudyTab == anchor).firstOrNull
        case final exact?) {
      space.selectTab(exact.uuid);
      _touchMru(space, exact.uuid);
      _recordSearch(anchor);
      _navigate();
      return;
    }
    final anchorLocation = anchor.location;
    final host = anchorLocation == null
        ? null
        : space.tabs.where((tab) {
            final current = tab.currentStudyTab;
            final location = current.location;
            return current.kind == anchor.kind &&
                current.resourceId == anchor.resourceId &&
                location != null &&
                location.bookId == anchorLocation.bookId &&
                location.chapter == anchorLocation.chapter;
          }).firstOrNull;
    if (host != null) {
      host.push(anchor);
      space.selectTab(host.uuid);
      _touchMru(space, host.uuid);
    } else {
      final tab = Tab(uuid: 'sample-${_openedCount++}', history: [anchor]);
      space
        ..addTab(tab)
        ..selectTab(tab.uuid);
      _touchMru(space, tab.uuid);
    }
    _recordSearch(anchor);
    _navigate();
  }

  /// The search-overlay path: the chosen anchor takes over the active tab
  /// — pushed onto the tab's own history, so the view it replaced stays
  /// navigable — instead of opening a second tab. Without an active tab
  /// it behaves like [openTab]. A choice identical to the current view is
  /// a no-op: pushing it would duplicate the history's top. Either way the
  /// choice is recorded in the space's recents.
  void overrideActiveTab(StudyTab anchor) {
    final tab = state.space.activeTab;
    if (tab == null) {
      openTab(anchor);
      return;
    }
    cancelTabCycle();
    _recordSearch(anchor);
    if (tab.currentStudyTab == anchor) return;
    tab.push(anchor);
    _navigate();
  }

  /// Opens a scripture reference from a cross-reference annotation or
  /// footnote link (`<Mat 19:4>`, `Genesis 5:32`) using the same passage
  /// lookup as search: the suggester resolves the book/chapter/verse in the
  /// active translation, then [openTab] opens or focuses its tab.
  Future<void> openReference(String reference) async {
    var cleaned = reference.trim();
    if (cleaned.startsWith('<') && cleaned.endsWith('>')) {
      cleaned = cleaned.substring(1, cleaned.length - 1).trim();
    }
    if (cleaned.isEmpty) return;
    try {
      final suggester = await ref.read(suggesterProvider.future);
      StudyTab? anchorFrom(List<SearchSuggestion> rows) =>
          rows.where((row) => row.anchor != null).firstOrNull?.anchor;
      var anchor = anchorFrom(await suggester.suggest(cleaned));
      if (anchor == null) {
        // Retry the normalized reference with its beginning verse when one
        // is present, otherwise verse 1. Compound references can parse a
        // trailing chapter as a verse ('Isaiah 36 and 37'); if that verse
        // is not carried, fall back to the chapter's first verse.
        final query = PassageQuery.parse(cleaned);
        if (query.bookText.isNotEmpty && query.chapter != null) {
          final beginningVerse = query.verse ?? 1;
          anchor = anchorFrom(
            await suggester.suggest(
              '${query.bookText} ${query.chapter}:$beginningVerse',
            ),
          );
          anchor ??= anchorFrom(
            await suggester.suggest('${query.bookText} ${query.chapter}'),
          );
        }
      }
      if (anchor == null) return;
      openTab(anchor);
    } catch (_) {
      // A malformed or unavailable reference is a no-op, never a crash.
    }
  }

  /// Changes which space is shown; unknown ids are ignored.
  void selectSpace(String spaceId) {
    if (!state.spaces.any((space) => space.uuid == spaceId)) return;
    cancelTabCycle();
    state.selectSpace(spaceId);
    _notify();
  }

  /// Creates a study space named [name] and enters it. A blank name is not
  /// a name: the call is refused, never thrown, and nothing changes.
  /// Returns the new space's id.
  String? createSpace(String name) {
    final trimmed = name.trim();
    if (trimmed.isEmpty || trimmed.length > studySpaceNameLimit) return null;
    cancelTabCycle();
    final space = StudySpace(
      uuid: _newSpaceId(),
      name: trimmed,
      tabs: const [],
    );
    state
      ..addSpace(space)
      ..selectSpace(space.uuid);
    _mruFor(space);
    _notify();
    return space.uuid;
  }

  /// Renames a study space. Unknown ids and blank names are refused.
  bool renameSpace(String spaceId, String name) {
    final space = state.spaces
        .where((candidate) => candidate.uuid == spaceId)
        .firstOrNull;
    if (space == null) return false;
    final trimmed = name.trim();
    if (trimmed.isEmpty || trimmed.length > studySpaceNameLimit) return false;
    space.rename(trimmed);
    _notify();
    return true;
  }

  /// Deletes a study space with everything it owned: its tabs and their
  /// scroll positions and panels, its visit log and its recents. The
  /// library always keeps a space, so the last one cannot go.
  bool deleteSpace(String spaceId) {
    final space = state.spaces
        .where((candidate) => candidate.uuid == spaceId)
        .firstOrNull;
    if (space == null || state.spaces.length == 1) return false;
    cancelTabCycle();
    for (final tab in space.tabs) {
      ref.read(readingPositionsProvider).forget(tab.uuid);
      ref.read(tabPanelProvider.notifier).forget(tab.uuid);
    }
    state.removeSpace(spaceId);
    _mruBySpace.remove(spaceId);
    ref.read(spaceRecordsProvider.notifier).forget(spaceId);
    _notify();
    return true;
  }

  /// Records the anchor now on screen in the active space's visit log.
  ///
  /// The space's own record of where the reader has been, kept beside the
  /// tab's back/forward stack rather than inside it: the stack is per tab
  /// and dies with the tab, this survives. Both are written by the same
  /// navigation, so they cannot drift apart.
  void _recordVisit() {
    final space = state.space;
    final anchor = space.activeTab?.currentStudyTab;
    if (anchor == null) return;
    ref.read(spaceRecordsProvider.notifier).recordVisit(anchor);
  }

  /// Notes that [anchor] was reached through search in the active space's
  /// recents. Fire-and-forget: tidying a verse reference to its chapter
  /// needs the book's display name, which loads asynchronously.
  void _recordSearch(StudyTab anchor) {
    unawaited(ref.read(spaceRecordsProvider.notifier).recordSearch(anchor));
  }

  /// Commits a navigation: the visit log, the rebuild, and the save.
  /// Mutations that do not move the reader — a rename, a space switch's
  /// bookkeeping — end at [_notify] alone: they are not places the reader
  /// went.
  void _navigate() {
    _recordVisit();
    _notify();
  }

  /// Switches the translation of the active tab to [resourceId], pushing a
  /// re-anchored study tab (same location, retitled for the new resource,
  /// e.g. 'John 1 KJV' becomes 'John 1 ASV') so the tab's per-chapter
  /// back/forward history can walk the switch back. Also makes
  /// [resourceId] the target for new searches.
  ///
  /// The tab keeps its translation when the target does not carry its book
  /// or the translation is not installed — the switch then only changes the
  /// search target, never breaks an open page into the new-tab state.
  Future<void> switchTranslation(String resourceId) async {
    ref.read(activeTranslationIdProvider.notifier).select(resourceId);
    final tab = state.space.activeTab;
    final anchor = tab?.currentStudyTab;
    final location = anchor?.location;
    if (tab == null ||
        anchor == null ||
        location == null ||
        anchor.kind != StudyTabKind.bible ||
        anchor.resourceId == resourceId) {
      return;
    }
    StudyTab? reanchored;
    try {
      final db = await ref.read(bibleDbForProvider(resourceId).future);
      final book = (await db.books())
          .where((book) => book.id == location.bookId)
          .firstOrNull;
      if (book == null) {
        return; // the target translation does not carry this book
      }
      reanchored = StudyTab(
        title:
            '${book.name} ${location.chapter} '
            '${resourceId.toUpperCase()}',
        kind: StudyTabKind.bible,
        resourceId: resourceId,
        location: location,
      );
    } catch (_) {
      return; // unknown translation: nothing to re-anchor into
    }
    tab.push(reanchored);
    _navigate();
  }

  /// Replaces the active bible tab's current anchor with the same location
  /// in [resourceId] when the anchor names a translation that is no longer
  /// installed (for example a persisted tab from before that translation was
  /// dropped). Unlike [switchTranslation] this is an in-place repair: an
  /// unavailable anchor is not kept as a broken back/forward history step.
  void resolveUnavailableTranslation(String resourceId) {
    final tab = state.space.activeTab;
    final anchor = tab?.currentStudyTab;
    if (tab == null ||
        anchor == null ||
        anchor.kind != StudyTabKind.bible ||
        anchor.resourceId == resourceId) {
      return;
    }
    final oldSuffix = ' ${anchor.resourceId.toUpperCase()}';
    final title = anchor.title.endsWith(oldSuffix)
        ? '${anchor.title.substring(0, anchor.title.length - oldSuffix.length)} '
              '${resourceId.toUpperCase()}'
        : '${anchor.title} ${resourceId.toUpperCase()}';
    tab.history[tab.historyIndex] = StudyTab(
      title: title,
      kind: anchor.kind,
      resourceId: resourceId,
      location: anchor.location,
    );
    _notify();
  }

  /// Navigates to an explicit reference — the address bar's book/chapter
  /// dropdowns (issue #12 / #35). Unlike a search choice this does NOT record
  /// recents: picking from the address is navigation, not search.
  ///
  /// On an active bible tab it pushes onto the tab's own history (so Back
  /// retraces it); on the new-tab page (`tab == null`) it opens a bible tab
  /// in the active translation. No-ops (never throws) when the active tab is
  /// non-bible, the book/chapter is unknown to the translation, or an active
  /// tab is already at the target location.
  Future<void> goToReference({
    required String bookId,
    required int chapter,
    int verse = 1,
  }) async {
    final tab = state.space.activeTab;
    final anchor = tab?.currentStudyTab;
    if (tab != null &&
        (anchor == null ||
            anchor.kind != StudyTabKind.bible ||
            anchor.location == null)) {
      return;
    }
    final String resourceId =
        anchor?.resourceId ?? ref.read(activeTranslationIdProvider);
    final shelf = await ref.read(bookshelfForProvider(resourceId).future);
    if (shelf == null) return;
    final book = shelf.byId(bookId);
    if (book == null || !shelf.chapters(bookId).contains(chapter)) return;
    final target = Location(bookId: bookId, chapter: chapter, verse: verse);
    if (tab != null && anchor?.location == target) return;
    final next = StudyTab(
      title: '${book.name} $chapter ${resourceId.toUpperCase()}',
      kind: StudyTabKind.bible,
      resourceId: resourceId,
      location: target,
    );
    if (tab != null) {
      cancelTabCycle();
      tab.push(next);
    } else {
      cancelTabCycle();
      final space = state.space;
      _mruFor(space);
      final existing = space.tabs.where((t) {
        final cur = t.currentStudyTab;
        final loc = cur.location;
        return cur.kind == StudyTabKind.bible &&
            cur.resourceId == resourceId &&
            loc != null &&
            loc.bookId == bookId &&
            loc.chapter == chapter;
      }).firstOrNull;
      if (existing != null) {
        if (existing.currentStudyTab != next) existing.push(next);
        space.selectTab(existing.uuid);
        _touchMru(space, existing.uuid);
      } else {
        final opened = Tab(uuid: 'sample-${_openedCount++}', history: [next]);
        space
          ..addTab(opened)
          ..selectTab(opened.uuid);
        _touchMru(space, opened.uuid);
      }
    }
    _navigate();
  }

  /// Walks the active tab one chapter along [delta] — minus one for the
  /// back arrow, plus one for the forward arrow — within its own
  /// translation. A book's first chapter steps into the previous book's
  /// last; a book's last chapter steps into the next book's first. The
  /// walk lands on the tab's own back/forward history, so the toolbar's
  /// Back/Forward retrace it.
  Future<void> stepChapter(int delta) async {
    if (delta != -1 && delta != 1) {
      throw ArgumentError.value(delta, 'delta', 'a chapter step is ±1');
    }
    final tab = state.space.activeTab;
    final anchor = tab?.currentStudyTab;
    final location = anchor?.location;
    if (tab == null ||
        anchor == null ||
        location == null ||
        anchor.kind != StudyTabKind.bible) {
      return;
    }
    final shelf = await ref.read(
      bookshelfForProvider(anchor.resourceId).future,
    );
    if (shelf == null) return;
    final target = delta < 0
        ? shelf.previous(location.bookId, location.chapter)
        : shelf.next(location.bookId, location.chapter);
    if (target == null) return; // the greyed extreme
    final book = shelf.byId(target.$1);
    if (book == null) return; // unknown book id: nothing to title it with
    tab.push(
      StudyTab(
        title:
            '${book.name} ${target.$2} '
            '${anchor.resourceId.toUpperCase()}',
        kind: StudyTabKind.bible,
        resourceId: anchor.resourceId,
        location: Location(bookId: target.$1, chapter: target.$2),
      ),
    );
    _navigate();
  }

  /// Steps the active tab's verse along [delta] — minus one for the panel's
  /// '<' arrow, plus one for '>' — within the anchor's own chapter: the
  /// extremes grey the arrows instead of crossing into another chapter
  /// (chapter moves stay with the reading view's chapter ring). The step
  /// pushes onto the tab's own history, so Back/Forward retrace it.
  Future<void> stepVerse(int delta) async {
    if (delta != -1 && delta != 1) {
      throw ArgumentError.value(delta, 'delta', 'a verse step is ±1');
    }
    final tab = state.space.activeTab;
    final anchor = tab?.currentStudyTab;
    final location = anchor?.location;
    if (tab == null ||
        anchor == null ||
        location == null ||
        anchor.kind != StudyTabKind.bible) {
      return;
    }
    final int verseCount;
    try {
      verseCount = await ref.read(
        verseCountProvider((
          anchor.resourceId,
          location.bookId,
          location.chapter,
        )).future,
      );
    } catch (_) {
      return; // the chapter's bounds are unknown: no step
    }
    final target = location.verse + delta;
    if (target < 1 || target > verseCount) return; // the greyed extreme
    tab.push(
      StudyTab(
        title: anchor.title,
        kind: StudyTabKind.bible,
        resourceId: anchor.resourceId,
        location: Location(
          bookId: location.bookId,
          chapter: location.chapter,
          verse: target,
        ),
      ),
    );
    _navigate();
  }

  /// Steps the active tab one anchor back through its own history. No-op
  /// at the history's bottom — the toolbar arrow greys there anyway.
  void back() => _stepHistory(state.space.activeTab);

  /// Steps the active tab one anchor forward through its own history.
  void forward() => _stepHistory(state.space.activeTab, back: false);

  void _stepHistory(Tab? tab, {bool back = true}) {
    if (tab == null) return;
    if (back ? !tab.canBack : !tab.canForward) return;
    if (back) {
      tab.back();
    } else {
      tab.forward();
    }
    _navigate();
  }

  /// Mutations are in place on the mutable library, so listeners must be
  /// told explicitly — see AGENTS.md for the rebuild contract.
  void _notify() {
    ref.notifyListeners();
    unawaited(ref.read(studyLibraryStoreProvider).save(state));
  }
}

final studySessionProvider = NotifierProvider<StudySession, StudyLibrary>(
  StudySession.new,
);

/// The persistence seam for the study library (spaces, tabs, and their history).
/// Plugs in here; state only speaks the interface. Override in tests to isolate.
final studyLibraryStoreProvider = Provider<StudyLibraryStore>(
  (ref) => MemoryStudyLibraryStore(),
);

/// The study library that seeds the session. A fresh mutable library per
/// provider container; a live connection or local storage is only another
/// implementation of this seam.
final studyLibraryProvider = Provider<StudyLibrary>(
  (ref) => buildDefaultLibrary(),
);

/// The translation the search index and suggestion anchors target, and the
/// default new tabs open in. The reference-address selector writes here (and
/// re-anchors the active tab through [StudySession.switchTranslation]).
/// The choice persists through [userPrefsStoreProvider] — the last chosen
/// translation is restored on startup, falling back to the bundled default
/// when nothing was stored or the stored id is not a known translation.
class ActiveTranslationState extends Notifier<String> {
  @override
  String build() {
    _load();
    return TranslationStore.bundled.first;
  }

  Future<void> _load() async {
    try {
      final id = (await ref.read(userPrefsStoreProvider).load())?.translationId;
      if (id != null && TranslationStore.bundled.contains(id)) {
        state = id;
      }
    } catch (_) {
      // A store that cannot load answers the bundled default; never a crash.
    }
  }

  /// Makes [id] the target translation. The selector only offers installed
  /// ids; nothing here throws on strangers — an uninstalled id simply reads
  /// through the fake's fallback attribution in previews.
  void select(String id) {
    if (id == state) return;
    state = id;
    unawaited(
      ref
          .read(userPrefsStoreProvider)
          .save(
            UserPrefs(
              themeSetting: ref.read(themeSettingProvider),
              translationId: id,
            ),
          ),
    );
  }
}

final activeTranslationIdProvider =
    NotifierProvider<ActiveTranslationState, String>(
      ActiveTranslationState.new,
    );

/// The installed translations: the bundled merged library copied into the
/// support directory. The ids answer immediately (the bundled set is
/// known) and refine to the library's contents once it opens.
final translationStoreProvider = FutureProvider<TranslationStore>((ref) async {
  final store = TranslationStore();
  await store.ensureBundled();
  return store;
});

/// The app-owned library: one file holding every installed scripture text.
/// Opens (creating when absent) the copy in the support directory. On the
/// web the real layer is out of scope and the callers get the fake before
/// they ever reach here.
final libraryProvider = FutureProvider<TranslationLibrary>((ref) async {
  // The bundled asset carries the merged library; nothing to merge on open.
  final store = await ref.watch(translationStoreProvider.future);
  return openMergedLibrary(await store.libraryPath(), const []);
});

/// The app-owned library: every content bit of every installed translation,
/// behind one connection, read through views.
final bibleCacheProvider = Provider<BibleCache>((ref) => BibleCache());

/// The translation ids the app can read today — the registry the selector
/// offers. Answers the bundled ids immediately and refines them into the
/// installed list once the library opens; when the library cannot open
/// (widget tests have no path provider) the bundled ids stand.
class InstalledTranslations extends Notifier<List<String>> {
  @override
  List<String> build() {
    _refine();
    return TranslationStore.bundled;
  }

  Future<void> _refine() async {
    try {
      final lib = await ref.read(libraryProvider.future);
      final installed = (await lib.select(lib.translations).get())
          .map((row) => row.translationId)
          .toList();
      if (installed.isEmpty) return;
      final order = TranslationStore.bundled;
      int rankOf(String id) =>
          order.contains(id) ? order.indexOf(id) : order.length;
      state = installed
        ..sort((a, b) {
          final byRank = rankOf(a) - rankOf(b);
          return byRank != 0 ? byRank : a.compareTo(b);
        });
    } catch (_) {
      // No support directory in tests: the bundled ids stand in.
    }
  }
}

final installedTranslationsProvider =
    NotifierProvider<InstalledTranslations, List<String>>(
      InstalledTranslations.new,
    );

/// A translation's display title, straight from its own metadata. Answers
/// the id uppercased when the metadata is missing.
final translationTitleForProvider = FutureProvider.family<String, String>((
  ref,
  resourceId,
) async {
  final db = await ref.watch(bibleDbForProvider(resourceId).future);
  final title = (await db.meta())['title'];
  return title == null || title.isEmpty ? resourceId.toUpperCase() : title;
});

/// The [BibleDB] for a translation id: a view on the library, cached once
/// per translation in the app-wide content cache (the cache is the budget,
/// shared across every translation — see [bibleCacheProvider]).
final bibleDbForProvider = FutureProvider.family<BibleDB, String>((
  ref,
  resourceId,
) async {
  if (kIsWeb) return const FakeBibleDB();
  final lib = await ref.watch(libraryProvider.future);
  return CachedBibleDB(
    TranslationBibleDB(lib, resourceId),
    resourceId: resourceId,
    cache: ref.watch(bibleCacheProvider),
  );
});

/// The active translation's [BibleDB].
final activeBibleDbProvider = FutureProvider<BibleDB>(
  (ref) => ref.watch(
    bibleDbForProvider(ref.watch(activeTranslationIdProvider)).future,
  ),
);

/// The one place content retrieval is chosen. Distinct from
/// [studyLibraryProvider]: this seam serves pages, not sessions. Each tab
/// resolves through its own translation id.
final pageStoreProvider = Provider<PageStore>(
  (ref) => BiblePageStore(
    dbFor: (resourceId) => ref.read(bibleDbForProvider(resourceId).future),
  ),
);

/// The searchable book catalog for one translation: names and abbreviations
/// indexed by prefix, restricted to the books that translation carries.
final bookIndexForProvider = FutureProvider.family<BookIndex, String>((
  ref,
  resourceId,
) async {
  final db = await ref.watch(bibleDbForProvider(resourceId).future);
  return BookIndex(await db.books());
});

/// The active translation's catalog — the suggester and history complete
/// through it. Keyword search does not go through here; it indexes each
/// hit's own translation via [bookIndexForProvider].
final bookIndexProvider = FutureProvider<BookIndex>((ref) async {
  return ref.watch(
    bookIndexForProvider(ref.watch(activeTranslationIdProvider)).future,
  );
});

/// The passage search engine over the active translation.
final suggesterProvider = FutureProvider<PassageSuggester>((ref) async {
  final db = await ref.watch(activeBibleDbProvider.future);
  return PassageSuggester(
    db: db,
    index: await ref.watch(bookIndexProvider.future),
    resourceId: ref.watch(activeTranslationIdProvider),
  );
});

/// The persistence seam for what a study space remembers — its visit log
/// and its recents, one key per space. Plugs in here; state only speaks the
/// interface. Override in tests to isolate.
final spaceRecordsStoreProvider = Provider<SpaceRecordsStore>(
  (ref) => MemorySpaceRecordsStore(),
);

/// What every study space remembers, keyed by space id: where the reader
/// has been and what they searched for. A space is a world of its own, so
/// neither log crosses into another space.
class SpaceRecordsState extends Notifier<Map<String, SpaceRecords>> {
  /// Spaces deleted while a load or search was still in flight. Nothing
  /// may write their memory back after they are gone.
  final _forgotten = <String>{};

  @override
  Map<String, SpaceRecords> build() {
    _load();
    return const {};
  }

  Future<void> _load() async {
    try {
      final loaded = await ref.read(spaceRecordsStoreProvider).load();
      if (loaded.isEmpty) return;
      // A visit recorded while the load was in flight wins over the file.
      state = {
        for (final spaceId in {...loaded.keys, ...state.keys})
          if (!_forgotten.contains(spaceId))
            spaceId: _merge(loaded[spaceId], state[spaceId]),
      };
    } catch (_) {
      // Degrades gracefully to no memory at all on read failure.
    }
  }

  /// The loaded records, with what was recorded in the meantime kept in
  /// front of them.
  SpaceRecords _merge(SpaceRecords? loaded, SpaceRecords? current) {
    if (loaded == null) return current!;
    if (current == null) return loaded;
    return SpaceRecords(
      visits: SpaceHistory(
        entries: _mergeEntries(
          loaded.visits.entries,
          current.visits.entries,
          (entry) => entry.studyTab,
        ),
      ),
      recents: SearchHistory(
        entries: _mergeEntries(
          loaded.recents.entries,
          current.recents.entries,
          (entry) => entry.studyTab,
        ),
      ),
    );
  }

  /// The current entries first, then the loaded ones that are not among
  /// them.
  List<E> _mergeEntries<E>(
    List<E> loaded,
    List<E> current,
    StudyTab Function(E) anchorOf,
  ) => [
    ...current,
    for (final entry in loaded)
      if (!current.any((other) => anchorOf(other) == anchorOf(entry))) entry,
  ];

  /// Records a visit to [anchor] in the active space's visit log — the
  /// space's own record of where the reader has been, beside the tab's
  /// back/forward stack rather than inside it.
  void recordVisit(StudyTab anchor) {
    final spaceId = ref.read(activeSpaceIdProvider);
    final records = state[spaceId] ?? SpaceRecords();
    _write(
      spaceId,
      SpaceRecords(
        visits: records.visits.record(anchor, DateTime.now()),
        recents: records.recents,
      ),
    );
  }

  /// Records a search hit in the active space's recents. Verse-level
  /// searches are recorded at chapter granularity: recents track chapters,
  /// never verses.
  Future<void> recordSearch(StudyTab anchor) async {
    if (anchor.kind != StudyTabKind.bible) return;
    final location = anchor.location;
    if (location == null) return;
    // The space the search happened in, captured before the book name
    // loads: switching spaces mid-load must not file the hit elsewhere.
    final spaceId = ref.read(activeSpaceIdProvider);
    final Book? book;
    try {
      book = (await ref.read(bookIndexProvider.future)).byId(location.bookId);
    } catch (_) {
      // No catalog — or the container is already gone. Recents are
      // best-effort: a missed hit never costs the reader the page.
      return;
    }
    if (!ref.mounted || book == null || _forgotten.contains(spaceId)) return;
    final records = state[spaceId] ?? SpaceRecords();
    _write(
      spaceId,
      SpaceRecords(
        visits: records.visits,
        recents: records.recents.record(
          StudyTab(
            title:
                '${book.name} ${location.chapter} '
                '${anchor.resourceId.toUpperCase()}',
            kind: anchor.kind,
            resourceId: anchor.resourceId,
            location: Location(
              bookId: location.bookId,
              chapter: location.chapter,
            ),
          ),
          DateTime.now(),
        ),
      ),
    );
  }

  /// Drops a space's memory — the space is gone.
  void forget(String spaceId) {
    _forgotten.add(spaceId);
    if (state.containsKey(spaceId)) {
      state = {
        for (final entry in state.entries)
          if (entry.key != spaceId) entry.key: entry.value,
      };
    }
    unawaited(ref.read(spaceRecordsStoreProvider).delete(spaceId));
  }

  void _write(String spaceId, SpaceRecords records) {
    if (_forgotten.contains(spaceId)) return;
    state = {...state, spaceId: records};
    unawaited(ref.read(spaceRecordsStoreProvider).save(spaceId, records));
  }
}

final spaceRecordsProvider =
    NotifierProvider<SpaceRecordsState, Map<String, SpaceRecords>>(
      SpaceRecordsState.new,
    );

/// The active space's visit log.
final activeSpaceVisitsProvider = Provider<SpaceHistory>((ref) {
  final spaceId = ref.watch(activeSpaceIdProvider);
  return ref.watch(
    spaceRecordsProvider.select(
      (records) => records[spaceId]?.visits ?? _emptyVisits,
    ),
  );
});

/// Most-visited bible chapters in the active study space (up to 3), ranked by
/// combined visit count per `(bookId, chapter)` with most-recent visit as a
/// tiebreaker. Powers the "Top in `space`" footer in the reference selector.
final topPassagesInActiveSpaceProvider = Provider<List<StudyTab>>((ref) {
  final visits = ref.watch(activeSpaceVisitsProvider);
  final byChapter =
      <(String, int), ({StudyTab anchor, int visits, DateTime lastVisited})>{};
  for (final entry in visits.entries) {
    final anchor = entry.studyTab;
    final loc = anchor.location;
    if (anchor.kind != StudyTabKind.bible || loc == null) continue;
    final key = (loc.bookId, loc.chapter);
    final existing = byChapter[key];
    if (existing == null) {
      byChapter[key] = (
        anchor: anchor,
        visits: entry.visits,
        lastVisited: entry.lastVisited,
      );
    } else {
      final newer = entry.lastVisited.isAfter(existing.lastVisited);
      byChapter[key] = (
        anchor: newer ? anchor : existing.anchor,
        visits: existing.visits + entry.visits,
        lastVisited: newer ? entry.lastVisited : existing.lastVisited,
      );
    }
  }
  final ranked = byChapter.values.toList()
    ..sort((a, b) {
      final byVisits = b.visits.compareTo(a.visits);
      return byVisits != 0 ? byVisits : b.lastVisited.compareTo(a.lastVisited);
    });
  return [for (final item in ranked.take(3)) item.anchor];
});

/// Reference shown in the browser bar's address selector when no tab is
/// active (new-tab page): the most recently visited bible chapter in the
/// active space's visit log, or Genesis 1 in the active translation when the
/// space has no visits yet.
final defaultReferenceProvider = Provider<StudyTab>((ref) {
  final translationId = ref.watch(activeTranslationIdProvider);
  final visits = ref.watch(activeSpaceVisitsProvider);
  final lastBible = visits.entries
      .map((entry) => entry.studyTab)
      .where(
        (anchor) =>
            anchor.kind == StudyTabKind.bible && anchor.location != null,
      )
      .firstOrNull;
  if (lastBible != null) {
    final loc = lastBible.location!;
    final oldSuffix = ' ${lastBible.resourceId.toUpperCase()}';
    final baseTitle = lastBible.title.endsWith(oldSuffix)
        ? lastBible.title.substring(
            0,
            lastBible.title.length - oldSuffix.length,
          )
        : lastBible.title;
    return StudyTab(
      title: '$baseTitle ${translationId.toUpperCase()}',
      kind: StudyTabKind.bible,
      resourceId: translationId,
      location: Location(bookId: loc.bookId, chapter: loc.chapter, verse: 1),
    );
  }
  return StudyTab(
    title: 'Genesis 1 ${translationId.toUpperCase()}',
    kind: StudyTabKind.bible,
    resourceId: translationId,
    location: const Location(bookId: 'gen', chapter: 1, verse: 1),
  );
});

/// The active space's search recents — the rows the suggester ranks first
/// and the new-tab page lists at rest.
final activeSpaceRecentsProvider = Provider<SearchHistory>((ref) {
  final spaceId = ref.watch(activeSpaceIdProvider);
  return ref.watch(
    spaceRecordsProvider.select(
      (records) => records[spaceId]?.recents ?? _emptyRecents,
    ),
  );
});

final _emptyVisits = SpaceHistory();
final _emptyRecents = SearchHistory();

/// The persistence seam for favourites — the store implementations (in
/// memory today, Hive-backed later) plug in here; state only speaks the
/// interface. Override in tests to isolate.
final favouritesStoreProvider = Provider<FavouritesStore>(
  (ref) => MemoryFavouritesStore(),
);

/// The user's favourited chapters, newest first. Favourites track chapters
/// (verse anchors fold to their chapter twin), and they are translation-
/// scoped: the anchor carries its `resourceId`, so 'Psalms 23 in KJV' and
/// 'Psalms 23 in ASV' are two favourites.
class FavouritesState extends Notifier<List<StudyTab>> {
  @override
  List<StudyTab> build() {
    _load();
    return const [];
  }

  Future<void> _load() async {
    try {
      state = await ref.read(favouritesStoreProvider).load();
    } catch (_) {
      // A store that cannot load answers the empty list; never a crash.
    }
  }

  /// The favourite for [anchor]'s chapter, when there is one.
  StudyTab? favouriteOf(StudyTab anchor) =>
      state.where((favourite) => sameChapter(favourite, anchor)).firstOrNull;

  bool isFavourite(StudyTab anchor) => favouriteOf(anchor) != null;

  /// Saves or removes [anchor]'s chapter.
  Future<void> toggle(StudyTab anchor) async {
    if (anchor.kind != StudyTabKind.bible || anchor.location == null) return;
    final store = ref.read(favouritesStoreProvider);
    final existing = favouriteOf(anchor);
    if (existing != null) {
      await store.remove(anchor);
      state = [
        for (final favourite in state)
          if (!sameChapter(favourite, anchor)) favourite,
      ];
    } else {
      final twin = chapterTwin(anchor);
      await store.add(twin);
      state = [twin, ...state];
    }
  }
}

final favouritesProvider = NotifierProvider<FavouritesState, List<StudyTab>>(
  FavouritesState.new,
);

/// What a tab's right panel is showing. The panel is for special cases —
/// reading tools around one anchor — never ordinary navigation. One more
/// request kind joins here when the verse tools land; the parallels stay
/// with [VersePanel].
sealed class RightPanelRequest {
  const RightPanelRequest();
}

/// The 'View all' favourites listing — the new-tab view's panel content.
final class FavouritesPanel extends RightPanelRequest {
  const FavouritesPanel();
}

/// The active tab's verse read across every installed translation. The
/// request carries no anchor of its own: the panel always mirrors the
/// owning tab's current anchor, so a chapter step re-seats it at that
/// chapter's first verse and a verse search shows the searched verse.
final class VersePanel extends RightPanelRequest {
  const VersePanel();
}

/// One panel entry: the request it last showed and whether it is open.
/// Closing keeps the request — reopening restores what the panel showed
/// — so only [forget] (a closed tab) truly drops one.
final class TabPanelEntry {
  const TabPanelEntry({required this.request, required this.open});

  final RightPanelRequest request;
  final bool open;
}

/// The panel map's key for the new-tab view, which is no tab of its own.
const newTabPanelKey = 'new-tab';

/// The right panel, per tab: each tab carries its own entry — switching
/// tabs swaps panels — and the new-tab view carries one under the reserved
/// [newTabPanelKey]. Closing a panel keeps its request; opening restores
/// it, falling back to the default content (the verse parallels on a
/// bible tab, the favourites elsewhere). Session-transient, like the
/// reading positions: nothing here reaches the persisted stores.
class TabPanelState extends Notifier<Map<String, TabPanelEntry>> {
  @override
  Map<String, TabPanelEntry> build() => const {};

  /// Opens [key]'s panel on [request], replacing whatever it showed.
  void open(String key, RightPanelRequest request) =>
      state = {...state, key: TabPanelEntry(request: request, open: true)};

  /// Hides [key]'s panel; its request is kept for the next open.
  void close(String key) {
    final entry = state[key];
    if (entry == null || !entry.open) return;
    state = {...state, key: TabPanelEntry(request: entry.request, open: false)};
  }

  /// Drops [key]'s entry entirely — a closed tab's panel goes with it.
  void forget(String key) => state = {
    for (final entry in state.entries)
      if (entry.key != key) entry.key: entry.value,
  };

  /// Hides [key]'s open panel, or opens it on its last request — or the
  /// default content when it has none: the verse parallels on a bible
  /// tab, the favourites elsewhere.
  void toggle(String key) {
    final entry = state[key];
    if (entry != null && entry.open) {
      close(key);
      return;
    }
    open(key, entry?.request ?? _defaultRequest(key));
  }

  RightPanelRequest _defaultRequest(String key) {
    if (key == newTabPanelKey) return const FavouritesPanel();
    final anchor = ref.read(activeTabProvider)?.currentStudyTab;
    return anchor != null && anchor.kind == StudyTabKind.bible
        ? const VersePanel()
        : const FavouritesPanel();
  }
}

final tabPanelProvider =
    NotifierProvider<TabPanelState, Map<String, TabPanelEntry>>(
      TabPanelState.new,
    );

/// One installed translation's reading of a verse: its title and the
/// text — null when the translation does not carry the verse.
final class TranslationVerse {
  const TranslationVerse({
    required this.resourceId,
    required this.title,
    this.text,
  });

  final String resourceId;

  /// The translation's own display title.
  final String title;

  /// The spanning row's text; null means the chapter or verse is not
  /// carried by this translation.
  final String? text;

  bool get carried => text != null;
}

/// The [VersePanel]'s rows: one translation's reading of the requested
/// verse per installed translation, in the registry's order. Hydration
/// goes through each translation's `verseRows` — spans stay intact.
final versesAcrossTranslationsProvider =
    FutureProvider.family<List<TranslationVerse>, StudyTab>((
      ref,
      anchor,
    ) async {
      final location = anchor.location;
      if (anchor.kind != StudyTabKind.bible || location == null) {
        return const [];
      }
      final installed = ref.watch(installedTranslationsProvider);
      final rows = <TranslationVerse>[];
      for (final resourceId in installed) {
        final title = await ref.watch(
          translationTitleForProvider(resourceId).future,
        );
        TranslationVerse? row;
        try {
          final db = await ref.watch(bibleDbForProvider(resourceId).future);
          final verseRows = await db.verseRows(
            location.bookId,
            location.chapter,
          );
          final passage = verseRows
              .where(
                (passage) =>
                    passage.start <= location.verse &&
                    location.verse <= passage.end,
              )
              .firstOrNull;
          if (passage != null) {
            row = TranslationVerse(
              resourceId: resourceId,
              title: title,
              text: passage.text,
            );
          }
        } catch (_) {
          // An unopenable translation answers nothing — the panel stays honest.
        }
        row ??= TranslationVerse(resourceId: resourceId, title: title);
        rows.add(row);
      }
      return rows;
    });

/// The search rows for a query: reference completions from the passage
/// suggester, or keyword (full-text) hits under a 'Verses' heading when the
/// query is not a reference. When the user is obviously typing a reference,
/// keyword suggestions are omitted to keep the chrome clean and focused.
/// Keyed by the query text — explicitly autoDispose, so stale keystrokes
/// are dropped.
final searchSuggestionsProvider = FutureProvider.autoDispose
    .family<List<SearchSuggestion>, String>((ref, query) async {
      final passage = await (await ref.watch(suggesterProvider.future))
          .suggest(query, history: ref.watch(activeSpaceRecentsProvider));
      if (query.trim().isEmpty) return passage;

      final hasReferences = passage.any((row) => row.anchor != null);
      final isReferenceHint = passage.any(
        (row) =>
            row.anchor == null &&
            (row.detail.contains('chapters') || row.detail.contains('verses')),
      );

      if (hasReferences || isReferenceHint) {
        // Query is a scripture reference. Only show reference completions
        // and honest bounds hints — never full-text keyword suggestions.
        return passage;
      }

      final verses = await ref.watch(verseHitsProvider(query).future);
      if (verses.isEmpty) return passage;

      const heading = SearchSuggestion(label: '', detail: 'Verses');
      return [heading, ...verses];
    });

/// The on-device verse keyword-search index: built from the installed
/// translations' published files, reconciled at open (installs are
/// stamp-driven deltas; removals drop a source's documents; a tokenizer
/// identity change rebuilds). Null data means full-text search is
/// unavailable on this device — the UI shows its quiet unavailable line,
/// never a crash. The web answers the in-memory fake so
/// `flutter run -d chrome` keeps a working preview.
final searchIndexProvider = FutureProvider<SearchIndex?>((ref) async {
  if (kIsWeb) return FakeSearchIndex();
  try {
    final store = await ref.watch(translationStoreProvider.future);
    final lib = await ref.watch(libraryProvider.future);
    final installed = await lib.select(lib.translations).get();
    if (installed.isEmpty) return null;
    final libraryPath = await store.libraryPath();
    final sources = <SourceTranslation>[];
    for (final row in installed) {
      sources.add(
        SourceTranslation(
          id: row.translationId,
          path: libraryPath,
          contentSha256: row.contentSha256,
          language: row.language.isEmpty ? 'eng' : row.language,
        ),
      );
    }
    final index = await SearchIndexImpl.open(
      await store.writablePath('search.sqlite'),
      sources,
    );
    ref.onDispose(() {
      index?.close();
    });
    return index;
  } catch (_) {
    return null;
  }
});

/// How many keyword hits the merged cross-translation list keeps — the
/// top-50 cap the keyword search offers, shared across the translations.
/// (Reference completions keep their own tighter caps in the suggester;
/// this cap is only for typed text that does not match a reference.)
const verseHitLimit = 50;

/// Keyword (full-text) hits for a query, hydrated into selectable rows —
/// searched across **every installed translation**, one row per verse hit,
/// opened at its chapter with the verse kept in the location (the reading
/// view seats there). The detail line leads with the translation's short
/// code before the naive snippet of the spanning row's text, so a
/// cross-translation list reads honestly.
///
/// Each translation's hits arrive already ranked (bm25, then canonically)
/// from its own scoped index query; the merge round-robins the sources in
/// registry order — every installed translation contributes its next-best
/// hit before any repeats — capped at [verseHitLimit] overall, then
/// deduplicates by reference so one verse surfaces once, preferring the
/// user's current translation. Keyed by the raw query and autoDispose —
/// the same stale-keystroke-drop contract as the reference rows.
final verseHitsProvider = FutureProvider.autoDispose
    .family<List<SearchSuggestion>, String>((ref, query) async {
      final tokens = tokensOf(query);
      final index = await ref.watch(searchIndexProvider.future);
      if (index == null || tokens.isEmpty) return const [];
      final installed = ref.watch(installedTranslationsProvider);
      final perSource = <List<VerseHit>>[];
      for (final resourceId in installed) {
        try {
          final hits = await index.search(
            query,
            sourceId: resourceId,
            limit: verseHitLimit,
          );
          if (hits.isNotEmpty) perSource.add(hits);
        } catch (_) {
          // An unsearchable translation contributes nothing — never a crash.
        }
      }
      // Deduplicate by reference while merging: the same verse surfaces
      // once, in the user's current translation when it has a hit there,
      // otherwise in the translation whose hit came first. Merged order is
      // kept — the preferred reading only replaces the row that represents
      // it — and duplicates never consume the top-20 budget.
      final preferred = ref.watch(activeTranslationIdProvider);
      final chosen = <(String, int, int), VerseHit>{};
      final order = <(String, int, int)>[];
      for (var cursor = 0; chosen.length < verseHitLimit; cursor++) {
        var progressed = false;
        for (final hits in perSource) {
          if (cursor >= hits.length) continue;
          progressed = true;
          final hit = hits[cursor];
          final key = (hit.bookId, hit.chapter, hit.verseStart);
          final existing = chosen[key];
          if (existing == null) {
            chosen[key] = hit;
            order.add(key);
          } else if (hit.sourceId == preferred &&
              existing.sourceId != preferred) {
            chosen[key] = hit;
          }
          if (chosen.length >= verseHitLimit) break;
        }
        if (!progressed) break;
      }
      final rows = <SearchSuggestion>[];
      for (final key in order) {
        final hit = chosen[key]!;
        final (bookId, chapter, verseStart) = key;
        try {
          final resourceId = hit.sourceId;
          final book = (await ref.watch(
            bookIndexForProvider(resourceId).future,
          )).byId(bookId);
          if (book == null) continue;
          final passage =
              (await ref
                      .watch(bibleDbForProvider(resourceId).future)
                      .then((db) => db.verseRows(bookId, chapter)))
                  .where((passage) => passage.start == verseStart)
                  .firstOrNull;
          final span = verseStart == hit.verseEnd
              ? '$verseStart'
              : '$verseStart–${hit.verseEnd}';
          rows.add(
            SearchSuggestion(
              label: '${book.name} $chapter:$span',
              detail: passage == null
                  ? resourceId.toUpperCase()
                  : '${resourceId.toUpperCase()} · '
                        '${verseSnippet(plainVerseText(passage.text), tokens)}',
              anchor: StudyTab(
                title:
                    '${book.name} $chapter '
                    '${resourceId.toUpperCase()}',
                kind: StudyTabKind.bible,
                resourceId: resourceId,
                location: Location(
                  bookId: bookId,
                  chapter: chapter,
                  verse: verseStart,
                ),
              ),
              fromKeywordSearch: true,
            ),
          );
        } catch (_) {
          // A hit whose translation cannot answer drops out quietly.
        }
      }
      return rows;
    });

/// The new-tab page's stored query, per study space: what the search field
/// held when the reader last left that space's page. Returning to the page
/// restores the query and its results instead of a fresh empty field —
/// recents and favourites only show once the field is cleared. A space
/// keeps its own draft: the page belongs to the space, query and all.
/// Session-scoped in-memory state, written by the search field as the user
/// types.
class NewTabQueryState extends Notifier<Map<String, String>> {
  @override
  Map<String, String> build() => const {};

  void set(String spaceId, String query) {
    if (state[spaceId] == query) return;
    state = {...state, spaceId: query};
  }
}

final newTabQueryProvider =
    NotifierProvider<NewTabQueryState, Map<String, String>>(
      NewTabQueryState.new,
    );

/// The active space's stored new-tab query.
final activeNewTabQueryProvider = Provider<String>((ref) {
  final spaceId = ref.watch(activeSpaceIdProvider);
  return ref.watch(
    newTabQueryProvider.select((queries) => queries[spaceId] ?? ''),
  );
});

/// The active space's id.
final activeSpaceIdProvider = Provider<String>(
  (ref) => ref.watch(
    studySessionProvider.select((library) => library.activeSpaceId),
  ),
);

final activeSpaceProvider = Provider<StudySpace>(
  (ref) => ref.watch(studySessionProvider).space,
);

// Watches the session directly, not via [activeSpaceProvider]: the library
// and its spaces mutate in place, so an identity-inspecting derivation
// would never see a change it did not cause itself.
final activeTabProvider = Provider<Tab?>(
  (ref) => ref.watch(studySessionProvider).space.activeTab,
);

/// The request of the panel belonging to what is on screen, when it is
/// open — the active tab's own entry, or the new-tab view's under
/// [newTabPanelKey]. Null means the panel is closed there (its last
/// request stays stored). Watches the session directly (see the note on
/// [activeTabProvider]): the key must follow the live session, or a tab
/// switch would keep showing the previous tab's panel.
final activePanelProvider = Provider<RightPanelRequest?>((ref) {
  final key = ref.watch(
    activeTabProvider.select((tab) => tab?.uuid ?? newTabPanelKey),
  );
  final entry = ref.watch(tabPanelProvider.select((panels) => panels[key]));
  return entry != null && entry.open ? entry.request : null;
});

/// Monotonic counter bumped by Cmd/Ctrl+L (and by nothing else). Whichever
/// search field is mounted — the browser bar's on reading pages, the inline
/// field on the new-tab page — listens for an increase and focuses itself
/// (selecting any existing text). A counter
/// (not a bool) so repeated presses re-focus even if focus never left.
final searchFocusRequestProvider =
    NotifierProvider<SearchFocusRequestState, int>(SearchFocusRequestState.new);

class SearchFocusRequestState extends Notifier<int> {
  @override
  int build() => 0;

  /// Asks the mounted search field to take focus (see provider doc).
  void request() => state = state + 1;
}

/// Whether any browser-bar menu (address pickers, search results, drop-up)
/// is currently open. The reading page's global arrow-key handler checks
/// this and stands down while a menu is up, because hardware key handlers
/// all run and cannot rely on the focus tree to stop an event. The bar
/// sets it true on open and false on close; menus also clear it on dispose.
final navMenuOpenProvider = NotifierProvider<NavMenuOpenState, bool>(
  NavMenuOpenState.new,
);

class NavMenuOpenState extends Notifier<bool> {
  @override
  bool build() => false;

  void setOpen(bool open) => state = open;
}

/// Whether the full-screen reference selector is currently open over the
/// reading area. Shared between the shell (which mounts the selector), both
/// desktop and mobile browser bars (which toggle it and highlight their
/// reference chip), and the reading page's global keyboard handlers.
final referenceSelectorOpenProvider =
    NotifierProvider<ReferenceSelectorOpenState, bool>(
      ReferenceSelectorOpenState.new,
    );

class ReferenceSelectorOpenState extends Notifier<bool> {
  @override
  bool build() => false;

  void open() => state = true;

  void close() => state = false;

  void toggle() => state = !state;
}

/// Whether a physical keyboard or mouse is present on the device.
///
/// Shortcut indicators (`ShortcutHint`) are gated on this rather than on
/// viewport width, so tablets without a keyboard stay uncluttered while
/// phones or narrow desktop windows with keyboard/mouse input still surface
/// them.
///
/// Desktop platforms (`macOS`, `windows`, `linux`) default to `true`.
/// Other platforms (`iOS`, `android`, mobile web) use Flutter's built-in
/// `RendererBinding.instance.mouseTracker` (mouse/trackpad connection) and
/// `HardwareKeyboard.instance` (physical key events) with no native channels.
final hardwareKeyboardConnectedProvider =
    NotifierProvider<HardwareKeyboardConnectedState, bool>(
      HardwareKeyboardConnectedState.new,
    );

class HardwareKeyboardConnectedState extends Notifier<bool> {
  @override
  bool build() {
    final isDesktop =
        defaultTargetPlatform == TargetPlatform.macOS ||
        defaultTargetPlatform == TargetPlatform.windows ||
        defaultTargetPlatform == TargetPlatform.linux;
    if (isDesktop) return true;

    final mouseTracker = RendererBinding.instance.mouseTracker;
    var seenHardwareKey = false;

    void onMouseChange() {
      state = seenHardwareKey || mouseTracker.mouseIsConnected;
    }

    bool onKeyEvent(KeyEvent event) {
      if (event is KeyDownEvent && !seenHardwareKey) {
        seenHardwareKey = true;
        state = true;
      }
      return false;
    }

    mouseTracker.addListener(onMouseChange);
    HardwareKeyboard.instance.addHandler(onKeyEvent);
    ref.onDispose(() {
      mouseTracker.removeListener(onMouseChange);
      HardwareKeyboard.instance.removeHandler(onKeyEvent);
    });

    return mouseTracker.mouseIsConnected;
  }
}

/// How many verses the chapter of [key] — a (translation, book, chapter)
/// triple — carries, in that translation. Zero when the translation
/// answers nothing; the panel's verse arrows grey past the real bounds.
/// AutoDispose: the wrapped db's LRU layer serves repeats, so retention
/// here would only accumulate entries for anchors no panel shows.
final verseCountProvider = FutureProvider.autoDispose
    .family<int, (String, String, int)>((ref, key) async {
      final (resourceId, bookId, chapter) = key;
      final db = await ref.watch(bibleDbForProvider(resourceId).future);
      final verses = await db.verses(bookId, chapter);
      return verses.fold<int>(0, (max, verse) => verse > max ? verse : max);
    });

/// The verse numbers available in `(resourceId, bookId, chapter)`, ascending.
final chapterVersesProvider = FutureProvider.autoDispose
    .family<List<int>, (String, String, int)>((ref, key) async {
      final (resourceId, bookId, chapter) = key;
      final db = await ref.watch(bibleDbForProvider(resourceId).future);
      return db.verses(bookId, chapter);
    });

/// Plain-text preview of a single verse in `(resourceId, bookId, chapter,
/// verse)` for the full-screen reference selector's verse step. Null when the
/// chapter or verse text is unavailable.
final versePreviewProvider = FutureProvider.autoDispose
    .family<String?, (String, String, int, int)>((ref, key) async {
      final (resourceId, bookId, chapter, verse) = key;
      final db = await ref.watch(bibleDbForProvider(resourceId).future);
      final rows = await db.verseRows(bookId, chapter);
      final match = rows
          .where((row) => row.start <= verse && verse <= row.end)
          .firstOrNull;
      if (match == null) return null;
      final text = plainVerseText(match.text).trim();
      return text.isEmpty ? null : text;
    });

/// The chapter destinations around the active tab's anchor: where the
/// reading view's arrows lead, and whether they lead anywhere. Nulls mark
/// the greyed extremes (the first and the last chapter the translation
/// carries); the whole cursor is null for commentary tabs, which have no
/// chapter ring to walk.
final chapterCursorProvider = FutureProvider<ChapterCursor?>((ref) async {
  final anchor = ref.watch(
    studySessionProvider.select(
      (library) => library.space.activeTab?.currentStudyTab,
    ),
  );
  final location = anchor?.location;
  if (anchor == null || anchor.kind != StudyTabKind.bible || location == null) {
    return const ChapterCursor();
  }
  final shelf = await ref.watch(bookshelfForProvider(anchor.resourceId).future);
  if (shelf == null) return const ChapterCursor();
  return ChapterCursor(
    previous: shelf.previous(location.bookId, location.chapter),
    next: shelf.next(location.bookId, location.chapter),
  );
});

/// Where the arrows lead: the resource-relative book and chapter. Records
/// carry no titles — the UI resolves them from the same bookshelf.
final class ChapterCursor {
  const ChapterCursor({this.previous, this.next});

  final (String, int)? previous;
  final (String, int)? next;

  bool get canPrevious => previous != null;
  bool get canNext => next != null;
}

/// The walking ground for chapter navigation of one translation, built once
/// per translation and kept alive with it.
final bookshelfForProvider = FutureProvider.family<Bookshelf?, String>((
  ref,
  resourceId,
) async {
  final db = await ref.watch(bibleDbForProvider(resourceId).future);
  return loadBookshelf(db);
});

/// The per-tab reading scroll memory, session-scoped: for each tab, the
/// anchor its scroll position was saved under and the offset itself. A
/// tab switch away and back restores the offset the user left the page
/// at instead of re-seating the anchor; a fresh navigation in the tab
/// (anchor changed) still seats the new anchor. Deliberately in-memory
/// and never notified — it is view smoothing, not session state: nothing
/// to persist, nothing to rebuild, closed tabs leave entries until the
/// session dies (bounded by the tabs a session opens).
final readingPositionsProvider = Provider<ReadingPositions>(
  (ref) => ReadingPositions(),
);

final class ReadingPositions {
  final _positions = <String, (StudyTab, double)>{};

  /// The offset [tabUuid]'s view was last scrolled to and the anchor it
  /// was saved under, or null when the tab has no remembered position.
  (StudyTab, double)? forTab(String tabUuid) => _positions[tabUuid];

  void remember(String tabUuid, StudyTab anchor, double offset) =>
      _positions[tabUuid] = (anchor, offset);

  /// Drops a closed tab's entry — its uuid never comes back.
  void forget(String tabUuid) => _positions.remove(tabUuid);
}

/// The active tab's page, resolved asynchronously through the page store.
/// Null data means the tab references nothing resolvable — the new-tab
/// state; loading is a page on its way.
///
/// Watches the session's *current anchor* by selection, not the tab object:
/// navigation mutates tabs in place (same `Tab` identity), so an
/// identity-stable derivation would never see the new anchor (see
/// AGENTS.md's rebuild contract).
final pageProvider = FutureProvider<TabPage?>((ref) async {
  final tab = ref.watch(activeTabProvider);
  final anchor = ref.watch(
    studySessionProvider.select(
      (library) => library.space.activeTab?.currentStudyTab,
    ),
  );
  if (tab == null || anchor == null) return null;
  return ref.watch(pageStoreProvider).pageFor(anchor);
});

/// Resolves a single-line verse excerpt for a sidebar tab's current anchor.
/// AutoDispose, keyed by anchor: the wrapped db's LRU layer serves repeats,
/// so entries need not outlive the tabs watching them.
final tabExcerptProvider = FutureProvider.autoDispose.family<String?, StudyTab>(
  (ref, anchor) async {
    final page = await ref.watch(pageStoreProvider).pageFor(anchor);
    if (page == null || page.passages.isEmpty) return null;
    final verse = anchor.location?.verse ?? 1;
    final passage =
        page.passages
            .where((p) => p.start <= verse && verse <= p.end)
            .firstOrNull ??
        page.passages.first;
    final text = plainVerseText(passage.text);
    return text.isEmpty ? null : text;
  },
);
