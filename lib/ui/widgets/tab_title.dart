// Tab-title presentation shared by the chrome: the toolbar's reference
// address and the right panel's header both show the chapter part only —
// the translation id already has its own home beside the title.

/// The chapter part of a tab title, without its trailing translation id —
/// 'Proverbs 2 KJV' reads 'Proverbs 2'. Titles our anchors built always
/// carry the id; anything else (hand-written fixture anchors) passes
/// through untouched.
String chapterTitleOf(String title, String resourceId) {
  final id = resourceId.toUpperCase();
  if (id.isEmpty || !title.endsWith(' $id')) return title;
  return title.substring(0, title.length - id.length - 1);
}
