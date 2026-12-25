/// Distances and sizes in logical pixels.
abstract final class AppSizes {
  static const small = 8.0;
  static const medium = 16.0;
  static const large = 24.0;

  /// The empty edge of a page.
  static const page = 20.0;

  /// The smallest area that a finger hits reliably.
  static const touch = 48.0;

  /// A sheet of paper has nearly sharp corners. Everything that can be tapped
  /// is rounder.
  static const sheetCorner = 4.0;
  static const controlCorner = 12.0;

  /// Lines longer than this are hard to read.
  static const maxContentWidth = 640.0;

  /// From this width on, the navigation is at the side.
  static const sideNavigationFrom = 600.0;
}
