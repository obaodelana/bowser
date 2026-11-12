/// The user's durable preferences: the last chosen translation and the
/// theme. A value object — carried by the [UserPrefsStore] seam, never
/// holding retrieval or session logic.
final class UserPrefs {
  const UserPrefs({this.darkMode = false, this.translationId});

  /// Whether the reading shell uses the dark theme.
  final bool darkMode;

  /// The last translation the user chose as the search target, or null
  /// when none was chosen yet — new tabs then open in the bundled default.
  final String? translationId;

  UserPrefs copyWith({bool? darkMode, String? translationId}) => UserPrefs(
    darkMode: darkMode ?? this.darkMode,
    translationId: translationId ?? this.translationId,
  );

  @override
  bool operator ==(Object other) =>
      other is UserPrefs &&
      other.darkMode == darkMode &&
      other.translationId == translationId;

  @override
  int get hashCode => Object.hash(darkMode, translationId);

  Map<String, dynamic> toJson() => {
    'darkMode': darkMode,
    if (translationId != null) 'translationId': translationId,
  };

  factory UserPrefs.fromJson(Map<dynamic, dynamic> json) => UserPrefs(
    darkMode: (json['darkMode'] as bool?) ?? false,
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
