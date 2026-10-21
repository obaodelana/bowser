import 'study_space.dart';

/// The source of a session's studies: the study spaces that exist.
///
/// Answers an immutable snapshot; the session owns all further mutation
/// (opening and removing tabs, pinning, and the active ids). A live
/// connection or local storage is only another implementation.
abstract interface class StudyLibrary {
  /// All study spaces, in switcher order. The first one is the initial one.
  List<StudySpace> spaces();
}
