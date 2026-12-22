/// Shared dimensions keep page/search alignment and responsive density in sync.
abstract final class ReadingLayout {
  static const sidebarWidth = 240.0;
  static const rightPanelWidth = 340.0;
  static const readingMeasure = 650.0;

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
