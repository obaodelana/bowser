import 'tab.dart';

/// One row of the passage search menu: either an anchor that opens into a
/// study tab, or a non-selectable hint line.
final class SearchSuggestion {
  const SearchSuggestion({
    required this.label,
    required this.detail,
    this.anchor,
    this.hits,
    this.fromKeywordSearch = false,
  });

  /// The row's title, e.g. 'Genesis 2' — empty for hint lines.
  final String label;

  /// The supporting line, e.g. '66 chapters', 'King James Version',
  /// '3 searches' — for hints, the hint text itself.
  final String detail;

  /// The anchor this row opens, or null for a hint line.
  final StudyTab? anchor;

  /// How often the search history has recorded this anchor, when it has.
  final int? hits;

  /// Whether the row came from the full-text keyword search rather than a
  /// scripture reference: keyword rows carry their own translation (the
  /// snippet's), so hosts can treat the two open paths differently.
  final bool fromKeywordSearch;

  bool get isHint => anchor == null;
}
