import 'package:bowser/data/fake_bible_db.dart';
import 'package:bowser/data/fake_search_index.dart';
import 'package:bowser/data/memory_study_library_store.dart';
import 'package:bowser/data/memory_user_prefs_store.dart';
import 'package:bowser/models/study_library.dart';
import 'package:bowser/models/tab.dart';
import 'package:bowser/models/user_prefs.dart';
import 'package:bowser/state/shell_state.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

/// The fake answers every translation id: these tests exercise the session
/// and page-store seams, not the database layer.
final _fakeDbOverride = [
  bibleDbForProvider.overrideWith(
    (ref, resourceId) async => FakeBibleDB(resourceId: resourceId),
  ),
  searchIndexProvider.overrideWith((ref) async => FakeSearchIndex()),
];

const _johnAnchor = StudyTab(
  title: 'John 1',
  kind: StudyTabKind.bible,
  resourceId: 'kjv',
  location: Location(bookId: 'john', chapter: 1),
);

const _genesisAnchor = StudyTab(
  title: 'Genesis 1',
  kind: StudyTabKind.bible,
  resourceId: 'kjv',
  location: Location(bookId: 'gen', chapter: 1),
);

const _psalmAnchor = StudyTab(
  title: 'Psalms 23',
  kind: StudyTabKind.bible,
  resourceId: 'kjv',
  location: Location(bookId: 'ps', chapter: 23),
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('selection updates the active tab in the session', () async {
    final container = ProviderContainer.test(overrides: _fakeDbOverride);
    addTearDown(container.dispose);
    // The workspace starts empty: opening an anchor creates its tab.
    final session = container.read(studySessionProvider.notifier);
    session.openTab(_johnAnchor);
    expect(container.read(activeTabProvider)?.uuid, 'sample-0');
    expect((await container.read(pageProvider.future))?.title, 'John 1');

    session.selectTab('missing');
    expect(container.read(activeTabProvider)?.uuid, 'sample-0');
    session.selectTab(null);
    expect(container.read(activeTabProvider), isNull);
    expect(await container.read(pageProvider.future), isNull);
  });

  test('closing a tab focuses the next entry in the MRU stack', () async {
    final container = ProviderContainer.test(overrides: _fakeDbOverride);
    addTearDown(container.dispose);
    final session = container.read(studySessionProvider.notifier);
    // Opening John then Genesis directly puts John right behind Genesis.
    session
      ..openTab(_johnAnchor)
      ..openTab(_genesisAnchor);
    expect(container.read(activeSpaceProvider).tabs.map((tab) => tab.uuid), [
      'sample-0',
      'sample-1',
    ]);
    expect(container.read(activeTabProvider)?.uuid, 'sample-1');

    // Closing the active tab focuses the previous MRU entry (John).
    session.closeTab('sample-1');
    expect(container.read(activeTabProvider)?.uuid, 'sample-0');

    // Visiting the new-tab page and opening a tab from it puts the new-tab
    // page directly behind the new tab in the MRU stack.
    session
      ..selectTab(null)
      ..openTab(_psalmAnchor);
    expect(container.read(activeTabProvider)?.uuid, 'sample-2');

    // Closing that newly opened tab returns to the new-tab page.
    session.closeTab('sample-2');
    expect(container.read(activeTabProvider), isNull);
    expect(container.read(activeSpaceProvider).tabs.map((tab) => tab.uuid), [
      'sample-0',
    ]);

    // With three tabs, visiting an older tab and closing it returns to the
    // most recently visited tab rather than its left neighbor.
    session
      ..openTab(_genesisAnchor) // sample-3
      ..openTab(
        _psalmAnchor,
      ) // sample-4: MRU [sample-4, sample-3, null, sample-0]
      ..selectTab('sample-0'); // MRU [sample-0, sample-4, sample-3, null]
    session.closeTab('sample-0');
    expect(container.read(activeTabProvider)?.uuid, 'sample-4');

    // Closing an inactive tab keeps the active tab unchanged.
    session.closeTab('sample-3');
    expect(container.read(activeTabProvider)?.uuid, 'sample-4');

    // Closing the last tab leaves the space empty on the new-tab page.
    session.closeTab('sample-4');
    expect(container.read(activeTabProvider), isNull);
    expect(container.read(activeSpaceProvider).tabs, isEmpty);
  });

  test(
    'reordering tabs updates order, preserves active tab, and persists',
    () async {
      final store = MemoryStudyLibraryStore();
      final container = ProviderContainer.test(
        overrides: [
          ..._fakeDbOverride,
          studyLibraryStoreProvider.overrideWithValue(store),
        ],
      );
      addTearDown(container.dispose);

      final session = container.read(studySessionProvider.notifier);
      session
        ..openTab(_johnAnchor)
        ..openTab(_genesisAnchor)
        ..openTab(_psalmAnchor);
      expect(container.read(activeSpaceProvider).tabs.map((t) => t.uuid), [
        'sample-0',
        'sample-1',
        'sample-2',
      ]);
      expect(container.read(activeTabProvider)?.uuid, 'sample-2');

      var notifications = 0;
      container.listen(studySessionProvider, (_, _) => notifications++);

      session.reorderTab(0, 2);
      expect(notifications, 1);
      expect(container.read(activeSpaceProvider).tabs.map((t) => t.uuid), [
        'sample-1',
        'sample-2',
        'sample-0',
      ]);
      expect(container.read(activeTabProvider)?.uuid, 'sample-2');

      // Persisted snapshot carries the updated order.
      final saved = await store.load();
      expect(saved, isNotNull);
      final roundTripped = StudyLibrary.fromJson(saved!.toJson());
      expect(roundTripped.space.tabs.map((t) => t.uuid), [
        'sample-1',
        'sample-2',
        'sample-0',
      ]);

      // Out-of-range and same-index moves are ignored without notifying.
      session.reorderTab(-1, 0);
      session.reorderTab(0, 3);
      session.reorderTab(1, 1);
      expect(notifications, 1);
    },
  );

  test('reordering tabs in the sidebar does not alter the MRU stack', () {
    final container = ProviderContainer.test(overrides: _fakeDbOverride);
    addTearDown(container.dispose);
    final session = container.read(studySessionProvider.notifier);

    // Build sidebar order [sample-0, sample-1, sample-2] and
    // MRU stack [sample-0, sample-2, sample-1, null].
    session
      ..openTab(_johnAnchor) // sample-0
      ..openTab(_genesisAnchor) // sample-1
      ..openTab(_psalmAnchor) // sample-2
      ..selectTab('sample-0');

    // Rearrange the sidebar tabs to [sample-2, sample-1, sample-0].
    session
      ..reorderTab(0, 2)
      ..reorderTab(0, 1);
    expect(container.read(activeSpaceProvider).tabs.map((t) => t.uuid), [
      'sample-2',
      'sample-1',
      'sample-0',
    ]);
    expect(container.read(activeTabProvider)?.uuid, 'sample-0');

    // Cycling still walks the unchanged MRU stack [sample-0, sample-2, sample-1, null].
    session.cycleTab(TabCycleDirection.next);
    expect(container.read(tabCycleProvider)?.selectedTabId, 'sample-2');
    session.cycleTab(TabCycleDirection.next);
    expect(container.read(tabCycleProvider)?.selectedTabId, 'sample-1');
    session.cycleTab(TabCycleDirection.next);
    expect(container.read(tabCycleProvider)?.selectedTabId, isNull);
    session.cycleTab(TabCycleDirection.next);
    expect(container.read(tabCycleProvider)?.selectedTabId, 'sample-0');
    session.commitTabCycle();

    // Closing the active tab still focuses the next MRU entry (sample-2),
    // not its sidebar neighbor (sample-1).
    session.closeTab('sample-0');
    expect(container.read(activeTabProvider)?.uuid, 'sample-2');
  });

  test(
    'tab cycling walks the MRU stack deferred until commit and cancels cleanly',
    () {
      final container = ProviderContainer.test(overrides: _fakeDbOverride);
      addTearDown(container.dispose);
      final session = container.read(studySessionProvider.notifier);
      // Empty space: cycling is a no-op.
      session.cycleTab(TabCycleDirection.next);
      expect(container.read(tabCycleProvider), isNull);
      expect(container.read(activeTabProvider), isNull);

      // Build MRU: [sample-1 (Genesis), null (new-tab), sample-0 (John)].
      session
        ..openTab(_johnAnchor)
        ..selectTab(null)
        ..openTab(_genesisAnchor);
      expect(container.read(activeTabProvider)?.uuid, 'sample-1');

      // Stepping mid-cycle (Ctrl held) updates tabCycleProvider without
      // switching the active tab or reshuffling the MRU stack.
      session.cycleTab(TabCycleDirection.next);
      expect(container.read(tabCycleProvider)?.selectedTabId, isNull);
      expect(container.read(activeTabProvider)?.uuid, 'sample-1');

      session.cycleTab(TabCycleDirection.next);
      expect(container.read(tabCycleProvider)?.selectedTabId, 'sample-0');
      expect(container.read(activeTabProvider)?.uuid, 'sample-1');

      session.cycleTab(TabCycleDirection.next);
      expect(
        container.read(tabCycleProvider)?.selectedTabId,
        'sample-1',
        reason: 'the end wraps back to the start of the MRU stack',
      );
      session.cycleTab(TabCycleDirection.previous);
      expect(
        container.read(tabCycleProvider)?.selectedTabId,
        'sample-0',
        reason: 'going backwards from the start wraps to the least recent',
      );

      // Cancelling dismisses the cycle without switching tabs or reshuffling.
      session.cancelTabCycle();
      expect(container.read(tabCycleProvider), isNull);
      expect(container.read(activeTabProvider)?.uuid, 'sample-1');

      // Stepping to sample-0 and committing switches active tab and promotes
      // sample-0 to the top: [sample-0, sample-1, null].
      session
        ..cycleTab(TabCycleDirection.next)
        ..cycleTab(TabCycleDirection.next)
        ..commitTabCycle();
      expect(container.read(tabCycleProvider), isNull);
      expect(container.read(activeTabProvider)?.uuid, 'sample-0');

      // Next single Ctrl+Tab + commit jumps straight back to sample-1.
      session
        ..cycleTab(TabCycleDirection.next)
        ..commitTabCycle();
      expect(
        container.read(activeTabProvider)?.uuid,
        'sample-1',
        reason: 'the previously active tab is now next in recency order',
      );

      // Direct card click via commitTabCycleTo jumps to any entry in stack.
      session
        ..cycleTab(TabCycleDirection.next)
        ..commitTabCycleTo(null);
      expect(container.read(tabCycleProvider), isNull);
      expect(container.read(activeTabProvider), isNull);

      // MRU stacks stay isolated per space and prune cleanly on deleteSpace.
      final secondId = session.createSpace('Second')!;
      session
        ..openTab(_psalmAnchor) // sample-2, MRU [sample-2, null]
        ..cycleTab(TabCycleDirection.next)
        ..commitTabCycle();
      expect(container.read(activeTabProvider), isNull);

      session.selectSpace('default');
      // Default space's MRU is [null, sample-1, sample-0].
      expect(container.read(activeTabProvider), isNull);
      session
        ..cycleTab(TabCycleDirection.next)
        ..commitTabCycle();
      expect(container.read(activeTabProvider)?.uuid, 'sample-1');

      expect(session.deleteSpace(secondId), isTrue);
    },
  );

  test('switching spaces works within the default library', () {
    final container = ProviderContainer.test(overrides: _fakeDbOverride);
    addTearDown(container.dispose);
    expect(container.read(activeSpaceProvider).name, 'Default');
    container.read(studySessionProvider.notifier).selectSpace('default');
    expect(container.read(activeSpaceProvider).name, 'Default');

    // Unknown spaces are ignored, never thrown.
    container.read(studySessionProvider.notifier).selectSpace('missing');
    expect(container.read(activeSpaceProvider).name, 'Default');
  });

  test('reference links open into the current space only', () async {
    final container = ProviderContainer.test(overrides: _fakeDbOverride);
    addTearDown(container.dispose);
    final session = container.read(studySessionProvider.notifier);
    session.openTab(_genesisAnchor);
    expect(container.read(activeSpaceProvider).tabs.map((tab) => tab.uuid), [
      'sample-0',
    ], reason: 'a link without an open tab joins the space as a new tab');
    expect(
      container.read(activeSpaceProvider).activeTab?.currentStudyTab.title,
      'Genesis 1',
    );
    expect((await container.read(pageProvider.future))?.title, 'Genesis 1');

    session.selectTab('missing');
    expect(container.read(activeSpaceProvider).activeTabId, 'sample-0');

    // Opening the same anchor again reselects the existing tab.
    session.openTab(_genesisAnchor);
    expect(container.read(activeSpaceProvider).tabs.length, 1);
    expect(container.read(activeSpaceProvider).activeTabId, 'sample-0');
  });

  test(
    'switching translation re-anchors the tab and retargets search',
    () async {
      final container = ProviderContainer.test(overrides: _fakeDbOverride);
      addTearDown(container.dispose);
      final session = container.read(studySessionProvider.notifier);
      session.openTab(_johnAnchor);
      await session.switchTranslation('asv');

      // Search targets the switched translation; the tab was re-anchored onto
      // its own history with the new resource.
      expect(container.read(activeTranslationIdProvider), 'asv');
      final tab = container.read(activeTabProvider)!;
      expect(tab.currentStudyTab.location, _johnAnchor.location);
      expect(tab.currentStudyTab.resourceId, 'asv');
      expect(tab.currentStudyTab.title, 'John 1 ASV');
      expect(tab.canBack, isTrue, reason: 'the switch is navigable back');
      expect(
        (await container.read(pageProvider.future))?.sourceTitle,
        'American Standard Version',
      );
    },
  );

  test('switching keeps the tab when the book is not carried', () async {
    final container = ProviderContainer.test(overrides: _fakeDbOverride);
    addTearDown(container.dispose);
    final session = container.read(studySessionProvider.notifier);
    session.openTab(
      const StudyTab(
        title: 'Tobit 1',
        kind: StudyTabKind.bible,
        resourceId: 'kjv',
        location: Location(bookId: 'tob', chapter: 1),
      ),
    );
    await session.switchTranslation('asv');

    // The target does not carry Tobit: the search target moved on, the tab
    // kept its translation rather than breaking into the new-tab state.
    expect(container.read(activeTranslationIdProvider), 'asv');
    expect(
      container.read(activeTabProvider)!.currentStudyTab.resourceId,
      'kjv',
    );
  });

  test('chapter steps walk the active tab and respect the extremes', () async {
    final container = ProviderContainer.test(overrides: _fakeDbOverride);
    addTearDown(container.dispose);
    final session = container.read(studySessionProvider.notifier);

    StudyTab current() => container.read(activeTabProvider)!.currentStudyTab;

    session.openTab(
      const StudyTab(
        title: 'Psalms 23',
        kind: StudyTabKind.bible,
        resourceId: 'kjv',
        location: Location(bookId: 'ps', chapter: 23),
      ),
    );
    await session.stepChapter(-1);
    expect(current().title, 'Psalms 22 KJV');
    expect(current().resourceId, 'kjv', reason: 'walks the tab translation');
    expect(container.read(activeTabProvider)!.canBack, isTrue);

    // Across the book boundary: John 1 backs into Luke — into its last
    // chapter — and a step forward returns to John 1.
    session.openTab(_johnAnchor);
    await session.stepChapter(-1);
    expect(current().title, 'Luke 24 KJV');
    await session.stepChapter(1);
    expect(current().title, 'John 1 KJV', reason: 'Luke 24 steps forward once');

    // Greyed extremes are no-ops: Genesis 1 has no previous chapter, and
    // Revelation 22 has no next.
    session.openTab(_genesisAnchor);
    await session.stepChapter(-1);
    // The extreme is a no-op: the tab keeps the opened anchor's title.
    expect(current().title, 'Genesis 1');
    session.openTab(
      const StudyTab(
        title: 'Revelation 22',
        kind: StudyTabKind.bible,
        resourceId: 'kjv',
        location: Location(bookId: 'rev', chapter: 22),
      ),
    );
    await session.stepChapter(1);
    expect(current().title, 'Revelation 22');

    // Commentary tabs carry no chapter ring: steps are no-ops.
    session.openTab(
      const StudyTab(
        title: 'John 1:1–5',
        kind: StudyTabKind.commentary,
        resourceId: 'matthew-henry',
        location: Location(bookId: 'john', chapter: 1),
      ),
    );
    await session.stepChapter(1);
    expect(current().title, 'John 1:1–5');

    // And only whole steps are accepted.
    expect(() => session.stepChapter(2), throwsArgumentError);
  });

  test('goToReference navigates in place without recording recents', () async {
    final container = ProviderContainer.test(overrides: _fakeDbOverride);
    addTearDown(container.dispose);
    final session = container.read(studySessionProvider.notifier);
    StudyTab current() => container.read(activeTabProvider)!.currentStudyTab;

    session.openTab(_johnAnchor);
    final recentsBefore = container
        .read(activeSpaceRecentsProvider)
        .entries
        .length;

    await session.goToReference(bookId: 'ps', chapter: 23);
    expect(current().title, 'Psalms 23 KJV');
    expect(current().location, const Location(bookId: 'ps', chapter: 23));
    expect(container.read(activeTabProvider)!.canBack, isTrue);
    // (Recents are written asynchronously, so assert on content: the
    // dropdown target must not appear, while the search-opened John 1 may.)
    expect(recentsBefore, lessThanOrEqualTo(1));
    expect(
      container
          .read(activeSpaceRecentsProvider)
          .entries
          .map(
            (e) =>
                '${e.studyTab.location?.bookId} ${e.studyTab.location?.chapter}',
          ),
      isNot(contains('ps 23')),
      reason: 'address navigation is not a search: no recents recorded',
    );

    // Same target and unknown book/chapter are no-ops, never throws.
    await session.goToReference(bookId: 'ps', chapter: 23);
    await session.goToReference(bookId: 'nosuchbook', chapter: 1);
    await session.goToReference(bookId: 'ps', chapter: 999);
    expect(current().title, 'Psalms 23 KJV');

    // Back retraces the dropdown choice on the tab's own history.
    session.back();
    expect(current().title, 'John 1');
  });

  test('favourites toggle by chapter and keep their translation', () async {
    final container = ProviderContainer.test(overrides: _fakeDbOverride);
    addTearDown(container.dispose);
    final favourites = container.read(favouritesProvider.notifier);

    const psalms23 = StudyTab(
      title: 'Psalms 23',
      kind: StudyTabKind.bible,
      resourceId: 'kjv',
      location: Location(bookId: 'ps', chapter: 23),
    );
    const psalms23verse3 = StudyTab(
      title: 'Psalms 23',
      kind: StudyTabKind.bible,
      resourceId: 'kjv',
      location: Location(bookId: 'ps', chapter: 23, verse: 3),
    );

    // A verse anchor saves its chapter twin, not a verse.
    await favourites.toggle(psalms23verse3);
    expect(container.read(favouritesProvider).single, psalms23);

    // Toggling the chapter twin again — or its verse — removes the
    // chapter favourite wherever it was staged from.
    expect(favourites.isFavourite(psalms23), isTrue);
    await favourites.toggle(psalms23);
    expect(container.read(favouritesProvider), isEmpty);
    expect(favourites.isFavourite(psalms23verse3), isFalse);

    // The same chapter in another translation is another favourite.
    const asvJohn = StudyTab(
      title: 'John 1',
      kind: StudyTabKind.bible,
      resourceId: 'asv',
      location: Location(bookId: 'john', chapter: 1),
    );
    await favourites.toggle(psalms23);
    await favourites.toggle(asvJohn);
    // Newest first.
    expect(container.read(favouritesProvider), [asvJohn, psalms23]);

    // Commentary anchors never stage.
    await favourites.toggle(
      const StudyTab(
        title: 'John 1:1–5',
        kind: StudyTabKind.commentary,
        resourceId: 'matthew-henry',
        location: Location(bookId: 'john', chapter: 1),
      ),
    );
    expect(container.read(favouritesProvider), hasLength(2));
  });

  test('theme cycles light → dark → auto → light', () {
    final container = ProviderContainer.test(overrides: _fakeDbOverride);
    expect(container.read(themeSettingProvider), ThemeSetting.light);
    container.read(themeSettingProvider.notifier).cycle();
    expect(container.read(themeSettingProvider), ThemeSetting.dark);
    container.read(themeSettingProvider.notifier).cycle();
    expect(container.read(themeSettingProvider), ThemeSetting.auto);
    container.read(themeSettingProvider.notifier).cycle();
    expect(container.read(themeSettingProvider), ThemeSetting.light);
  });

  test('opening a reference from a link creates a new tab', () async {
    final container = ProviderContainer.test(overrides: _fakeDbOverride);
    addTearDown(container.dispose);
    final session = container.read(studySessionProvider.notifier);
    session.openTab(_johnAnchor);

    await session.openReference('<John 1:3>');
    final space = container.read(activeSpaceProvider);
    expect(space.tabs, hasLength(2));
    expect(space.activeTab!.currentStudyTab.title, 'John 1 BAB');
    expect(
      space.activeTab!.currentStudyTab.location,
      const Location(bookId: 'john', chapter: 1, verse: 3),
    );

    // A footnote link (without angle brackets) opens its own tab too.
    await session.openReference('Revelation 7:17');
    expect(container.read(activeSpaceProvider).tabs, hasLength(3));
    expect(
      container.read(activeTabProvider)!.currentStudyTab.title,
      'Revelation 7 BAB',
    );
    expect(
      container.read(activeTabProvider)!.currentStudyTab.resourceId,
      'bab',
    );

    // A compound reference whose parsed trailing number is not a verse
    // falls back to the chapter's first verse.
    await session.openReference('Isaiah 36 and 37');
    expect(container.read(activeSpaceProvider).tabs, hasLength(4));
    final compound = container.read(activeTabProvider)!.currentStudyTab;
    expect(compound.title, 'Isaiah 36 BAB');
    expect(compound.location?.verse, 1);
  });

  test('an unavailable translation anchor resolves in place', () async {
    final container = ProviderContainer.test(overrides: _fakeDbOverride);
    addTearDown(container.dispose);
    final session = container.read(studySessionProvider.notifier);
    const stale = StudyTab(
      title: 'John 1 KJV',
      kind: StudyTabKind.bible,
      resourceId: 'kjv',
      location: Location(bookId: 'john', chapter: 1, verse: 3),
    );
    session.openTab(stale);
    session.resolveUnavailableTranslation('bab');

    final tab = container.read(activeSpaceProvider).activeTab!;
    expect(tab.currentStudyTab.resourceId, 'bab');
    expect(tab.currentStudyTab.title, 'John 1 BAB');
    expect(tab.currentStudyTab.location, stale.location);
    expect(
      tab.history,
      hasLength(1),
      reason: 'the broken anchor is repaired, not added as a history step',
    );
    expect(tab.canBack, isFalse);
  });

  test('theme persists and translation restores only bundled ids', () async {
    final prefsStore = MemoryUserPrefsStore();
    final overrides = [
      ..._fakeDbOverride,
      userPrefsStoreProvider.overrideWithValue(prefsStore),
    ];

    // Choices are written to the store as they are made; BAB is the first
    // bundled translation and therefore the default.
    final container = ProviderContainer.test(overrides: overrides);
    addTearDown(container.dispose);
    expect(container.read(activeTranslationIdProvider), 'bab');
    container.read(themeSettingProvider.notifier).cycle();
    expect(
      await prefsStore.load(),
      const UserPrefs(themeSetting: ThemeSetting.dark, translationId: 'bab'),
    );

    // A fresh session restores both the theme and a bundled translation.
    await prefsStore.save(
      const UserPrefs(themeSetting: ThemeSetting.dark, translationId: 'kjv'),
    );
    final restored = ProviderContainer.test(overrides: overrides);
    addTearDown(restored.dispose);
    // Reading first triggers the lazy build; the store load lands on a
    // later microtask.
    expect(restored.read(themeSettingProvider), ThemeSetting.light);
    expect(restored.read(activeTranslationIdProvider), 'bab');
    await Future<void>.delayed(Duration.zero);
    expect(restored.read(themeSettingProvider), ThemeSetting.dark);
    expect(restored.read(activeTranslationIdProvider), 'kjv');

    await prefsStore.save(const UserPrefs(translationId: 'nope'));
    final fallback = ProviderContainer.test(overrides: overrides);
    addTearDown(fallback.dispose);
    expect(fallback.read(activeTranslationIdProvider), 'bab');
    await Future<void>.delayed(Duration.zero);
    expect(
      fallback.read(activeTranslationIdProvider),
      'bab',
      reason: 'an uninstalled stored id does not become the target',
    );
  });

  test('the search overlay choice overrides the active tab', () async {
    final container = ProviderContainer.test(overrides: _fakeDbOverride);
    addTearDown(container.dispose);
    final session = container.read(studySessionProvider.notifier);
    session.openTab(_genesisAnchor);

    // The chosen anchor takes over the tab: pushed onto its history, no
    // second tab appears.
    session.overrideActiveTab(_johnAnchor);
    final space = container.read(activeSpaceProvider);
    expect(space.tabs, hasLength(1));
    expect(space.activeTab!.currentStudyTab, _johnAnchor);
    expect(
      space.activeTab!.canBack,
      isTrue,
      reason: 'the overridden view stays navigable',
    );
    expect(space.activeTab!.history.first, _genesisAnchor);

    // Re-choosing the current view is a no-op, not a duplicate push.
    session.overrideActiveTab(_johnAnchor);
    expect(container.read(activeSpaceProvider).activeTab!.canBack, isTrue);

    // Without an active tab it behaves like openTab.
    container.read(studySessionProvider.notifier).selectTab(null);
    session.overrideActiveTab(_johnAnchor);
    expect(container.read(activeSpaceProvider).tabs, hasLength(1));
    expect(container.read(activeTabProvider), isNotNull);
  });

  test('a verse search navigates the tab already on its chapter', () async {
    final container = ProviderContainer.test(overrides: _fakeDbOverride);
    addTearDown(container.dispose);
    final session = container.read(studySessionProvider.notifier);
    session.openTab(
      const StudyTab(
        title: 'John 3',
        kind: StudyTabKind.bible,
        resourceId: 'kjv',
        location: Location(bookId: 'john', chapter: 3),
      ),
    );

    // A verse anchor on the same resource, book and chapter lands in the
    // open tab — its history — instead of a twin tab.
    session.openTab(
      const StudyTab(
        title: 'John 3',
        kind: StudyTabKind.bible,
        resourceId: 'kjv',
        location: Location(bookId: 'john', chapter: 3, verse: 16),
      ),
    );
    var space = container.read(activeSpaceProvider);
    expect(space.tabs, hasLength(1));
    expect(space.activeTab!.currentStudyTab.location!.verse, 16);
    expect(space.activeTab!.canBack, isTrue);
    expect(
      space.activeTab!.history.first.location!.verse,
      1,
      reason: 'the chapter anchor sits below the pushed verse anchor',
    );

    // A different resource, same book, opens its own tab.
    session.openTab(
      const StudyTab(
        title: 'John 3',
        kind: StudyTabKind.bible,
        resourceId: 'asv',
        location: Location(bookId: 'john', chapter: 3, verse: 16),
      ),
    );
    space = container.read(activeSpaceProvider);
    expect(space.tabs, hasLength(2));
  });

  test('search recents record at chapter granularity', () async {
    final container = ProviderContainer.test(overrides: _fakeDbOverride);
    addTearDown(container.dispose);
    final records = container.read(spaceRecordsProvider.notifier);
    await records.recordSearch(
      const StudyTab(
        title: 'Genesis 2:7',
        kind: StudyTabKind.bible,
        resourceId: 'kjv',
        location: Location(bookId: 'gen', chapter: 2, verse: 7),
      ),
    );
    final entries = container.read(activeSpaceRecentsProvider).entries;
    expect(entries.single.studyTab.title, 'Genesis 2 KJV');
    expect(entries.single.studyTab.location!.verse, 1);
    expect(entries.single.hits, 1);

    // The chapter-level twin merges into the same entry.
    await records.recordSearch(
      const StudyTab(
        title: 'Genesis 2',
        kind: StudyTabKind.bible,
        resourceId: 'kjv',
        location: Location(bookId: 'gen', chapter: 2),
      ),
    );
    expect(container.read(activeSpaceRecentsProvider).entries.single.hits, 2);
  });

  test('search suggestions rank with live recents', () async {
    final container = ProviderContainer.test(overrides: _fakeDbOverride);
    addTearDown(container.dispose);
    await container
        .read(spaceRecordsProvider.notifier)
        .recordSearch(
          const StudyTab(
            title: 'Genesis 2',
            kind: StudyTabKind.bible,
            resourceId: 'kjv',
            location: Location(bookId: 'gen', chapter: 2),
          ),
        );
    final rows = await container.read(searchSuggestionsProvider('gen').future);
    expect(rows.first.label, 'Genesis 2');
    expect(rows.first.detail, '1 search');
  });

  test('reference queries omit keyword verse suggestions', () async {
    final container = ProviderContainer.test(overrides: _fakeDbOverride);
    addTearDown(container.dispose);

    final rows = await container.read(searchSuggestionsProvider('john').future);
    expect(rows.any((r) => r.label == 'John 1'), isTrue);
    expect(rows.any((r) => r.detail == 'Verses'), isFalse);
  });

  test('out of bounds reference queries return bounds hint and omit keyword suggestions', () async {
    final container = ProviderContainer.test(overrides: _fakeDbOverride);
    addTearDown(container.dispose);

    final rows = await container.read(
      searchSuggestionsProvider('genesis 51').future,
    );
    expect(rows.single.detail, 'Genesis has 50 chapters');
    expect(rows.any((r) => r.detail == 'Verses'), isFalse);
  });

  test(
    'keyword queries return verse suggestions under Verses heading',
    () async {
      final container = ProviderContainer.test(overrides: _fakeDbOverride);
      addTearDown(container.dispose);

      final rows = await container.read(
        searchSuggestionsProvider('shepherd').future,
      );
      expect(rows.first.detail, 'Verses');
      expect(rows.any((r) => r.label.contains('Psalms 23:1')), isTrue);
    },
  );

  test(
    'keyword verse hits dedupe by reference for the bundled translation',
    () async {
      final container = ProviderContainer.test(overrides: _fakeDbOverride);
      addTearDown(container.dispose);

      // The verse surfaces once, attributed to the bundled BAB.
      final rows = await container.read(verseHitsProvider('shepherd').future);
      expect(rows, hasLength(1));
      expect(rows.single.anchor!.resourceId, 'bab');
      expect(rows.single.detail, startsWith('BAB ·'));
    },
  );

  test('keyword verse hits are capped at verseHitLimit (50)', () async {
    final container = ProviderContainer.test(overrides: _fakeDbOverride);
    addTearDown(container.dispose);
    // A token that matches across the whole fixture corpus.
    final rows = await container.read(verseHitsProvider('the').future);
    expect(rows, isNotEmpty);
    expect(rows.length, lessThanOrEqualTo(verseHitLimit));
    expect(
      rows.length,
      32,
      reason:
          'with one bundled translation the corpus deduplicates to '
          '32 distinct references (under the merged cap)',
    );
    // One row per reference: no verse surfaces twice.
    final refs = rows
        .map(
          (row) =>
              '${row.anchor!.resourceId}:${row.anchor!.location!.bookId}:'
              '${row.anchor!.location!.chapter}:${row.anchor!.location!.verse}',
        )
        .toSet();
    expect(refs.length, rows.length);
  });
}
