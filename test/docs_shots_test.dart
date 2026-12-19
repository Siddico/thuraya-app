@Tags(<String>['golden'])
library;

import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:thuraya_app/app.dart';
import 'package:thuraya_app/data/models/thuraya_content.dart';
import 'package:thuraya_app/data/repositories/thuraya_repository.dart';
import 'package:thuraya_app/features/simulator/model/sensor_pointing.dart';

/// Regenerates the README screenshots and the hero frames in `docs/`.
/// Run with `flutter test test/docs_shots_test.dart`; tagged `golden` so CI
/// leaves it alone.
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

const Key kShotRoot = Key('shot-root');

Future<void> _shot(WidgetTester tester, String path) async {
  final RenderRepaintBoundary boundary = tester
      .renderObject<RenderRepaintBoundary>(find.byKey(kShotRoot));
  await tester.runAsync(() async {
    final ui.Image image = await boundary.toImage(pixelRatio: 1);
    final ByteData? bytes = await image.toByteData(
      format: ui.ImageByteFormat.png,
    );
    File(path)
      ..createSync(recursive: true)
      ..writeAsBytesSync(bytes!.buffer.asUint8List());
  });
}

Future<void> _settleImages(WidgetTester tester) async {
  await tester.runAsync(() async {
    for (final Element element in find.byType(Image).evaluate()) {
      await precacheImage((element.widget as Image).image, element);
    }
  });
  await tester.pump(const Duration(milliseconds: 20));
}

class _PreloadedRepository extends ThurayaRepository {
  const _PreloadedRepository(this.content);

  final ThurayaContent content;

  @override
  Future<ThurayaContent> loadContent() async => content;
}

void main() {
  late ThurayaContent content;

  setUpAll(() async {
    await _loadFonts();
    content = await const ThurayaRepository().loadContent();
  });

  Future<void> boot(WidgetTester tester, Size size) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = size;
    addTearDown(tester.view.reset);
    tester.binding.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(
      tester.binding.platformDispatcher.clearAccessibilityFeaturesTestValue,
    );
    await tester.pumpWidget(
      RepaintBoundary(
        key: kShotRoot,
        child: ThurayaApp(
              repository: _PreloadedRepository(content),
          clockStart: DateTime.utc(2026, 12, 18, 20),
        ),
      ),
    );
    for (int i = 0; i < 60 && find.text('Connect').evaluate().isEmpty; i++) {
      await tester.pump(const Duration(milliseconds: 20));
    }
    await _settleImages(tester);
  }

  // The screenshots show the sensor card filled in: a fixed reading stands in
  // for the phone, since the test runner has no accelerometer.
  setUp(() {
    SensorPointing.debugAccelerometer =
        Stream<List<double>>.fromIterable(<List<double>>[
      <double>[0, 9.81, 0],
    ]);
    SensorPointing.debugMagnetometer =
        Stream<List<double>>.fromIterable(<List<double>>[
      <double>[0, -10, -45],
    ]);
  });

  tearDown(() {
    SensorPointing.debugAccelerometer = null;
    SensorPointing.debugMagnetometer = null;
  });

  testWidgets('README screenshots', (WidgetTester tester) async {
    await boot(tester, const Size(390, 844));
    await tester.ensureVisible(find.text('Connect').first);
    await tester.pump();
    await tester.tap(find.text('Connect').first);
    await tester.pump(const Duration(milliseconds: 20));
    await tester.ensureVisible(find.text('Vega').first);
    await tester.pump();
    await tester.tap(find.text('Vega').first);
    await tester.pump(const Duration(milliseconds: 20));
    for (int i = 0; i < 80; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    await _settleImages(tester);
    await _shot(tester, 'docs/screenshots/simulator-phone.png');
  });

  testWidgets('README screenshot first-screen', (WidgetTester tester) async {
    // What the app shows the moment it opens: no splash, page at the top.
    await boot(tester, const Size(390, 844));
    await _shot(tester, 'docs/screenshots/first-screen.png');
  });

  testWidgets('README screenshot simulator-desktop', (
    WidgetTester tester,
  ) async {
    await boot(tester, const Size(1280, 800));
    await _shot(tester, 'docs/screenshots/simulator-desktop.png');
  });

  for (final (String name, int at) in <(String, int)>[
    ('01', 220),
    ('02', 430),
    ('03', 760),
  ]) {
    testWidgets('hero frame $name', (WidgetTester tester) async {
      tester.view.devicePixelRatio = 2;
      tester.view.physicalSize = const Size(780, 1688);
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        RepaintBoundary(
          key: kShotRoot,
          child: ThurayaApp(
                  repository: _PreloadedRepository(content),
            clockStart: DateTime.utc(2026, 12, 18, 20),
          ),
        ),
      );
      // Fixed budget so each frame lands at a known point of the entrance.
      await tester.pump();
      for (int i = 0; i < 8; i++) {
        await tester.pump(const Duration(milliseconds: 10));
      }
      await _settleImages(tester);
      await tester.pump(Duration(milliseconds: at));
      await _shot(tester, 'docs/brand/hero-$name.png');
    });
  }
}
