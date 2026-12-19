import 'package:material_ui/material_ui.dart';

/// The client's highlighter strokes, taken from the marked-up screenshot they
/// sent. They are not part of the site palette: they exist only where a line
/// is meant to read as marked with a pen.
abstract final class SkyHighlight {
  /// Behind the page title, «Thuraya» (#F8F8C4 on the marked page).
  static const Color title = Color(0xFFF8F8C4);

  /// Behind the status line, «Connect your telescope to begin.» (#F1F5C2).
  static const Color status = Color(0xFFF1F5C2);
}
