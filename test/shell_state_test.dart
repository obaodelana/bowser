import 'package:bowser/data/fake_bible_db.dart';
import 'package:bowser/data/fake_search_index.dart';
import 'package:bowser/data/memory_user_prefs_store.dart';
import 'package:bowser/models/bible_db.dart';
import 'package:bowser/models/passage.dart';
import 'package:bowser/models/tab.dart';
import 'package:bowser/models/user_prefs.dart';
import 'package:bowser/state/shell_state.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

/// Minimal [BibleDB] carrying a single extra book not in [FakeBibleDB], used
/// to verify per-translation book lookup and fallback behavior.
final class _SingleBookDB implements BibleDB {
  const _SingleBookDB(this.book);
  final Book book;

  @override
  Future<List<Book>> books() async => [book];

  @override
  Future<List<int>> chapters(String bookId) async =>
      bookId == book.id ? const [1] : const [];

  @override
  Future<List<int>> verses(String bookId, int chapter) async =>
      bookId == book.id && chapter == 1 ? const [1] : const [];

  @override
  Future<List<Passage>> verseRows(String bookId, int chapter) async => const [];

  @override
  Future<Map<String, String>> meta() async => const {'title': 'Extra'};
}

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

  test('closing a tab focuses its left neighbor, or nothing at all', () async {
    final container = ProviderContainer.test(overrides: _fakeDbOverride);
    addTearDown(container.dispose);
    final session = container.read(studySessionProvider.notifier);
    session
      ..openTab(_johnAnchor)
      ..openTab(_genesisAnchor);
    expect(container.read(activeSpaceProvider).tabs.map((tab) => tab.uuid), [
      'sample-0',
      'sample-1',
    ]);
    expect(container.read(activeTabProvider)?.uuid, 'sample-1');

    // Closing the active tab focuses the one to its left.
    session.closeTab('sample-1');
    expect(container.read(activeTabProvider)?.uuid, 'sample-0');

    // Closing the last tab leaves the space empty.
    session.closeTab('sample-0');
    expect(container.read(activeTabProvider), isNull);
    expect(container.read(activeSpaceProvider).tabs, isEmpty);
  });

  test(
    'tab cycling wraps in opening order and starts from the new-tab state',
    () {
      final container = ProviderContainer.test(overrides: _fakeDbOverride);
      addTearDown(container.dispose);
      final session = container.read(studySessionProvider.notifier);
      session
        ..openTab(_johnAnchor)
        ..openTab(_genesisAnchor);
      expect(container.read(activeTabProvider)?.uuid, 'sample-1');

      session.cycleTab(TabCycleDirection.next);
      expect(
        container.read(activeTabProvider)?.uuid,
        'sample-0',
        reason: 'the end wraps to the first tab',
      );
      session.cycleTab(TabCycleDirection.previous);
      expect(
        container.read(activeTabProvider)?.uuid,
        'sample-1',
        reason: 'the start wraps back to the last tab',
      );

      // No active tab (the new-tab state): forward starts at the first tab,
      // backward at the last.
      session.selectTab(null);
      session.cycleTab(TabCycleDirection.next);
      expect(container.read(activeTabProvider)?.uuid, 'sample-0');
      session.selectTab(null);
      session.cycleTab(TabCycleDirection.previous);
      expect(container.read(activeTabProvider)?.uuid, 'sample-1');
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

    // goToReference DOES surface in Continue reading (backed by visits),
    // while staying out of search recents.
    expect(
      container.read(continueReadingProvider).map((item) => item.label),
      contains('Psalms 23'),
    );
  });

  test('continueReadingProvider tracks goToReference (new-tab & active) and stepChapter', () async {
    final container = ProviderContainer.test(overrides: _fakeDbOverride);
    addTearDown(container.dispose);
    final session = container.read(studySessionProvider.notifier);

    // From new-tab state (no active tab): goToReference opens and surfaces.
    await session.goToReference(bookId: 'ps', chapter: 23, verse: 4);
    var items = container.read(continueReadingProvider);
    expect(items, hasLength(1));
    expect(items.single.label, 'Psalms 23');
    expect(
      items.single.anchor.location,
      const Location(bookId: 'ps', chapter: 23, verse: 4),
    );
    expect(container.read(activeSpaceRecentsProvider).entries, isEmpty);

    // Stepping to the next chapter updates Continue reading (most recent first).
    await session.stepChapter(1);
    items = container.read(continueReadingProvider);
    expect(items.map((i) => i.label), ['Psalms 24', 'Psalms 23']);

    // From an active tab: goToReference jumps and surfaces first.
    await session.goToReference(bookId: 'john', chapter: 1);
    items = container.read(continueReadingProvider);
    expect(items.map((i) => i.label), ['John 1', 'Psalms 24', 'Psalms 23']);
    expect(container.read(activeSpaceRecentsProvider).entries, isEmpty);
  });

  test('continueReadingProvider dedupes by (bookId, chapter), caps at 5, and re-targets with fallback', () async {
    const tobit = Book(id: 'tob', name: 'Tobit', abbreviations: ['tob']);
    final container = ProviderContainer.test(
      overrides: [
        bibleDbForProvider.overrideWith((ref, resourceId) async {
          if (resourceId == 'apoc') return const _SingleBookDB(tobit);
          return FakeBibleDB(resourceId: resourceId);
        }),
        searchIndexProvider.overrideWith((ref) async => FakeSearchIndex()),
      ],
    );
    addTearDown(container.dispose);

    // Load the active translation's book index so re-targeting & fallback run.
    await container.read(bookIndexProvider.future);
    final records = container.read(spaceRecordsProvider.notifier);

    // Record 6 distinct chapters plus a cross-translation duplicate of John 1
    // and a book ('tob') not carried by the active translation ('bab').
    records.recordVisit(
      const StudyTab(
        title: 'Genesis 1 KJV',
        kind: StudyTabKind.bible,
        resourceId: 'kjv',
        location: Location(bookId: 'gen', chapter: 1),
      ),
    );
    records.recordVisit(
      const StudyTab(
        title: 'Exodus 2 KJV',
        kind: StudyTabKind.bible,
        resourceId: 'kjv',
        location: Location(bookId: 'exod', chapter: 2),
      ),
    );
    records.recordVisit(
      const StudyTab(
        title: 'Tobit 1 APOC',
        kind: StudyTabKind.bible,
        resourceId: 'apoc',
        location: Location(bookId: 'tob', chapter: 1, verse: 2),
      ),
    );
    records.recordVisit(
      const StudyTab(
        title: 'John 1 KJV',
        kind: StudyTabKind.bible,
        resourceId: 'kjv',
        location: Location(bookId: 'john', chapter: 1, verse: 2),
      ),
    );
    records.recordVisit(
      const StudyTab(
        title: 'Psalms 23 KJV',
        kind: StudyTabKind.bible,
        resourceId: 'kjv',
        location: Location(bookId: 'ps', chapter: 23),
      ),
    );
    records.recordVisit(
      const StudyTab(
        title: 'Romans 8 KJV',
        kind: StudyTabKind.bible,
        resourceId: 'kjv',
        location: Location(bookId: 'rom', chapter: 8),
      ),
    );
    // Re-visit John 1 in BAB at verse 5 — dedupes with John 1 KJV and keeps
    // verse 5 at the front.
    records.recordVisit(
      const StudyTab(
        title: 'John 1 BAB',
        kind: StudyTabKind.bible,
        resourceId: 'bab',
        location: Location(bookId: 'john', chapter: 1, verse: 5),
      ),
    );

    final items = container.read(continueReadingProvider);
    expect(items, hasLength(5));
    expect(items.map((i) => i.label), [
      'John 1',
      'Romans 8',
      'Psalms 23',
      'Tobit 1',
      'Exodus 2',
    ]);
    // John 1 kept the most recent verse (5) and re-targeted to active 'bab'.
    expect(items.first.anchor.resourceId, 'bab');
    expect(items.first.anchor.location!.verse, 5);
    // Romans 8 was recorded in 'kjv' and re-targeted to active 'bab'.
    expect(items[1].anchor.resourceId, 'bab');
    expect(items[1].anchor.title, 'Romans 8 BAB');
    // Tobit 1 is not carried by 'bab', so it falls back to 'apoc' and keeps verse 2.
    expect(items[3].anchor.resourceId, 'apoc');
    expect(items[3].anchor.location!.verse, 2);
  });

  test('stepVerse pushes onto tab history without recording a space visit', () async {
    final container = ProviderContainer.test(overrides: _fakeDbOverride);
    addTearDown(container.dispose);
    final session = container.read(studySessionProvider.notifier);

    session.openTab(_johnAnchor);
    final visitsBefore = container.read(activeSpaceVisitsProvider).entries;
    expect(visitsBefore, hasLength(1));
    expect(visitsBefore.single.visits, 1);

    await session.stepVerse(1);
    expect(
      container.read(activeTabProvider)!.currentStudyTab.location!.verse,
      2,
    );
    expect(container.read(activeTabProvider)!.canBack, isTrue);

    // Stepping verses within the same chapter did not add or increment visits.
    final visitsAfter = container.read(activeSpaceVisitsProvider).entries;
    expect(visitsAfter, hasLength(1));
    expect(visitsAfter.single.studyTab, _johnAnchor);
    expect(visitsAfter.single.visits, 1);
  });

  test('recordSearch resolves book names from anchor resourceId', () async {
    const tobit = Book(id: 'tob', name: 'Tobit', abbreviations: ['tob']);
    final container = ProviderContainer.test(
      overrides: [
        bibleDbForProvider.overrideWith((ref, resourceId) async {
          if (resourceId == 'apoc') return const _SingleBookDB(tobit);
          return FakeBibleDB(resourceId: resourceId);
        }),
        searchIndexProvider.overrideWith((ref) async => FakeSearchIndex()),
      ],
    );
    addTearDown(container.dispose);

    // Active translation is 'bab' (which does not carry 'tob'); recording an
    // anchor from 'apoc' still resolves the book name via 'apoc'.
    await container
        .read(spaceRecordsProvider.notifier)
        .recordSearch(
          const StudyTab(
            title: 'Tobit 1:2',
            kind: StudyTabKind.bible,
            resourceId: 'apoc',
            location: Location(bookId: 'tob', chapter: 1, verse: 2),
          ),
        );
    final entries = container.read(activeSpaceRecentsProvider).entries;
    expect(entries, hasLength(1));
    expect(entries.single.studyTab.title, 'Tobit 1 APOC');
    expect(entries.single.studyTab.location!.verse, 1);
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
