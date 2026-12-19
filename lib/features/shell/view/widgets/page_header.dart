import 'package:material_ui/material_ui.dart';

import '../../../../core/sky_strings.dart';
import '../../../../core/theme/sky_colors.dart';
import '../../../../core/theme/sky_highlight.dart';
import '../../../../core/theme/sky_layout.dart';
import '../../../../core/theme/sky_typography.dart';
import '../../../../widgets/highlight_text.dart';

/// `header` block: the site title, its description and the appearance toggle.
class PageHeader extends StatelessWidget {
  const PageHeader({super.key, required this.titleSize});

  final double titleSize;

  @override
  Widget build(BuildContext context) {
    final SkyColors sky = context.sky;
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: SkyLayout.pageMaxWidth),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            SkyLayout.pageGutter,
            SkyLayout.headerPaddingTop,
            SkyLayout.pageGutter,
            SkyLayout.headerPaddingBottom,
          ),
          child: SizedBox(
            width: double.infinity,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                // The title is the one place the app leaves the site's
                // hand-written heading: the name alone, set in the body
                // family at its boldest weight.
                Text(
                  SkyStrings.appTitle,
                  style: SkyTypography.sans(
                    fontSize: titleSize,
                    height: 1.15,
                    fontWeight: FontWeight.w600,
                    color: sky.ink,
                  ),
                ),
                const SizedBox(height: 6),
                ConstrainedBox(
                  constraints: const BoxConstraints(
                    maxWidth: SkyLayout.descriptionMaxWidth,
                  ),
                  // The client asked for the description to read as marked
                  // with the same pen as the rest of the page.
                  child: HighlightText(
                    text: SkyStrings.appDescription,
                    color: SkyHighlight.fill,
                    enabled: Theme.of(context).brightness == Brightness.light,
                    style: SkyTypography.sans(
                      fontSize: SkyTypography.bodySize,
                      height: SkyTypography.bodyHeight,
                      color: sky.mute,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
