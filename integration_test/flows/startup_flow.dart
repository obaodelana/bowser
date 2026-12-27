import 'package:bowser/data/fixtures.dart';
import 'package:bowser/data/hive/hive_favourites_store.dart';
import 'package:bowser/data/hive/hive_space_records_store.dart';
import 'package:bowser/data/hive/hive_study_library_store.dart';
import 'package:bowser/data/hive/hive_user_prefs_store.dart';
import 'package:bowser/state/shell_state.dart';
import 'package:bowser/ui/bowser_app.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_flutter/hive_flutter.dart';

import '../helpers/e2e_harness.dart';

void registerStartupFlows(E2ETestRegistrar testE2E) {
  group('startup', () {
    testE2E('Hive-backed production startup boots cleanly', (tester) async {
      await Hive.initFlutter();
      final libraryStore = HiveStudyLibraryStore();
      final initialLibrary = await libraryStore.load() ?? buildDefaultLibrary();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            studyLibraryProvider.overrideWithValue(initialLibrary),
            studyLibraryStoreProvider.overrideWithValue(libraryStore),
            favouritesStoreProvider.overrideWithValue(HiveFavouritesStore()),
            spaceRecordsStoreProvider.overrideWithValue(
              HiveSpaceRecordsStore(),
            ),
            userPrefsStoreProvider.overrideWithValue(HiveUserPrefsStore()),
          ],
          child: const BowserApp(),
        ),
      );
      await pumpUntilFound(tester, referenceChip());
      expect(tester.takeException(), isNull);
    });
  });
}
