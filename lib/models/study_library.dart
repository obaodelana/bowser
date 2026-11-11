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
}
