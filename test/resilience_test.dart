import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:thuraya_app/app.dart';
import 'package:thuraya_app/data/models/thuraya_content.dart';
import 'package:thuraya_app/data/repositories/thuraya_repository.dart';
import 'package:thuraya_app/features/simulator/view/simulator_view.dart';

class _Repo extends ThurayaRepository {
  const _Repo(this.content);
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
  for (final MapEntry<String, List<String>> e in families.entries) {
    final FontLoader l = FontLoader(e.key);
    for (final String p in e.value) {
      l.addFont(rootBundle.load(p));
    }
    await l.load();
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late ThurayaContent content;

  setUpAll(() async {
    await _loadFonts();
    content = await const ThurayaRepository().loadContent();
  });

  Future<void> pumpAt(
    WidgetTester tester,
    Size size, {
    double textScale = 1,
    Brightness brightness = Brightness.light,
    Locale locale = const Locale('en'),
    bool dark = false,
  }) async {
    tester.view.devicePixelRatio = 2;
    tester.view.physicalSize = size * 2;
    tester.platformDispatcher.textScaleFactorTestValue = textScale;
    tester.platformDispatcher.platformBrightnessTestValue = brightness;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    await tester.pumpWidget(
      ThurayaApp(
          repository: _Repo(content),
        clockStart: DateTime.fromMillisecondsSinceEpoch(
          1766053200000,
          isUtc: true,
        ),
        frozenClock: true,
        themeMode: dark ? ThemeMode.dark : ThemeMode.light,
      ),
    );
    await tester.pump(const Duration(milliseconds: 20));
    await tester.runAsync(() async {
      for (final Element e in find.byType(Image).evaluate()) {
        await precacheImage((e.widget as Image).image, e);
      }
    });
    await tester.pump(const Duration(milliseconds: 20));
    // ignore: avoid_print
    print('pumped $size scale=$textScale bright=$brightness');
  }

  for (final Size size in <Size>[
    const Size(320, 640),
    const Size(390, 844),
    const Size(844, 390),
    const Size(1280, 800),
  ]) {
    const List<double> scales = <double>[1, 1.3, 2];
    for (final double scale in scales) {
      testWidgets('no overflow $size x$scale', (WidgetTester tester) async {
        await pumpAt(tester, size, textScale: scale);
        expect(tester.takeException(), isNull);
        expect(find.byType(SimulatorView), findsOneWidget);
      });
    }
  }

  testWidgets('dark appearance renders', (WidgetTester tester) async {
    await pumpAt(tester, const Size(390, 844), dark: true);
    expect(tester.takeException(), isNull);
    expect(
      Theme.of(tester.element(find.byType(SimulatorView))).brightness,
      Brightness.dark,
    );
  });

  testWidgets('an Arabic platform locale keeps the layout LTR', (
    WidgetTester tester,
  ) async {
    await pumpAt(tester, const Size(390, 844), locale: const Locale('ar'));
    expect(tester.takeException(), isNull);
    final BuildContext ctx = tester.element(find.byType(SimulatorView));
    expect(Directionality.of(ctx), TextDirection.ltr);
  });
}
