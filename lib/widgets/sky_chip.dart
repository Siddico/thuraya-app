import 'package:material_ui/material_ui.dart';

import '../core/theme/sky_colors.dart';
import '../core/theme/sky_highlight.dart';
import '../core/theme/sky_layout.dart';
import '../core/theme/sky_typography.dart';
import 'highlight_text.dart';

/// `.chip` from the site: a pill with a 1.5px ink border.
///
/// The site has no disabled styling for `.chip`, so a chip that cannot act
/// still looks like the others; only `.list button` dims when it is disabled.
class SkyChip extends StatelessWidget {
  const SkyChip({
    super.key,
    required this.label,
    this.onTap,
    this.active = false,
    this.enabled = true,
    this.highlightLabel = false,
  });

  final String label;
  final VoidCallback? onTap;
  final bool active;
  final bool enabled;

  /// Marks the label with the client's highlighter stroke. Off by default so
  /// the chips that are not meant to read as marked stay exactly as they are.
  final bool highlightLabel;

  @override
  Widget build(BuildContext context) {
    final SkyColors sky = context.sky;
    return GestureDetector(
      onTap: enabled ? onTap : null,
      child: MouseRegion(
        cursor: enabled ? SystemMouseCursors.click : SystemMouseCursors.basic,
        child: Container(
          // Chrome's flex line box for `font:12px/1.55` is 18.6 tall; Flutter
          // rounds the same line to 19, so the padding is trimmed to keep the
          // pill the 28.6px tall it is on the site.
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3.5),
          decoration: BoxDecoration(
            color: active ? sky.ind : Colors.transparent,
            border: Border.all(
              color: active ? sky.ind : sky.ink,
              width: 1.5,
            ),
            borderRadius: BorderRadius.circular(SkyLayout.chipRadius),
          ),
          child: highlightLabel
              ? HighlightText(
                  text: label,
                  color: SkyHighlight.fill,
                  enabled: Theme.of(context).brightness == Brightness.light,
                  style: SkyTypography.sans(
                    fontSize: 12,
                    height: SkyTypography.bodyHeight,
                    color: active ? Colors.white : sky.ink,
                  ),
                )
              : Text(
                  label,
                  style: SkyTypography.sans(
                    fontSize: 12,
                    height: SkyTypography.bodyHeight,
                    color: active ? Colors.white : sky.ink,
                  ),
                ),
        ),
      ),
    );
  }
}
