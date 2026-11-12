import 'package:hive/hive.dart';

import '../../models/user_prefs.dart';
import 'hive_storage.dart';

/// Hive-backed [UserPrefsStore]. Prefs change rarely — one key, a passive
/// compaction strategy.
final class HiveUserPrefsStore implements UserPrefsStore {
  HiveUserPrefsStore({Box<dynamic>? box}) : _boxInstance = box;

  Box<dynamic>? _boxInstance;

  Future<Box<dynamic>> _box() async =>
      _boxInstance ??= (Hive.isBoxOpen(BowserHiveBoxes.userPrefs)
      ? Hive.box<dynamic>(BowserHiveBoxes.userPrefs)
      : await openUserPrefsBox());

  static const _key = 'prefs';

  @override
  Future<UserPrefs?> load() async {
    final box = await _box();
    final raw = box.get(_key);
    if (raw is Map) {
      try {
        return UserPrefs.fromJson(raw);
      } catch (_) {
        return null;
      }
    }
    return null;
  }

  @override
  Future<void> save(UserPrefs prefs) async {
    final box = await _box();
    await box.put(_key, prefs.toJson());
  }

  @override
  Future<void> close() async {
    if (_boxInstance != null && _boxInstance!.isOpen) {
      await _boxInstance!.close();
    }
  }
}
