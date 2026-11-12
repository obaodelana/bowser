import 'package:hive/hive.dart';

import '../../models/favourites.dart';
import '../../models/tab.dart';
import 'hive_storage.dart';

/// Hive-backed [FavouritesStore] with automatic compaction.
final class HiveFavouritesStore implements FavouritesStore {
  HiveFavouritesStore({Box<dynamic>? box}) : _boxInstance = box;

  Box<dynamic>? _boxInstance;

  Future<Box<dynamic>> _box() async =>
      _boxInstance ??= (Hive.isBoxOpen(BowserHiveBoxes.favourites)
      ? Hive.box<dynamic>(BowserHiveBoxes.favourites)
      : await openFavouritesBox());

  static var _seq = 0;

  String _key(StudyTab tab) =>
      '${tab.resourceId}:${tab.location?.bookId}:${tab.location?.chapter}';

  @override
  Future<List<StudyTab>> load() async {
    final box = await _box();
    final items = <(int, StudyTab)>[];
    for (final raw in box.values) {
      if (raw is Map) {
        try {
          final tabRaw = raw['tab'] ?? raw;
          final order = (raw['order'] as int?) ?? 0;
          items.add((
            order,
            StudyTab.fromJson(tabRaw as Map<dynamic, dynamic>),
          ));
        } catch (_) {
          // Drop corrupted entry safely
        }
      }
    }
    // Newest first (highest order first).
    items.sort((a, b) => b.$1.compareTo(a.$1));
    return items.map((e) => e.$2).toList();
  }

  @override
  Future<void> add(StudyTab favourite) async {
    final box = await _box();
    final twin = chapterTwin(favourite);
    final key = _key(twin);
    final order =
        DateTime.now().microsecondsSinceEpoch * 1000 + (_seq++ % 1000);
    await box.put(key, {'tab': twin.toJson(), 'order': order});
  }

  @override
  Future<void> remove(StudyTab favourite) async {
    final box = await _box();
    await box.delete(_key(favourite));
  }

  @override
  Future<void> close() async {
    if (_boxInstance != null && _boxInstance!.isOpen) {
      await _boxInstance!.close();
    }
  }
}
