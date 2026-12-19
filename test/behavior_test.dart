import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:thuraya_app/app.dart';
import 'package:thuraya_app/core/sky_strings.dart';
import 'package:thuraya_app/data/models/thuraya_content.dart';
import 'package:thuraya_app/data/repositories/thuraya_repository.dart';
import 'package:thuraya_app/features/shell/view/home_shell.dart';
import 'package:thuraya_app/features/simulator/model/astronomy.dart';
import 'package:thuraya_app/features/simulator/view/simulator_view.dart';
import 'package:thuraya_app/features/simulator/view/widgets/stage_view.dart';
import 'package:thuraya_app/features/simulator/viewmodel/simulator_viewmodel.dart';

/// Serves the content that `setUpAll` read once, so the tests do not depend on
/// asset-loading timing.
class _PreloadedRepository extends ThurayaRepository {
  const _PreloadedRepository(this.content);

  final ThurayaContent content;

  @override
  Future<ThurayaContent> loadContent() async => content;
}

/// The simulator runs off a frame ticker, so `pumpAndSettle` never returns;
/// every helper below pumps a fixed number of frames instead.
Future<void> pumpApp(WidgetTester tester, ThurayaContent content) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(430, 932);
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ThurayaApp(
      repository: _PreloadedRepository(content),
      clockStart: DateTime.utc(2026, 12, 18, 20),
    ),
  );
  addTearDown(() async {
    // Dispose the ticker with the tree so no transient callback outlives it.
    await tester.pumpWidget(const SizedBox());
    await tester.pump();
  });
  for (int i = 0; i < 10 && find.byType(HomeShell).evaluate().isEmpty; i++) {
    await tester.pump(const Duration(milliseconds: 20));
  }
  expect(find.byType(HomeShell), findsOneWidget);
}

SimulatorViewModel simulator(WidgetTester tester) =>
    Provider.of<SimulatorViewModel>(
      tester.element(find.byType(SimulatorView)),
      listen: false,
    );

Future<void> tapText(WidgetTester tester, String text) async {
  await tester.tap(find.text(text).first);
  await tester.pump(const Duration(milliseconds: 20));
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late ThurayaContent content;

  setUpAll(() async {
    // Without the bundled families the test falls back to Ahem, whose fixed
    // 1em advance wraps the chips into a different page height.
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
    content = await const ThurayaRepository().loadContent();
  });

  testWidgets('The app opens on the simulator under its own title', (
    WidgetTester tester,
  ) async {
    await pumpApp(tester, content);

    expect(find.byType(SimulatorView), findsOneWidget);
    expect(find.text(SkyStrings.appTitle), findsOneWidget);
    expect(SkyStrings.appTitle, 'Thuraya');
  });

  testWidgets('Connect chip toggles the connection', (
    WidgetTester tester,
  ) async {
    await pumpApp(tester, content);
    final SimulatorViewModel vm = simulator(tester);

    expect(vm.connected, isFalse);
    expect(find.text('Connected'), findsNothing);

    await tapText(tester, 'Connect');

    expect(vm.connected, isTrue);
    expect(find.text('Connected'), findsOneWidget);

    await tapText(tester, 'Connected');

    expect(vm.connected, isFalse);
    expect(find.text('Connect'), findsOneWidget);
  });

  testWidgets('The status line follows the connection', (
    WidgetTester tester,
  ) async {
    await pumpApp(tester, content);
    final SimulatorViewModel vm = simulator(tester);

    // Before connecting the page says exactly what the site says.
    expect(find.text('Connect your telescope to begin.'), findsOneWidget);

    await tapText(tester, 'Connect');
    expect(vm.connected, isTrue);
    expect(find.text(SkyStrings.statusReady(vm.selectedObject.name)),
        findsOneWidget);

    await tapText(tester, 'Connected');
    expect(find.text('Connect your telescope to begin.'), findsOneWidget);
  });

  testWidgets('Picking a target selects it and enables Go', (
    WidgetTester tester,
  ) async {
    await pumpApp(tester, content);
    final SimulatorViewModel vm = simulator(tester);

    await tapText(tester, 'Connect');
    expect(vm.canGo, isTrue, reason: 'the default target is above the horizon');

    await tapText(tester, 'Vega');
    expect(vm.selectedObject.name, 'Vega');
    expect(vm.canGo, isTrue);

    // An object under the horizon is greyed out and cannot be selected.
    await tapText(tester, 'Jupiter');
    expect(vm.selectedObject.name, 'Vega');
  });

  testWidgets('Go slews the mount and then tracks the target', (
    WidgetTester tester,
  ) async {
    await pumpApp(tester, content);
    final SimulatorViewModel vm = simulator(tester);

    await tapText(tester, 'Connect');
    await tapText(tester, 'Saturn');
    final double startAzimuth = vm.azimuth;
    final double startAltitude = vm.altitude;

    await tapText(tester, 'Go');

    expect(vm.slewing, isTrue);
    expect(vm.target?.name, 'Saturn');
    expect(vm.status, contains('Slewing to Saturn'));

    for (int i = 0; i < 600 && vm.slewing; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }

    expect(vm.slewing, isFalse);
    expect(vm.status, 'Tracking Saturn');
    expect(vm.statusOk, isTrue);
    expect(vm.azimuth, isNot(closeTo(startAzimuth, 0.001)));
    expect(vm.altitude, isNot(closeTo(startAltitude, 0.001)));
  });

  testWidgets('Clock speed scales the simulated time', (
    WidgetTester tester,
  ) async {
    await pumpApp(tester, content);
    final SimulatorViewModel vm = simulator(tester);

    double sample() {
      final double start = vm.julianDay;
      return start;
    }

    Future<double> elapsed() async {
      final double start = sample();
      for (int i = 0; i < 10; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      return vm.julianDay - start;
    }

    final double realTime = await elapsed();
    expect(realTime, greaterThan(0));

    await tester.tap(find.text('real time'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    await tester.tap(find.text('×600').last);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));

    expect(vm.clockSpeed, 600);
    final double fast = await elapsed();
    expect(fast / realTime, greaterThan(100));
  });

  testWidgets('A double tap on the drawing pans the mount through both axes', (
    WidgetTester tester,
  ) async {
    await pumpApp(tester, content);
    final SimulatorViewModel vm = simulator(tester);
    expect(vm.connected, isFalse);

    // Away from the two drawn hit targets, so this is the drawing itself.
    final Rect stage = tester.getRect(find.byType(StageView));
    final Offset spot = Offset(
      stage.left + stage.width * 0.06,
      stage.top + stage.height * 0.5,
    );
    await tester.tapAt(spot);
    await tester.pump(const Duration(milliseconds: 60));
    await tester.tapAt(spot);
    await tester.pump(const Duration(milliseconds: 60));

    expect(vm.showcaseRunning, isTrue);
    expect(vm.connected, isTrue, reason: 'the show connects to the mount');

    final double startAzimuth = vm.azimuth;
    final double startAltitude = vm.altitude;

    for (int i = 0; i < 400 && vm.showcaseRunning; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }

    expect(vm.showcaseRunning, isFalse);
    expect(vm.slewing, isFalse);
    expect(vm.azimuth, isNot(closeTo(startAzimuth, 0.01)));
    expect(vm.altitude, isNot(closeTo(startAltitude, 0.01)));
    expect(vm.status, SkyStrings.statusTracking(vm.target!.name));

    // The show ends on the pointing maths' own answer, not on a scripted one.
    final AltAz goal = Astronomy.altAz(
      object: vm.target!,
      jd: vm.julianDay,
      latitude: vm.latitude,
      longitude: vm.longitude,
    );
    expect(vm.altitude, closeTo(goal.alt, 0.2));
    final double deltaAzimuth = ((goal.az - vm.azimuth + 540) % 360) - 180;
    expect(deltaAzimuth.abs(), lessThan(0.2));
  });

  testWidgets('The app opens light whatever the system appearance is', (
    WidgetTester tester,
  ) async {
    // The site has no appearance toggle and reads light on this phone, so the
    // app always opens light; it does not follow the system appearance.
    await pumpApp(tester, content);
    expect(find.byIcon(Icons.dark_mode_outlined), findsNothing);
    expect(
      Theme.of(tester.element(find.byType(HomeShell))).brightness,
      Brightness.light,
    );

    tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(
      Theme.of(tester.element(find.byType(HomeShell))).brightness,
      Brightness.light,
      reason:
          'a phone in dark mode still opens the app in the site light theme',
    );
  });
}
