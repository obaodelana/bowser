import 'study_space.dart';

/// The ground truth of a session: the study spaces that exist, plus the last
/// selected one.
///
/// Mutable: spaces are seeded into it once, and space selection is written
/// in place. Providers hand the session its instance; the session mutates
/// and notifies.
final class StudyLibrary {
  StudyLibrary({required List<StudySpace> spaces, required this.activeSpaceId})
    : spaces = List.of(spaces) {
    if (!spaces.any((space) => space.uuid == activeSpaceId)) {
      throw ArgumentError('The active space must belong to the library.');
    }
  }

  /// In switcher order; the first one is the initial one.
  final List<StudySpace> spaces;

  String activeSpaceId;

  StudySpace get space =>
      spaces.firstWhere((space) => space.uuid == activeSpaceId);

  /// Rewrites the last selected space.
  void selectSpace(String spaceId) {
    if (!spaces.any((space) => space.uuid == spaceId)) {
      throw ArgumentError('Space "$spaceId" does not exist.');
    }
    activeSpaceId = spaceId;
  }

  /// Adds [space] to the library. The active space does not change — the
  /// session decides whether the new space is entered.
  void addSpace(StudySpace space) {
    if (spaces.any((existing) => existing.uuid == space.uuid)) {
      throw ArgumentError('Space "${space.uuid}" already exists.');
    }
    spaces.add(space);
  }

  /// Removes the space with [spaceId]. When the removed space was active,
  /// the space to its right becomes active — or, when it was the rightmost,
  /// the one taking its place. The library always keeps a space: removing
  /// the last one is refused.
  void removeSpace(String spaceId) {
    final index = spaces.indexWhere((space) => space.uuid == spaceId);
    if (index == -1) {
      throw ArgumentError('Space "$spaceId" does not exist.');
    }
    if (spaces.length == 1) {
      throw ArgumentError('The library must keep at least one study space.');
    }
    final removed = spaces.removeAt(index);
    if (activeSpaceId == spaceId) {
      final neighbor = index < spaces.length ? spaces[index] : spaces.last;
      activeSpaceId = neighbor.uuid;
    }
    assert(
      activeSpaceId != removed.uuid,
      'the removed space never stays active',
    );
  }

  Map<String, dynamic> toJson() => {
    'activeSpaceId': activeSpaceId,
    'spaces': [for (final space in spaces) space.toJson()],
  };

  factory StudyLibrary.fromJson(Map<dynamic, dynamic> json) => StudyLibrary(
    activeSpaceId: json['activeSpaceId'] as String,
    spaces: [
      for (final item in (json['spaces'] as List))
        StudySpace.fromJson(item as Map<dynamic, dynamic>),
    ],
  );
}

/// The persistence seam for study libraries (spaces, tabs, and their history).
/// A real storage helper implements this (Hive-backed in production, in-memory
/// for tests); callers speak only this interface.
abstract interface class StudyLibraryStore {
  /// Loads the persisted library, or null when nothing has been saved yet.
  Future<StudyLibrary?> load();

  /// Persists [library].
  Future<void> save(StudyLibrary library);

  /// Releases store resources.
  Future<void> close();
}
