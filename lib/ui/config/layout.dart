/// Shared dimensions keep page/search alignment and responsive density in sync.
abstract final class ReadingLayout {
  static const sidebarWidth = 240.0;
  static const rightPanelWidth = 340.0;
  static const readingMeasure = 650.0;

  /// Minimum bar width to keep the standalone translation dropdown visible in
  /// the browser bar. At or below medium portrait phone widths (≤480px), it
  /// folds inside the full-screen reference selector instead.
  static const barTranslationMinWidth = 480.0;

  /// Minimum main-pane width for the desktop split reference selector (side-by-
  /// side Old/New Testament columns + right chapter sidebar). Below this width
  /// the selector switches directly to the OT/NT tabbed view instead of
  /// stacking into a single testament column.
  static const desktopSelectorMinWidth = 960.0;

  /// The study-panel sheet's width on compact viewports: a drawer-width
  /// overlay, never full-screen, so the reading surface stays visible beside it.
  static const sidebarOverlayMaxWidth = 320.0;
  static double sidebarOverlayWidth(double viewportWidth) {
    final proportional = viewportWidth * .85;
    return proportional < sidebarOverlayMaxWidth
        ? proportional
        : sidebarOverlayMaxWidth;
  }

  static double pageGutter(bool compact) => compact ? 20 : 48;
  static double toolbarHeight(bool compact) => compact ? 60 : 64;

  /// Left inset from the sidebar edge to row icons (`New tab` and tabs).
  static double sidebarRowInset(bool compact) => compact ? 7 : 9;
  static const sidebarTabIconGap = 10.0;
}
