import 'package:bowser/data/fake_bible_db.dart';
import 'package:bowser/models/tab.dart';
import 'package:bowser/state/shell_state.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

/// The fake answers every translation id: these tests exercise the
/// session's spaces, not the database layer.
final _fakeDbOverride = [
  bibleDbForProvider.overrideWith(
    (ref, resourceId) async => FakeBibleDB(resourceId: resourceId),
  ),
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

/// Lets the fire-and-forget recents write (which loads the book index)
/// finish before the assertions read it.
Future<void> _settle() => Future<void>.delayed(Duration.zero);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('creating a space enters it, empty', () {
    final container = ProviderContainer.test(overrides: _fakeDbOverride);
    addTearDown(container.dispose);
    final session = container.read(studySessionProvider.notifier);

    final id = session.createSpace('  Sermon on the Mount  ');
    expect(id, isNotNull);
    expect(container.read(activeSpaceProvider).name, 'Sermon on the Mount');
    expect(container.read(activeSpaceProvider).tabs, isEmpty);
    expect(container.read(activeSpaceProvider).activeTab, isNull);
    // The space it left is untouched.
    expect(container.read(studySessionProvider).spaces, hasLength(2));
    expect(container.read(studySessionProvider).spaces.first.name, 'Default');
  });

  test('a blank name is refused, and nothing changes', () {
    final container = ProviderContainer.test(overrides: _fakeDbOverride);
    addTearDown(container.dispose);
    final session = container.read(studySessionProvider.notifier);

    expect(session.createSpace('   '), isNull);
    expect(session.createSpace(''), isNull);
    expect(container.read(studySessionProvider).spaces, hasLength(1));
    expect(container.read(activeSpaceProvider).name, 'Default');
  });

  test('renaming a space keeps its tabs', () {
    final container = ProviderContainer.test(overrides: _fakeDbOverride);
    addTearDown(container.dispose);
    final session = container.read(studySessionProvider.notifier);
    final id = session.createSpace('Old name')!;
    session.openTab(_johnAnchor);

    expect(session.renameSpace(id, '  New name  '), isTrue);
    expect(container.read(activeSpaceProvider).name, 'New name');
    expect(container.read(activeSpaceProvider).tabs, hasLength(1));

    // A blank name and an unknown space are refused, never thrown.
    expect(session.renameSpace(id, '   '), isFalse);
    expect(session.renameSpace('missing', 'Anything'), isFalse);
    expect(container.read(activeSpaceProvider).name, 'New name');
  });

  test('deleting a space takes its tabs and its memory with it', () async {
    final container = ProviderContainer.test(overrides: _fakeDbOverride);
    addTearDown(container.dispose);
    final session = container.read(studySessionProvider.notifier);

    session.openTab(_johnAnchor);
    await _settle();
    final second = session.createSpace('Theology')!;
    session.openTab(_genesisAnchor);
    await _settle();

    expect(session.deleteSpace(second), isTrue);
    expect(container.read(studySessionProvider).spaces, hasLength(1));
    expect(container.read(activeSpaceProvider).name, 'Default');
    // The deleted space took its recents and its visit log with it.
    expect(container.read(spaceRecordsProvider).containsKey(second), isFalse);
    // The space that stayed keeps its own.
    expect(container.read(activeSpaceRecentsProvider).entries, hasLength(1));
  });

  test('the last space cannot be deleted', () {
    final container = ProviderContainer.test(overrides: _fakeDbOverride);
    addTearDown(container.dispose);
    final session = container.read(studySessionProvider.notifier);

    expect(session.deleteSpace('default'), isFalse);
    expect(container.read(studySessionProvider).spaces, hasLength(1));
    expect(container.read(activeSpaceProvider).name, 'Default');
  });

  test('spaces keep their own tabs, recents and drafts', () async {
    final container = ProviderContainer.test(overrides: _fakeDbOverride);
    addTearDown(container.dispose);
    final session = container.read(studySessionProvider.notifier);

    session.openTab(_johnAnchor);
    await _settle();
    container
        .read(newTabQueryProvider.notifier)
        .set(container.read(activeSpaceIdProvider), 'john 1');

    session.createSpace('Theology');
    // The new space is a world of its own: no tabs, no recents, no draft.
    expect(container.read(activeSpaceProvider).tabs, isEmpty);
    expect(container.read(activeSpaceRecentsProvider).entries, isEmpty);
    expect(container.read(activeNewTabQueryProvider), '');

    session.openTab(_genesisAnchor);
    await _settle();
    container
        .read(newTabQueryProvider.notifier)
        .set(container.read(activeSpaceIdProvider), 'gen 1');
    expect(container.read(activeSpaceRecentsProvider).entries, hasLength(1));

    // Back to the first space: its own tabs, recents and draft.
    session.selectSpace('default');
    expect(container.read(activeSpaceProvider).tabs, hasLength(1));
    expect(container.read(activeSpaceRecentsProvider).entries, hasLength(1));
    expect(container.read(activeNewTabQueryProvider), 'john 1');
  });

  test('the visit log records where the reader has been', () {
    final container = ProviderContainer.test(overrides: _fakeDbOverride);
    addTearDown(container.dispose);
    final session = container.read(studySessionProvider.notifier);

    session.openTab(_johnAnchor);
    var visits = container.read(activeSpaceVisitsProvider).entries;
    expect(visits, hasLength(1));
    expect(visits.single.studyTab, _johnAnchor);
    expect(visits.single.visits, 1);

    // The same anchor again is one entry, visited twice.
    session.openTab(_johnAnchor);
    visits = container.read(activeSpaceVisitsProvider).entries;
    expect(visits, hasLength(1));
    expect(visits.single.visits, 2);

    // Another space keeps its own log.
    session.createSpace('Theology');
    expect(container.read(activeSpaceVisitsProvider).entries, isEmpty);
  });

  test('tab uuids stay unique across spaces', () {
    final container = ProviderContainer.test(overrides: _fakeDbOverride);
    addTearDown(container.dispose);
    final session = container.read(studySessionProvider.notifier);

    session.openTab(_johnAnchor);
    session.createSpace('Theology');
    session.openTab(_genesisAnchor);

    // Two spaces, two tabs, two ids — the tab's own state (its scroll
    // position, its panel) is keyed by that id, so a collision would leak
    // one space's tab into another.
    expect(container.read(activeSpaceProvider).tabs.single.uuid, 'sample-1');
    session.selectSpace('default');
    expect(container.read(activeSpaceProvider).tabs.single.uuid, 'sample-0');
  });

  test('every created space gets its own id', () {
    final container = ProviderContainer.test(overrides: _fakeDbOverride);
    addTearDown(container.dispose);
    final session = container.read(studySessionProvider.notifier);

    final one = session.createSpace('One')!;
    final two = session.createSpace('Two')!;
    expect(one, startsWith('space-'));
    expect(two, startsWith('space-'));
    expect(one, isNot(two));
  });
}
