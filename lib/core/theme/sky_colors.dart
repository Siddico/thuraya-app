import 'package:material_ui/material_ui.dart';

/// The seven CSS custom properties of the Thuraya site, plus the stage canvas
/// colour that the original page keeps constant in both themes.
@immutable
class SkyColors extends ThemeExtension<SkyColors> {
  const SkyColors({
    required this.bg,
    required this.paper,
    required this.ink,
    required this.mute,
    required this.ind,
    required this.line,
    required this.ok,
    required this.stage,
  });

  final Color bg;
  final Color paper;
  final Color ink;
  final Color mute;
  final Color ind;
  final Color line;
  final Color ok;
  final Color stage;

  /// `:root` defaults from the site stylesheet.
  static const SkyColors light = SkyColors(
    bg: Color(0xFFE6E6E9),
    paper: Color(0xFFF4F4F6),
    ink: Color(0xFF1D1D24),
    mute: Color(0xFF5D5D6B),
    ind: Color(0xFF4535F0),
    line: Color(0xFFC9C9D2),
    ok: Color(0xFF1A8A4A),
    stage: Color(0xFFE4E4E4),
  );

  /// `prefers-color-scheme: dark` overrides from the site stylesheet.
  static const SkyColors dark = SkyColors(
    bg: Color(0xFF17161B),
    paper: Color(0xFF202028),
    ink: Color(0xFFECECF2),
    mute: Color(0xFF9A9AAA),
    ind: Color(0xFF8F85FF),
    line: Color(0xFF34343F),
    ok: Color(0xFF4AD08A),
    stage: Color(0xFFE4E4E4),
  );

  @override
  SkyColors copyWith({
    Color? bg,
    Color? paper,
    Color? ink,
    Color? mute,
    Color? ind,
    Color? line,
    Color? ok,
    Color? stage,
  }) {
    return SkyColors(
      bg: bg ?? this.bg,
      paper: paper ?? this.paper,
      ink: ink ?? this.ink,
      mute: mute ?? this.mute,
      ind: ind ?? this.ind,
      line: line ?? this.line,
      ok: ok ?? this.ok,
      stage: stage ?? this.stage,
    );
  }

  @override
  SkyColors lerp(ThemeExtension<SkyColors>? other, double t) {
    if (other is! SkyColors) {
      return this;
    }
    return SkyColors(
      bg: Color.lerp(bg, other.bg, t)!,
      paper: Color.lerp(paper, other.paper, t)!,
      ink: Color.lerp(ink, other.ink, t)!,
      mute: Color.lerp(mute, other.mute, t)!,
      ind: Color.lerp(ind, other.ind, t)!,
      line: Color.lerp(line, other.line, t)!,
      ok: Color.lerp(ok, other.ok, t)!,
      stage: Color.lerp(stage, other.stage, t)!,
    );
  }
}

/// Convenience accessor used by every widget in the app.
extension SkyColorsX on BuildContext {
  SkyColors get sky => Theme.of(this).extension<SkyColors>() ?? SkyColors.light;
}
