/// Which theme the shell follows: pinned light, pinned dark, or the
/// system's own brightness.
enum ThemeSetting { light, dark, auto }

/// The user's durable preferences: the last chosen translation and the
/// theme. A value object — carried by the [UserPrefsStore] seam, never
/// holding retrieval or session logic.
final class UserPrefs {
  const UserPrefs({this.themeSetting = ThemeSetting.light, this.translationId});

  /// Which theme the shell follows.
  final ThemeSetting themeSetting;

  /// The last translation the user chose as the search target, or null
  /// when none was chosen yet — new tabs then open in the bundled default.
  final String? translationId;

  UserPrefs copyWith({ThemeSetting? themeSetting, String? translationId}) =>
      UserPrefs(
        themeSetting: themeSetting ?? this.themeSetting,
        translationId: translationId ?? this.translationId,
      );

  @override
  bool operator ==(Object other) =>
      other is UserPrefs &&
      other.themeSetting == themeSetting &&
      other.translationId == translationId;

  @override
  int get hashCode => Object.hash(themeSetting, translationId);

  Map<String, dynamic> toJson() => {
    'themeSetting': themeSetting.name,
    if (translationId != null) 'translationId': translationId,
  };

  factory UserPrefs.fromJson(Map<dynamic, dynamic> json) => UserPrefs(
    themeSetting:
        ThemeSetting.values.asNameMap()[json['themeSetting']] ??
        // Older stores kept a plain darkMode bool; carry it across.
        ((json['darkMode'] as bool?) == true
            ? ThemeSetting.dark
            : ThemeSetting.light),
    translationId: json['translationId'] as String?,
  );
}

/// The persistence seam for [UserPrefs]. Plugs in here; state only speaks
/// the interface. Override in tests to isolate.
abstract interface class UserPrefsStore {
  /// The stored prefs, or null when nothing was saved yet.
  Future<UserPrefs?> load();

  Future<void> save(UserPrefs prefs);

  Future<void> close();
}
