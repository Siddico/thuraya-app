@Tags(<String>['golden'])
library;

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:thuraya_app/app.dart';
import 'package:thuraya_app/data/models/thuraya_content.dart';
import 'package:thuraya_app/data/repositories/thuraya_repository.dart';
import 'package:thuraya_app/features/simulator/view/simulator_view.dart';
import 'package:thuraya_app/features/simulator/viewmodel/simulator_viewmodel.dart';

/// The instant both the site capture and these goldens are frozen at.
final DateTime kCaptureInstant = DateTime.fromMillisecondsSinceEpoch(
  1766053200000,
  isUtc: true,
);

class _PreloadedRepository extends ThurayaRepository {
  const _PreloadedRepository(this.content);

  final ThurayaContent content;

  @override
  Future<ThurayaContent> loadContent() async => content;
}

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

Future<void> _settleImages(WidgetTester tester) async {
  await tester.runAsync(() async {
    for (final Element element in find.byType(Image).evaluate()) {
      final Image image = element.widget as Image;
      await precacheImage(image.image, element);
    }
  });
  await tester.pump(const Duration(milliseconds: 10));
}

SimulatorViewModel _sim(WidgetTester tester) => Provider.of<SimulatorViewModel>(
  tester.element(find.byType(SimulatorView)),
  listen: false,
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late ThurayaContent content;

  setUpAll(() async {
    await _loadFonts();
    content = await const ThurayaRepository().loadContent();
  });

  const List<Size> sizes = <Size>[
    Size(320, 640),
    Size(360, 800),
    Size(390, 844),
    Size(430, 932),
    Size(768, 1024),
    Size(834, 1112),
    Size(1024, 768),
    Size(1280, 800),
    Size(1440, 900),
    Size(844, 390),
  ];

  for (final Size size in sizes) {
    final String tag = '${size.width.toInt()}x${size.height.toInt()}';

    Future<void> boot(
      WidgetTester tester, {
      ThemeMode theme = ThemeMode.light,
    }) async {
      tester.view.devicePixelRatio = 2;
      tester.view.physicalSize = size * 2;
      addTearDown(tester.view.reset);
      // The stage's entrance is a brand flourish, not part of what these
      // goldens compare: with motion turned off it opens settled, so the
      // captured instant is the same one the site was captured at.
      tester.binding.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(
        tester.binding.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
      await tester.pumpWidget(
        ThurayaApp(
              repository: _PreloadedRepository(content),
          clockStart: kCaptureInstant,
          frozenClock: true,
          themeMode: theme,
        ),
      );
      addTearDown(() async {
        await tester.pumpWidget(const SizedBox());
        await tester.pump();
      });
      await tester.pump(const Duration(milliseconds: 20));
      await tester.pump(const Duration(milliseconds: 20));
      await _settleImages(tester);
    }

    // Drives the view model directly: the controls can sit below the fold at
    // the larger sizes and a tap there would miss.
    Future<void> pickTarget(WidgetTester tester) async {
      final SimulatorViewModel vm = _sim(tester);
      vm.toggleConnection();
      await tester.pump(const Duration(milliseconds: 20));
      int index = 0;
      for (int i = 0; i < vm.objects.length; i++) {
        if (vm.objectAltitudes[i] > 0) {
          index = i;
          break;
        }
      }
      vm.selectObject(index);
      await tester.pump(const Duration(milliseconds: 20));
    }

    testWidgets('simulator a $tag', (WidgetTester tester) async {
      await boot(tester);
      await expectLater(
        find.byType(ThurayaApp),
        matchesGoldenFile('goldens/sim_a_$tag.png'),
      );
    });

    testWidgets('simulator dark $tag', (WidgetTester tester) async {
      // The app opens light; the dark theme is still covered here.
      await boot(tester, theme: ThemeMode.dark);
      await expectLater(
        find.byType(ThurayaApp),
        matchesGoldenFile('goldens/sim_dark_$tag.png'),
      );
    });

    testWidgets('simulator b $tag', (WidgetTester tester) async {
      await boot(tester);
      await pickTarget(tester);
      await _settleImages(tester);
      await expectLater(
        find.byType(ThurayaApp),
        matchesGoldenFile('goldens/sim_b_$tag.png'),
      );
    });

    testWidgets('simulator c $tag', (WidgetTester tester) async {
      await boot(tester);
      await pickTarget(tester);
      _sim(tester).go();
      for (int i = 0; i < 600 && _sim(tester).slewing; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      await _settleImages(tester);
      // ignore: avoid_print
      print(
        'GO $tag az=${_sim(tester).azimuth.toStringAsFixed(2)} '
        'alt=${_sim(tester).altitude.toStringAsFixed(2)} '
        'target=${_sim(tester).target?.name} status=${_sim(tester).status}',
      );
      await expectLater(
        find.byType(ThurayaApp),
        matchesGoldenFile('goldens/sim_c_$tag.png'),
      );
    });
  }
}
