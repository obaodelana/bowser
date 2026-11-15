/// Shared dimensions keep page/search alignment and responsive density in sync.
abstract final class ReadingLayout {
  static const sidebarWidth = 240.0;
  static const rightPanelWidth = 340.0;
  static const readingMeasure = 650.0;
  static double pageGutter(bool compact) => compact ? 20 : 48;
  static double toolbarHeight(bool compact) => compact ? 60 : 64;

  /// Left inset from the sidebar edge to row icons (`New tab` and tabs).
  static double sidebarRowInset(bool compact) => compact ? 7 : 9;
  static const sidebarTabIconGap = 10.0;
}
