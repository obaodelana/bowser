import 'dart:io';

import 'package:bowser/data/hive/hive_favourites_store.dart';
import 'package:bowser/data/hive/hive_search_history_store.dart';
import 'package:bowser/data/hive/hive_space_records_store.dart';
import 'package:bowser/data/hive/hive_study_library_store.dart';
import 'package:bowser/data/hive/hive_storage.dart';
import 'package:bowser/data/hive/hive_user_prefs_store.dart';
import 'package:bowser/data/memory_search_history_store.dart';
import 'package:bowser/data/memory_space_records_store.dart';
import 'package:bowser/data/memory_study_library_store.dart';
import 'package:bowser/data/memory_user_prefs_store.dart';
import 'package:bowser/models/search_history.dart';
import 'package:bowser/models/space_history.dart';
import 'package:bowser/models/space_records.dart';
import 'package:bowser/models/study_library.dart';
import 'package:bowser/models/study_space.dart';
import 'package:bowser/models/tab.dart';
import 'package:bowser/models/user_prefs.dart';
import 'package:bowser/state/shell_state.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';

void main() {
  late Directory tempDir;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('bowser_hive_test_');
    Hive.init(tempDir.path);
  });

  tearDown(() async {
    await Hive.close();
    if (tempDir.existsSync()) {
      await tempDir.delete(recursive: true);
    }
  });

  group('HiveFavouritesStore', () {
    const psalm23 = StudyTab(
      title: 'Psalms 23',
      kind: StudyTabKind.bible,
      resourceId: 'kjv',
      location: Location(bookId: 'ps', chapter: 23),
    );

    const john1 = StudyTab(
      title: 'John 1',
      kind: StudyTabKind.bible,
      resourceId: 'asv',
      location: Location(bookId: 'john', chapter: 1),
    );

    test(
      'adds, loads newest first, removes and persists across stores',
      () async {
        var store = HiveFavouritesStore();
        expect(await store.load(), isEmpty);

        await store.add(psalm23);
        await store.add(john1);

        var loaded = await store.load();
        expect(loaded, [john1, psalm23]);

        await store.remove(psalm23);
        loaded = await store.load();
        expect(loaded, [john1]);

        await store.close();

        // Reopen a fresh store instance over the same Hive files.
        store = HiveFavouritesStore();
        loaded = await store.load();
        expect(loaded, [john1]);
        await store.close();
      },
    );
  });

  group('HiveSearchHistoryStore', () {
    const genesis1 = StudyTab(
      title: 'Genesis 1',
      kind: StudyTabKind.bible,
      resourceId: 'kjv',
      location: Location(bookId: 'gen', chapter: 1),
    );

    test('saves, loads, and survives store instance restart', () async {
      var store = HiveSearchHistoryStore();
      expect((await store.load()).entries, isEmpty);

      final now = DateTime.utc(2026, 11, 11, 20, 0);
      var history = SearchHistory().record(genesis1, now);
      await store.save(history);

      var loaded = await store.load();
      expect(loaded.entries, hasLength(1));
      expect(loaded.entries.first.studyTab, genesis1);
      expect(loaded.entries.first.hits, 1);
      expect(loaded.entries.first.lastAccessed, now);

      await store.close();

      store = HiveSearchHistoryStore();
      loaded = await store.load();
      expect(loaded.entries, hasLength(1));
      expect(loaded.entries.first.studyTab, genesis1);
      await store.close();
    });
  });

  group('HiveSpaceRecordsStore', () {
    const genesis1 = StudyTab(
      title: 'Genesis 1',
      kind: StudyTabKind.bible,
      resourceId: 'kjv',
      location: Location(bookId: 'gen', chapter: 1),
    );

    test('keeps one space\'s records apart, and survives a restart', () async {
      var store = HiveSpaceRecordsStore();
      expect(await store.load(), isEmpty);

      final now = DateTime.utc(2026, 11, 11, 20, 0);
      final records = SpaceRecords(
        visits: SpaceHistory().record(genesis1, now),
        recents: SearchHistory().record(genesis1, now),
      );
      await store.save('space-0', records);
      await store.save(
        'space-1',
        SpaceRecords(
          visits: SpaceHistory().record(genesis1, now),
          recents: SearchHistory(),
        ),
      );

      var loaded = await store.load();
      expect(loaded.keys, containsAll(['space-0', 'space-1']));
      expect(loaded['space-0']!.visits.entries, hasLength(1));
      expect(loaded['space-0']!.visits.entries.first.studyTab, genesis1);
      expect(loaded['space-0']!.visits.entries.first.lastVisited, now);
      expect(loaded['space-0']!.recents.entries, hasLength(1));
      // The other space's recents are its own — never the first space's.
      expect(loaded['space-1']!.recents.entries, isEmpty);

      await store.close();

      // Reopen a fresh store instance over the same Hive files.
      store = HiveSpaceRecordsStore();
      loaded = await store.load();
      expect(loaded['space-0']!.visits.entries, hasLength(1));

      // A deleted space takes its memory with it.
      await store.delete('space-0');
      loaded = await store.load();
      expect(loaded.containsKey('space-0'), isFalse);
      expect(loaded.containsKey('space-1'), isTrue);
      await store.close();
    });
  });

  group('HiveStudyLibraryStore', () {
    const tabAnchor = StudyTab(
      title: 'Romans 8',
      kind: StudyTabKind.bible,
      resourceId: 'bsb',
      location: Location(bookId: 'rom', chapter: 8),
    );

    test('persists spaces, tabs, and per-tab history', () async {
      var store = HiveStudyLibraryStore();
      expect(await store.load(), isNull);

      final tab = Tab(uuid: 'tab-1', history: [tabAnchor]);
      final space = StudySpace(
        uuid: 'space-1',
        name: 'Theology',
        tabs: [tab],
        activeTabId: 'tab-1',
      );
      final library = StudyLibrary(spaces: [space], activeSpaceId: 'space-1');

      await store.save(library);

      var loaded = await store.load();
      expect(loaded, isNotNull);
      expect(loaded!.activeSpaceId, 'space-1');
      expect(loaded.spaces, hasLength(1));
      expect(loaded.spaces.first.name, 'Theology');
      expect(loaded.spaces.first.activeTabId, 'tab-1');
      expect(loaded.spaces.first.tabs, hasLength(1));
      expect(loaded.spaces.first.tabs.first.currentStudyTab, tabAnchor);

      await store.close();

      store = HiveStudyLibraryStore();
      loaded = await store.load();
      expect(loaded, isNotNull);
      expect(loaded!.spaces.first.tabs.first.currentStudyTab, tabAnchor);
      await store.close();
    });

    test(
      'recurrent tab updates trigger compaction cleanly without data loss',
      () async {
        final store = HiveStudyLibraryStore();
        final space = StudySpace(uuid: 's1', name: 'Main', tabs: []);
        final library = StudyLibrary(spaces: [space], activeSpaceId: 's1');

        for (var i = 0; i < 25; i++) {
          final tab = Tab(
            uuid: 'tab-$i',
            history: [
              StudyTab(
                title: 'Tab $i',
                kind: StudyTabKind.bible,
                resourceId: 'kjv',
                location: Location(bookId: 'gen', chapter: i + 1),
              ),
            ],
          );
          space.addTab(tab);
          space.selectTab(tab.uuid);
          await store.save(library);
        }

        final loaded = await store.load();
        expect(loaded, isNotNull);
        expect(loaded!.space.tabs, hasLength(25));
        expect(loaded.space.activeTabId, 'tab-24');
        await store.close();
      },
    );
  });

  group('HiveUserPrefsStore', () {
    test('a legacy darkMode bool migrates to the theme setting', () async {
      // Stores written before the tri-state setting carry a plain bool.
      await (await openUserPrefsBox()).put('prefs', {'darkMode': true});
      final store = HiveUserPrefsStore();
      expect(
        await store.load(),
        const UserPrefs(themeSetting: ThemeSetting.dark),
      );
      await store.close();
    });

    test('saves, loads, and survives store instance restart', () async {
      var store = HiveUserPrefsStore();
      expect(await store.load(), isNull);

      await store.save(
        const UserPrefs(themeSetting: ThemeSetting.dark, translationId: 'asv'),
      );

      var loaded = await store.load();
      expect(
        loaded,
        const UserPrefs(themeSetting: ThemeSetting.dark, translationId: 'asv'),
      );

      await store.close();

      // Reopen a fresh store instance over the same Hive files.
      store = HiveUserPrefsStore();
      loaded = await store.load();
      expect(
        loaded,
        const UserPrefs(themeSetting: ThemeSetting.dark, translationId: 'asv'),
      );
      await store.close();
    });

    test(
      'repeated rewrites trigger compaction cleanly without data loss',
      () async {
        final store = HiveUserPrefsStore();
        for (var i = 0; i < 40; i++) {
          await store.save(
            UserPrefs(
              themeSetting: i.isOdd ? ThemeSetting.dark : ThemeSetting.light,
              translationId: 'kjv',
            ),
          );
        }
        final loaded = await store.load();
        expect(
          loaded,
          const UserPrefs(
            themeSetting: ThemeSetting.dark,
            translationId: 'kjv',
          ),
        );
        await store.close();
      },
    );

    test('tolerates a corrupt record', () async {
      final store = HiveUserPrefsStore();
      final box = await Hive.openBox<dynamic>(BowserHiveBoxes.userPrefs);
      await box.put('prefs', 'not a map');
      expect(await store.load(), isNull);
      await store.close();
    });
  });

  group('Memory stores', () {
    test('MemorySearchHistoryStore implements contract', () async {
      final store = MemorySearchHistoryStore();
      expect((await store.load()).entries, isEmpty);

      final history = SearchHistory().record(
        const StudyTab(
          title: 'Gen 1',
          kind: StudyTabKind.bible,
          resourceId: 'kjv',
          location: Location(bookId: 'gen', chapter: 1),
        ),
        DateTime.now(),
      );
      await store.save(history);
      expect((await store.load()).entries, hasLength(1));
      await store.close();
    });

    test('MemorySpaceRecordsStore implements contract', () async {
      final store = MemorySpaceRecordsStore();
      expect(await store.load(), isEmpty);

      final now = DateTime.now();
      final anchor = StudyTab(
        title: 'Gen 1',
        kind: StudyTabKind.bible,
        resourceId: 'kjv',
        location: Location(bookId: 'gen', chapter: 1),
      );
      await store.save(
        'space-0',
        SpaceRecords(
          visits: SpaceHistory().record(anchor, now),
          recents: SearchHistory().record(anchor, now),
        ),
      );
      final loaded = await store.load();
      expect(loaded['space-0']!.visits.entries, hasLength(1));
      expect(loaded['space-0']!.recents.entries, hasLength(1));

      await store.delete('space-0');
      expect(await store.load(), isEmpty);
      await store.close();
    });

    test('MemoryStudyLibraryStore implements contract', () async {
      final store = MemoryStudyLibraryStore();
      expect(await store.load(), isNull);

      final space = StudySpace(uuid: 's1', name: 'Default', tabs: []);
      final library = StudyLibrary(spaces: [space], activeSpaceId: 's1');
      await store.save(library);
      expect((await store.load())?.activeSpaceId, 's1');
      await store.close();
    });

    test('MemoryUserPrefsStore implements contract', () async {
      final store = MemoryUserPrefsStore();
      expect(await store.load(), isNull);

      await store.save(
        const UserPrefs(themeSetting: ThemeSetting.dark, translationId: 'bsb'),
      );
      expect(
        await store.load(),
        const UserPrefs(themeSetting: ThemeSetting.dark, translationId: 'bsb'),
      );
      await store.close();
    });
  });

  group('Provider persistence integration', () {
    test('session mutations persist to Hive studyLibraryStore', () async {
      final libraryStore = HiveStudyLibraryStore();
      final container = ProviderContainer(
        overrides: [studyLibraryStoreProvider.overrideWithValue(libraryStore)],
      );
      addTearDown(container.dispose);

      const anchor = StudyTab(
        title: 'Genesis 1',
        kind: StudyTabKind.bible,
        resourceId: 'kjv',
        location: Location(bookId: 'gen', chapter: 1),
      );

      final session = container.read(studySessionProvider.notifier);
      session.openTab(anchor);

      // Wait a microtask tick for async save to land
      await Future<void>.delayed(const Duration(milliseconds: 10));

      final persisted = await libraryStore.load();
      expect(persisted, isNotNull);
      expect(persisted!.space.tabs, hasLength(1));
      expect(persisted.space.tabs.first.currentStudyTab, anchor);

      await libraryStore.close();
    });

    test(
      'theme and translation choices persist to Hive userPrefsStore',
      () async {
        final prefsStore = HiveUserPrefsStore();
        final container = ProviderContainer(
          overrides: [userPrefsStoreProvider.overrideWithValue(prefsStore)],
        );
        addTearDown(container.dispose);

        container.read(themeSettingProvider.notifier).cycle();
        container.read(activeTranslationIdProvider.notifier).select('asv');

        // Wait a microtask tick for async saves to land.
        await Future<void>.delayed(const Duration(milliseconds: 10));

        final persisted = await prefsStore.load();
        expect(
          persisted,
          const UserPrefs(
            themeSetting: ThemeSetting.dark,
            translationId: 'asv',
          ),
        );

        // A fresh container over the same store restores both choices.
        final restored = ProviderContainer(
          overrides: [userPrefsStoreProvider.overrideWithValue(prefsStore)],
        );
        addTearDown(restored.dispose);
        // Reading first triggers the lazy build; the Hive load lands on a
        // later turn of the event loop.
        expect(restored.read(themeSettingProvider), ThemeSetting.light);
        expect(restored.read(activeTranslationIdProvider), 'kjv');
        await Future<void>.delayed(const Duration(milliseconds: 10));
        expect(restored.read(themeSettingProvider), ThemeSetting.dark);
        expect(restored.read(activeTranslationIdProvider), 'asv');

        await prefsStore.close();
      },
    );
  });
}
