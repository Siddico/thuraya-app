import 'package:material_ui/material_ui.dart';

/// Text with a highlighter stroke behind it.
///
/// The stroke hugs the words on every line, the way a marker pen does, rather
/// than filling a block behind the whole paragraph: each line gets its own
/// band that starts at its first glyph and ends at its last.
///
/// The text itself is still a real [Text], so semantics, text scaling and the
/// existing `find.text` lookups keep working; only a painter sits behind it.
class HighlightText extends StatelessWidget {
  const HighlightText({
    super.key,
    required this.text,
    required this.style,
    this.color,
    this.textAlign = TextAlign.start,
    this.maxLines,
    this.softWrap = true,
    this.enabled = true,
  });

  final String text;
  final TextStyle style;
  final Color? color;
  final TextAlign textAlign;
  final int? maxLines;
  final bool softWrap;

  /// False draws the plain [Text] and no stroke. The marked page the client
  /// approved is the light one; on the dark palette the same pale pen would
  /// swallow the muted text, so the stroke stays with the light design.
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    if (!enabled) {
      return Text(
        text,
        style: style,
        textAlign: textAlign,
        maxLines: maxLines,
        softWrap: softWrap,
      );
    }
    return CustomPaint(
      painter: _HighlightPainter(
        text: text,
        style: style,
        color: color ?? const Color(0xFFF1F5C2),
        textAlign: textAlign,
        maxLines: maxLines,
        textDirection: Directionality.of(context),
        textScaler: MediaQuery.textScalerOf(context),
        locale: Localizations.maybeLocaleOf(context),
      ),
      child: Text(
        text,
        style: style,
        textAlign: textAlign,
        maxLines: maxLines,
        softWrap: softWrap,
      ),
    );
  }
}

/// Paints one rounded band per laid-out line, behind the glyphs.
class _HighlightPainter extends CustomPainter {
  const _HighlightPainter({
    required this.text,
    required this.style,
    required this.color,
    required this.textAlign,
    required this.maxLines,
    required this.textDirection,
    required this.textScaler,
    required this.locale,
  });

  final String text;
  final TextStyle style;
  final Color color;
  final TextAlign textAlign;
  final int? maxLines;
  final TextDirection textDirection;
  final TextScaler textScaler;
  final Locale? locale;

  /// How far the stroke reaches past the words: a little on each side, less
  /// above and below, so it reads as a pen stroke rather than a box.
  static const double _padX = 3;
  static const double _padY = 1.5;
  static const Radius _radius = Radius.circular(3);

  @override
  void paint(Canvas canvas, Size size) {
    if (text.isEmpty || size.width <= 0 || size.height <= 0) {
      return;
    }
    final TextPainter painter = TextPainter(
      text: TextSpan(text: text, style: style),
      textAlign: textAlign,
      textDirection: textDirection,
      textScaler: textScaler,
      locale: locale,
      maxLines: maxLines,
    )..layout(maxWidth: size.width);

    final Paint paint = Paint()..color = color;
    for (final TextBox box in painter.getBoxesForSelection(
      TextSelection(baseOffset: 0, extentOffset: text.length),
    )) {
      final Rect band = Rect.fromLTRB(
        box.left - _padX,
        box.top - _padY,
        box.right + _padX,
        box.bottom + _padY,
      );
      canvas.drawRRect(RRect.fromRectAndRadius(band, _radius), paint);
    }
    painter.dispose();
  }

  @override
  bool shouldRepaint(_HighlightPainter oldDelegate) {
    return oldDelegate.text != text ||
        oldDelegate.style != style ||
        oldDelegate.color != color ||
        oldDelegate.textAlign != textAlign ||
        oldDelegate.maxLines != maxLines ||
        oldDelegate.textScaler != textScaler;
  }
}
