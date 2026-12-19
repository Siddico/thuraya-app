import 'package:material_ui/material_ui.dart';

/// The client's highlighter stroke, taken from the marked-up screenshot they
/// sent (#F1F5C2). It is not part of the site palette: it exists only where a
/// line is meant to read as marked with a pen.
abstract final class SkyHighlight {
  /// The fill behind the marked text.
  static const Color fill = Color(0xFFF1F5C2);
}
