import '../models/study_library.dart';

/// The in-memory [StudyLibraryStore] for previews and tests: nothing survives
/// a reload.
final class MemoryStudyLibraryStore implements StudyLibraryStore {
  StudyLibrary? _library;

  @override
  Future<StudyLibrary?> load() async => _library;

  @override
  Future<void> save(StudyLibrary library) async {
    _library = library;
  }

  @override
  Future<void> close() async {}
}
