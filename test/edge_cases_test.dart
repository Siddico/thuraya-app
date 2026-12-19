import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:thuraya_app/app.dart';
import 'package:thuraya_app/core/sky_strings.dart';
import 'package:thuraya_app/data/models/sky_object.dart';
import 'package:thuraya_app/data/models/thuraya_content.dart';
import 'package:thuraya_app/data/repositories/thuraya_repository.dart';
import 'package:thuraya_app/features/shell/view/home_shell.dart';
import 'package:thuraya_app/features/simulator/model/astronomy.dart';
import 'package:thuraya_app/features/simulator/model/device_location.dart';
import 'package:thuraya_app/features/simulator/view/simulator_view.dart';
import 'package:thuraya_app/features/simulator/viewmodel/simulator_viewmodel.dart';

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
  for (final MapEntry<String, List<String>> entry in families.entries) {
    final FontLoader loader = FontLoader(entry.key);
    for (final String path in entry.value) {
      loader.addFont(rootBundle.load(path));
    }
    await loader.load();
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late ThurayaContent content;

  setUpAll(() async {
    await _loadFonts();
    content = await const ThurayaRepository().loadContent();
  });

  Future<void> pumpApp(
    WidgetTester tester, {
    Size size = const Size(430, 932),
  }) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = size;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ThurayaApp(
          repository: _Repo(content),
        clockStart: DateTime.utc(2026, 12, 18, 20),
      ),
    );
    for (int i = 0; i < 20 && find.byType(HomeShell).evaluate().isEmpty; i++) {
      await tester.pump(const Duration(milliseconds: 20));
    }
    await tester.pump(const Duration(milliseconds: 20));
  }

  SimulatorViewModel sim(WidgetTester tester) =>
      Provider.of<SimulatorViewModel>(
        tester.element(find.byType(SimulatorView)),
        listen: false,
      );

  Future<void> tapText(WidgetTester tester, String text) async {
    await tester.tap(find.text(text).first);
    await tester.pump(const Duration(milliseconds: 20));
  }

  int firstUp(SimulatorViewModel vm) {
    for (int i = 0; i < vm.objects.length; i++) {
      if (vm.objectAltitudes[i] > 0) {
        return i;
      }
    }
    return 0;
  }

  testWidgets('The whole page scrolls, header included', (
    WidgetTester tester,
  ) async {
    // A small phone: the page is taller than the screen, so the header has to
    // scroll away with the simulator instead of staying pinned.
    await pumpApp(tester, size: const Size(320, 640));
    final Finder page = find
        .byWidgetPredicate(
          (Widget w) =>
              w is Scrollable && w.axisDirection == AxisDirection.down,
        )
        .first;
    final ScrollableState state = tester.state<ScrollableState>(page);
    expect(state.position.maxScrollExtent, greaterThan(0));

    final Finder title = find.text(SkyStrings.appTitle);
    final double before = tester.getTopLeft(title).dy;
    state.position.jumpTo(200);
    await tester.pump();
    expect(tester.getTopLeft(title).dy, lessThan(before));
  });

  testWidgets('Rapid repeated Connect taps stay consistent', (
    WidgetTester tester,
  ) async {
    await pumpApp(tester);
    final SimulatorViewModel vm = sim(tester);
    for (int i = 0; i < 5; i++) {
      await tester.tap(
        find.text(i.isEven ? SkyStrings.connect : SkyStrings.connected).first,
      );
      await tester.pump(const Duration(milliseconds: 16));
    }
    // Five taps from "not connected" leave it connected, and the label agrees.
    expect(vm.connected, isTrue);
    expect(find.text(SkyStrings.connected), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Go before connecting does nothing', (WidgetTester tester) async {
    await pumpApp(tester);
    final SimulatorViewModel vm = sim(tester);
    expect(vm.canGo, isFalse);
    await tapText(tester, SkyStrings.go);
    expect(vm.target, isNull);
    expect(vm.slewing, isFalse);
    expect(vm.status, SkyStrings.statusConnect);
  });

  testWidgets('An object under the horizon cannot be picked', (
    WidgetTester tester,
  ) async {
    await pumpApp(tester);
    final SimulatorViewModel vm = sim(tester);
    vm.toggleConnection();
    await tester.pump();
    int down = -1;
    for (int i = 0; i < vm.objects.length; i++) {
      if (vm.objectAltitudes[i] <= 0) {
        down = i;
        break;
      }
    }
    expect(down, isNot(-1), reason: 'some object is below the horizon');
    final int before = vm.selectedIndex;
    await tester.tap(find.text(vm.objects[down].name).first);
    await tester.pump();
    expect(vm.selectedIndex, before, reason: 'a disabled chip does not select');
  });

  testWidgets('Changing the clock speed mid-slew still settles the mount', (
    WidgetTester tester,
  ) async {
    await pumpApp(tester);
    final SimulatorViewModel vm = sim(tester);
    vm.toggleConnection();
    vm.selectObject(firstUp(vm));
    vm.go();
    await tester.pump(const Duration(milliseconds: 200));
    expect(vm.slewing, isTrue);

    vm.setClockSpeed(60);
    for (int i = 0; i < 600 && vm.slewing; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(vm.slewing, isFalse);
    expect(vm.status, SkyStrings.statusTracking(vm.target!.name));
  });

  testWidgets('Rotating the screen mid-slew keeps the pointing state', (
    WidgetTester tester,
  ) async {
    await pumpApp(tester);
    final SimulatorViewModel vm = sim(tester);
    vm.toggleConnection();
    vm.selectObject(firstUp(vm));
    vm.go();
    await tester.pump(const Duration(milliseconds: 300));
    final SkyObject target = vm.target!;

    tester.view.physicalSize = const Size(932, 430);
    await tester.pump(const Duration(milliseconds: 16));
    expect(vm.target, target);
    for (int i = 0; i < 600 && vm.slewing; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(vm.slewing, isFalse);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Backgrounding and returning keeps the session', (
    WidgetTester tester,
  ) async {
    await pumpApp(tester);
    final SimulatorViewModel vm = sim(tester);
    vm.toggleConnection();
    vm.setLatitude(51);
    await tester.pump();

    // Flutter asserts valid transitions, so walk the real sequence.
    for (final AppLifecycleState state in <AppLifecycleState>[
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(state);
      await tester.pump(const Duration(milliseconds: 100));
    }

    expect(vm.connected, isTrue);
    expect(vm.latitude, 51);
    expect(tester.takeException(), isNull);
  });

  test('A denied location leaves the typed coordinates and reports why',
      () async {
    final SimulatorViewModel vm = SimulatorViewModel(
      objects: content.skyObjects,
      locationResolver: () async =>
          const LocationUnavailable(LocationFailure.denied),
      clockStart: DateTime.utc(2026, 12, 18, 20),
    );
    final LocationFailure? failure = await vm.useMyLocation();
    expect(failure, LocationFailure.denied);
    expect(vm.latitude, 45);
    expect(vm.status, SkyStrings.statusConnect);
  });

  test('No location support reports the typed-coordinate message', () async {
    final SimulatorViewModel vm = SimulatorViewModel(
      objects: content.skyObjects,
      clockStart: DateTime.utc(2026, 12, 18, 20),
    );
    final LocationFailure? failure = await vm.useMyLocation();
    expect(failure, LocationFailure.unsupported);
    expect(vm.status, SkyStrings.statusConnect);
  });

  test('A granted location updates both coordinates', () async {
    final SimulatorViewModel vm = SimulatorViewModel(
      objects: content.skyObjects,
      locationResolver: () async => const LocationFix(
        GeoPoint(latitude: 30.1, longitude: 31.4),
      ),
      clockStart: DateTime.utc(2026, 12, 18, 20),
    );
    final LocationFailure? failure = await vm.useMyLocation();
    expect(failure, isNull);
    expect(vm.latitude, 30.1);
    expect(vm.longitude, 31.4);
  });

  test('The pointing maths matches the site for a fixed star', () {
    final AltAz vega = Astronomy.altAz(
      object: const SkyObject(name: 'Vega', ra: 279.234, dec: 38.784),
      jd: Astronomy.julianDay(1766053200000),
      latitude: 45,
      longitude: 0,
    );
    // The site renders "Vega 62°" at this instant.
    expect(vega.alt, closeTo(62, 1));
  });
}
