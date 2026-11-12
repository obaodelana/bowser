import 'package:hive/hive.dart';

import '../../models/study_library.dart';
import 'hive_storage.dart';

/// Hive-backed [StudyLibraryStore] with active compaction for tabs and spaces.
final class HiveStudyLibraryStore implements StudyLibraryStore {
  HiveStudyLibraryStore({Box<dynamic>? box}) : _boxInstance = box;

  Box<dynamic>? _boxInstance;

  Future<Box<dynamic>> _box() async =>
      _boxInstance ??= (Hive.isBoxOpen(BowserHiveBoxes.studyLibrary)
      ? Hive.box<dynamic>(BowserHiveBoxes.studyLibrary)
      : await openStudyLibraryBox());

  static const _key = 'library';

  @override
  Future<StudyLibrary?> load() async {
    final box = await _box();
    final raw = box.get(_key);
    if (raw is Map) {
      try {
        return StudyLibrary.fromJson(raw);
      } catch (_) {
        return null;
      }
    }
    return null;
  }

  @override
  Future<void> save(StudyLibrary library) async {
    final box = await _box();
    await box.put(_key, library.toJson());
  }

  @override
  Future<void> close() async {
    if (_boxInstance != null && _boxInstance!.isOpen) {
      await _boxInstance!.close();
    }
  }
}
