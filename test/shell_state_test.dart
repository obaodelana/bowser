import 'package:bowser/data/fake_bible_db.dart';
import 'package:bowser/models/tab.dart';
import 'package:bowser/state/shell_state.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

/// The fake answers every translation id: these tests exercise the session
/// and page-store seams, not the database layer.
final _fakeDbOverride = bibleDbForProvider.overrideWith(
  (ref, resourceId) async => const FakeBibleDB(),
);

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
    final container = ProviderContainer.test(overrides: [_fakeDbOverride]);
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
    final container = ProviderContainer.test(overrides: [_fakeDbOverride]);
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
    final container = ProviderContainer.test(overrides: [_fakeDbOverride]);
    addTearDown(container.dispose);
    expect(container.read(activeSpaceProvider).name, 'Default');
    container.read(studySessionProvider.notifier).selectSpace('default');
    expect(container.read(activeSpaceProvider).name, 'Default');

    // Unknown spaces are ignored, never thrown.
    container.read(studySessionProvider.notifier).selectSpace('missing');
    expect(container.read(activeSpaceProvider).name, 'Default');
  });

  test('reference links open into the current space only', () async {
    final container = ProviderContainer.test(overrides: [_fakeDbOverride]);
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

  test('theme toggles', () {
    final container = ProviderContainer.test(overrides: [_fakeDbOverride]);
    expect(container.read(darkModeProvider), isFalse);
    container.read(darkModeProvider.notifier).toggle();
    expect(container.read(darkModeProvider), isTrue);
  });

  test('search history records at chapter granularity', () async {
    final container = ProviderContainer.test(overrides: [_fakeDbOverride]);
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
    final container = ProviderContainer.test(overrides: [_fakeDbOverride]);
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
}
