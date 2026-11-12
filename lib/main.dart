import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';

import 'data/fixtures.dart';
import 'data/hive/hive_favourites_store.dart';
import 'data/hive/hive_search_history_store.dart';
import 'data/hive/hive_study_library_store.dart';
import 'data/hive/hive_user_prefs_store.dart';
import 'state/shell_state.dart';
import 'ui/bowser_app.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Hive.initFlutter();
  final libraryStore = HiveStudyLibraryStore();
  final initialLibrary = await libraryStore.load() ?? buildDefaultLibrary();
  runApp(
    ProviderScope(
      overrides: [
        studyLibraryProvider.overrideWithValue(initialLibrary),
        studyLibraryStoreProvider.overrideWithValue(libraryStore),
        favouritesStoreProvider.overrideWithValue(HiveFavouritesStore()),
        searchHistoryStoreProvider.overrideWithValue(HiveSearchHistoryStore()),
        userPrefsStoreProvider.overrideWithValue(HiveUserPrefsStore()),
      ],
      child: const BowserApp(),
    ),
  );
}
