import 'passage.dart';

/// The rendered content of a tab: a titled page made of passages.
///
/// A page carries content only; which tab resolves to it, and how, is decided
/// outside the domain — see `PageStore` for that seam (implementations live
/// in the data layer). Chapters, commentary entries, and notes are all pages.
final class TabPage {
  TabPage({
    required this.title,
    this.subtitle,
    this.sourceTitle,
    this.sourceLicense,
    required List<Passage> passages,
  }) : passages = List.unmodifiable(passages);

  final String title;

  /// An eyebrow line above the title, e.g. the book or collection name.
  final String? subtitle;

  /// Attribution from the translation's own metadata (`BibleDB.meta`), when
  /// the page was resolved through one: its title and license line.
  final String? sourceTitle;
  final String? sourceLicense;

  /// In reading order; commentaries may revisit verse ranges.
  final List<Passage> passages;
}
