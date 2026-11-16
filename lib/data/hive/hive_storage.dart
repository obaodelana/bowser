import 'package:hive/hive.dart';

/// Box names and compaction strategies for Bowser Hive storage.
abstract final class BowserHiveBoxes {
  static const favourites = 'bowser_favourites_v1';
  static const searchHistory = 'bowser_search_history_v1';
  static const spaceRecords = 'bowser_space_records_v1';
  static const studyLibrary = 'bowser_study_library_v1';
  static const userPrefs = 'bowser_user_prefs_v1';
}

/// Opens the favourites box with its compaction strategy.
/// Favourites are added and deleted as chapters are toggled.
Future<Box<dynamic>> openFavouritesBox() => Hive.openBox<dynamic>(
  BowserHiveBoxes.favourites,
  compactionStrategy: (total, deleted) =>
      deleted >= 10 && (total > 0 && deleted / total > 0.2),
);

/// Opens the search history box with its compaction strategy.
/// Search history is never deleted or updated individually.
Future<Box<dynamic>> openSearchHistoryBox() => Hive.openBox<dynamic>(
  BowserHiveBoxes.searchHistory,
  compactionStrategy: (total, deleted) =>
      deleted >= 50 && (total > 0 && deleted / total > 0.5),
);

/// Opens the space records box with its compaction strategy.
/// Each space's records are rewritten on every visit, so compaction runs
/// actively to reclaim storage space.
Future<Box<dynamic>> openSpaceRecordsBox() => Hive.openBox<dynamic>(
  BowserHiveBoxes.spaceRecords,
  compactionStrategy: (total, deleted) =>
      deleted >= 10 && (total > 0 && deleted / total > 0.3),
);

/// Opens the study library box with its compaction strategy.
/// Tabs and spaces are frequently updated, so compaction runs actively
/// to reclaim storage space.
Future<Box<dynamic>> openStudyLibraryBox() => Hive.openBox<dynamic>(
  BowserHiveBoxes.studyLibrary,
  compactionStrategy: (total, deleted) =>
      deleted >= 10 && (total > 0 && deleted / total > 0.3),
);

/// Opens the user prefs box with its compaction strategy. Prefs hold a
/// single key that is overwritten, never deleted, so compaction stays
/// passive and reclaims space only after many rewrites.
Future<Box<dynamic>> openUserPrefsBox() => Hive.openBox<dynamic>(
  BowserHiveBoxes.userPrefs,
  compactionStrategy: (total, deleted) =>
      deleted >= 30 && (total > 0 && deleted / total > 0.5),
);
