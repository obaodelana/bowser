import 'package:hive/hive.dart';

import '../../models/space_records.dart';
import 'hive_storage.dart';

/// Hive-backed [SpaceRecordsStore]: one key per study space.
///
/// The recents that used to live in their own box now sit beside the visit
/// log, so a space's memory is one value — written, read and dropped as a
/// whole.
final class HiveSpaceRecordsStore implements SpaceRecordsStore {
  HiveSpaceRecordsStore({Box<dynamic>? box}) : _boxInstance = box;

  Box<dynamic>? _boxInstance;

  Future<Box<dynamic>> _box() async =>
      _boxInstance ??= (Hive.isBoxOpen(BowserHiveBoxes.spaceRecords)
      ? Hive.box<dynamic>(BowserHiveBoxes.spaceRecords)
      : await openSpaceRecordsBox());

  @override
  Future<Map<String, SpaceRecords>> load() async {
    final box = await _box();
    final records = <String, SpaceRecords>{};
    for (final key in box.keys) {
      final raw = box.get(key);
      if (raw is! Map || key is! String) continue;
      try {
        records[key] = SpaceRecords.fromJson(raw);
      } catch (_) {
        // A damaged entry costs that space its memory, never the app.
      }
    }
    return records;
  }

  @override
  Future<void> save(String spaceId, SpaceRecords records) async {
    final box = await _box();
    await box.put(spaceId, records.toJson());
  }

  @override
  Future<void> delete(String spaceId) async {
    final box = await _box();
    await box.delete(spaceId);
  }

  @override
  Future<void> close() async {
    if (_boxInstance != null && _boxInstance!.isOpen) {
      await _boxInstance!.close();
    }
  }
}
