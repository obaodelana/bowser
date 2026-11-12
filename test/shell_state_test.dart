import 'package:bowser/data/fake_bible_db.dart';
import 'package:bowser/data/fake_search_index.dart';
import 'package:bowser/models/tab.dart';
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
      expect(tab.currentStudyTab.title, 'John 1');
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
    expect(current().title, 'Psalms 22');
    expect(current().resourceId, 'kjv', reason: 'walks the tab translation');
    expect(container.read(activeTabProvider)!.canBack, isTrue);

    // Across the book boundary: John 1 backs into Luke — into its last
    // chapter — and a step forward returns to John 1.
    session.openTab(_johnAnchor);
    await session.stepChapter(-1);
    expect(current().title, 'Luke 24');
    await session.stepChapter(1);
    expect(current().title, 'John 1', reason: 'Luke 24 steps forward once');

    // Greyed extremes are no-ops: Genesis 1 has no previous chapter, and
    // Revelation 22 has no next.
    session.openTab(_genesisAnchor);
    await session.stepChapter(-1);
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

  test('theme toggles', () {
    final container = ProviderContainer.test(overrides: _fakeDbOverride);
    expect(container.read(darkModeProvider), isFalse);
    container.read(darkModeProvider.notifier).toggle();
    expect(container.read(darkModeProvider), isTrue);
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

  test('search history records at chapter granularity', () async {
    final container = ProviderContainer.test(overrides: _fakeDbOverride);
    addTearDown(container.dispose);
    final history = container.read(searchHistoryProvider.notifier);
    await history.record(
      const StudyTab(
        title: 'Genesis 2:7',
        kind: StudyTabKind.bible,
        resourceId: 'kjv',
        location: Location(bookId: 'gen', chapter: 2, verse: 7),
      ),
    );
    final entries = container.read(searchHistoryProvider).entries;
    expect(entries.single.studyTab.title, 'Genesis 2');
    expect(entries.single.studyTab.location!.verse, 1);
    expect(entries.single.hits, 1);

    // The chapter-level twin merges into the same entry.
    await history.record(
      const StudyTab(
        title: 'Genesis 2',
        kind: StudyTabKind.bible,
        resourceId: 'kjv',
        location: Location(bookId: 'gen', chapter: 2),
      ),
    );
    expect(container.read(searchHistoryProvider).entries.single.hits, 2);
  });

  test('search suggestions rank with live history', () async {
    final container = ProviderContainer.test(overrides: _fakeDbOverride);
    addTearDown(container.dispose);
    await container
        .read(searchHistoryProvider.notifier)
        .record(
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
}
