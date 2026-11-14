import 'package:flutter/material.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import '../../../models/tab.dart';
import '../../config/theme.dart';
import 'asset_icon.dart';

/// Canonical literary divisions used to tint book icons with quiet per-genre
/// color accents.
enum BookGenre {
  law,
  history,
  poetry,
  prophets,
  gospels,
  epistles,
  apocalyptic,
  deuterocanon,
  fallback,
}

const _bookGenres = <String, BookGenre>{
  // Law (Pentateuch)
  'gen': BookGenre.law,
  'exod': BookGenre.law,
  'lev': BookGenre.law,
  'num': BookGenre.law,
  'deut': BookGenre.law,
  // Historical Books
  'josh': BookGenre.history,
  'judg': BookGenre.history,
  'ruth': BookGenre.history,
  '1sam': BookGenre.history,
  '2sam': BookGenre.history,
  '1kgs': BookGenre.history,
  '2kgs': BookGenre.history,
  '1chr': BookGenre.history,
  '2chr': BookGenre.history,
  'ezra': BookGenre.history,
  'neh': BookGenre.history,
  'esth': BookGenre.history,
  // Wisdom & Poetry
  'job': BookGenre.poetry,
  'ps': BookGenre.poetry,
  'prov': BookGenre.poetry,
  'eccl': BookGenre.poetry,
  'song': BookGenre.poetry,
  // Major & Minor Prophets
  'isa': BookGenre.prophets,
  'jer': BookGenre.prophets,
  'lam': BookGenre.prophets,
  'ezek': BookGenre.prophets,
  'dan': BookGenre.prophets,
  'hos': BookGenre.prophets,
  'joel': BookGenre.prophets,
  'amos': BookGenre.prophets,
  'obad': BookGenre.prophets,
  'jonah': BookGenre.prophets,
  'mic': BookGenre.prophets,
  'nah': BookGenre.prophets,
  'hab': BookGenre.prophets,
  'zeph': BookGenre.prophets,
  'hag': BookGenre.prophets,
  'zech': BookGenre.prophets,
  'mal': BookGenre.prophets,
  // Gospels & Acts
  'matt': BookGenre.gospels,
  'mark': BookGenre.gospels,
  'luke': BookGenre.gospels,
  'john': BookGenre.gospels,
  'acts': BookGenre.gospels,
  // Pauline & General Epistles
  'rom': BookGenre.epistles,
  '1cor': BookGenre.epistles,
  '2cor': BookGenre.epistles,
  'gal': BookGenre.epistles,
  'eph': BookGenre.epistles,
  'phil': BookGenre.epistles,
  'col': BookGenre.epistles,
  '1thess': BookGenre.epistles,
  '2thess': BookGenre.epistles,
  '1tim': BookGenre.epistles,
  '2tim': BookGenre.epistles,
  'titus': BookGenre.epistles,
  'phlm': BookGenre.epistles,
  'heb': BookGenre.epistles,
  'jas': BookGenre.epistles,
  '1pet': BookGenre.epistles,
  '2pet': BookGenre.epistles,
  '1john': BookGenre.epistles,
  '2john': BookGenre.epistles,
  '3john': BookGenre.epistles,
  'jude': BookGenre.epistles,
  // Apocalyptic
  'rev': BookGenre.apocalyptic,
  // Deuterocanon / Apocrypha
  'tob': BookGenre.deuterocanon,
  'jdt': BookGenre.deuterocanon,
  'addesth': BookGenre.deuterocanon,
  'wis': BookGenre.deuterocanon,
  'sir': BookGenre.deuterocanon,
  'bar': BookGenre.deuterocanon,
  'epjer': BookGenre.deuterocanon,
  'prazar': BookGenre.deuterocanon,
  'sus': BookGenre.deuterocanon,
  'bel': BookGenre.deuterocanon,
  '1macc': BookGenre.deuterocanon,
  '2macc': BookGenre.deuterocanon,
  '1esd': BookGenre.deuterocanon,
  '2esd': BookGenre.deuterocanon,
  'prman': BookGenre.deuterocanon,
};

/// All book IDs with a dedicated SVG in `assets/icons/books/`.
final Set<String> bookIconIds = Set.unmodifiable(_bookGenres.keys);

/// Resolves the canonical [BookGenre] for [bookId] and [kind].
BookGenre bookGenreFor(
  String? bookId, {
  StudyTabKind kind = StudyTabKind.bible,
}) {
  if (kind != StudyTabKind.bible || bookId == null) {
    return BookGenre.fallback;
  }
  return _bookGenres[bookId] ?? BookGenre.fallback;
}

/// Resolves the SVG asset path for [bookId] and [kind], falling back to
/// `_fallback.svg` for non-Bible tabs or unmapped book IDs.
String bookIconAsset(String? bookId, {StudyTabKind kind = StudyTabKind.bible}) {
  if (kind == StudyTabKind.bible &&
      bookId != null &&
      _bookGenres.containsKey(bookId)) {
    return 'assets/icons/books/$bookId.svg';
  }
  return 'assets/icons/books/_fallback.svg';
}

/// Decorative sculpted book SVG resolved from a tab's [bookId] and [kind],
/// tinted by its canonical genre unless an explicit [color] override is given.
class BookIcon extends StatelessWidget {
  const BookIcon({
    super.key,
    required this.bookId,
    this.kind = StudyTabKind.bible,
    this.selected = false,
    this.color,
    this.size = 16,
  });

  final String? bookId;
  final StudyTabKind kind;
  final bool selected;
  final Color? color;
  final double size;

  /// Resolves the genre-tinted color from [scheme] for [bookId] and [kind].
  static Color resolveColor(
    ShadColorScheme scheme, {
    required String? bookId,
    StudyTabKind kind = StudyTabKind.bible,
    bool selected = false,
  }) {
    final genre = bookGenreFor(bookId, kind: kind);
    final base = switch (genre) {
      BookGenre.law => scheme.genreLaw,
      BookGenre.history => scheme.genreHistory,
      BookGenre.poetry => scheme.genrePoetry,
      BookGenre.prophets => scheme.genreProphets,
      BookGenre.gospels => scheme.genreGospels,
      BookGenre.epistles => scheme.genreEpistles,
      BookGenre.apocalyptic => scheme.genreApocalyptic,
      BookGenre.deuterocanon => scheme.genreDeuterocanon,
      BookGenre.fallback =>
        selected ? scheme.foreground : scheme.mutedForeground,
    };
    if (genre == BookGenre.fallback) return base;
    return selected ? base : base.withValues(alpha: 0.72);
  }

  @override
  Widget build(BuildContext context) {
    final effectiveColor =
        color ??
        resolveColor(
          ShadTheme.of(context).colorScheme,
          bookId: bookId,
          kind: kind,
          selected: selected,
        );
    return AssetIcon(
      bookIconAsset(bookId, kind: kind),
      color: effectiveColor,
      size: size,
    );
  }
}
