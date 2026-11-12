import 'package:hive/hive.dart';

import '../../models/search_history.dart';
import 'hive_storage.dart';

/// Hive-backed [SearchHistoryStore] with automatic compaction.
final class HiveSearchHistoryStore implements SearchHistoryStore {
  HiveSearchHistoryStore({Box<dynamic>? box}) : _boxInstance = box;

  Box<dynamic>? _boxInstance;

  Future<Box<dynamic>> _box() async =>
      _boxInstance ??= (Hive.isBoxOpen(BowserHiveBoxes.searchHistory)
      ? Hive.box<dynamic>(BowserHiveBoxes.searchHistory)
      : await openSearchHistoryBox());

  static const _key = 'history';

  @override
  Future<SearchHistory> load() async {
    final box = await _box();
    final raw = box.get(_key);
    if (raw is Map) {
      try {
        return SearchHistory.fromJson(raw);
      } catch (_) {
        return SearchHistory();
      }
    }
    return SearchHistory();
  }

  @override
  Future<void> save(SearchHistory history) async {
    final box = await _box();
    await box.put(_key, history.toJson());
  }

  @override
  Future<void> close() async {
    if (_boxInstance != null && _boxInstance!.isOpen) {
      await _boxInstance!.close();
    }
  }
}
