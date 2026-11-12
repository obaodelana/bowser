import '../models/user_prefs.dart';

/// The in-memory [UserPrefsStore] for previews and tests: nothing survives
/// a reload.
final class MemoryUserPrefsStore implements UserPrefsStore {
  UserPrefs? _prefs;

  @override
  Future<UserPrefs?> load() async => _prefs;

  @override
  Future<void> save(UserPrefs prefs) async {
    _prefs = prefs;
  }

  @override
  Future<void> close() async {}
}
