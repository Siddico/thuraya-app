@Tags(<String>['golden'])
library;

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:thuraya_app/app.dart';

/// Loads the bundled families so goldens use the real typefaces.
Future<void> _loadFonts() async {
  const Map<String, List<String>> families = <String, List<String>>{
    'PatrickHand': <String>['google_fonts/PatrickHand-Regular.ttf'],
    'IBMPlexSans': <String>[
      'google_fonts/IBMPlexSans-Regular.ttf',
      'google_fonts/IBMPlexSans-SemiBold.ttf',
    ],
    'IBMPlexMono': <String>['google_fonts/IBMPlexMono-Regular.ttf'],
    'MaterialIcons': <String>['fonts/MaterialIcons-Regular.otf'],
  };
  for (final MapEntry<String, List<String>> entry in families.entries) {
    final FontLoader loader = FontLoader(entry.key);
    for (final String path in entry.value) {
      loader.addFont(rootBundle.load(path));
    }
    await loader.load();
  }
}

void main() {
  setUpAll(_loadFonts);

  testWidgets('app renders at three sizes', (WidgetTester tester) async {
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    // Skip the stage entrance so the goldens capture the settled page.
    tester.binding.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(
      tester.binding.platformDispatcher.clearAccessibilityFeaturesTestValue,
    );

    const List<Size> sizes = <Size>[
      Size(390, 844),
      Size(834, 1112),
      Size(1280, 800),
    ];

    for (final Size size in sizes) {
      tester.view.physicalSize = size;
      await tester.pumpWidget(
        ThurayaApp(
              clockStart: DateTime.utc(2026, 12, 18, 20),
        ),
      );
      await tester.runAsync(() async {
        for (final Element element in find.byType(Image).evaluate()) {
          final Image image = element.widget as Image;
          await precacheImage(image.image, element);
        }
      });
      await tester.pump(const Duration(milliseconds: 50));

      await expectLater(
        find.byType(ThurayaApp),
        matchesGoldenFile(
          'goldens/simulator_${size.width.toInt()}x${size.height.toInt()}.png',
        ),
      );
    }
  });
}
