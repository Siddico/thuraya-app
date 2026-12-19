import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator/geolocator.dart';
import 'package:material_ui/material_ui.dart';
import 'package:thuraya_app/app.dart';
import 'package:thuraya_app/core/sky_strings.dart';
import 'package:thuraya_app/data/models/thuraya_content.dart';
import 'package:thuraya_app/data/repositories/thuraya_repository.dart';
import 'package:thuraya_app/features/shell/view/home_shell.dart';
import 'package:thuraya_app/features/simulator/model/device_location.dart';
import 'package:thuraya_app/features/simulator/view/widgets/location_dialog.dart';

/// Stands in for the platform so the location path runs end to end without a
/// device: the same code the app runs, against scripted answers.
class _FakeGeolocator extends GeolocatorPlatform {
  _FakeGeolocator({
    this.serviceEnabled = true,
    this.permission = LocationPermission.whileInUse,
    this.answerToRequest,
    this.lastKnown,
    this.current,
    this.currentError,
  });

  final bool serviceEnabled;
  LocationPermission permission;
  final LocationPermission? answerToRequest;
  final Position? lastKnown;
  final Position? current;
  final Object? currentError;

  int lastKnownCalls = 0;
  int currentCalls = 0;
  int appSettingsCalls = 0;
  int locationSettingsCalls = 0;
  Duration? currentTimeLimit;

  @override
  Future<bool> isLocationServiceEnabled() async => serviceEnabled;

  @override
  Future<LocationPermission> checkPermission() async => permission;

  @override
  Future<LocationPermission> requestPermission() async =>
      answerToRequest ?? permission;

  @override
  Future<Position?> getLastKnownPosition({
    bool forceLocationManager = false,
  }) async {
    lastKnownCalls++;
    return lastKnown;
  }

  @override
  Future<Position> getCurrentPosition({
    LocationSettings? locationSettings,
  }) async {
    currentCalls++;
    currentTimeLimit = locationSettings?.timeLimit;
    if (currentError != null) {
      throw currentError!;
    }
    return current!;
  }

  @override
  Future<bool> openAppSettings() async {
    appSettingsCalls++;
    return true;
  }

  @override
  Future<bool> openLocationSettings() async {
    locationSettingsCalls++;
    return true;
  }
}

Position _position(double latitude, double longitude) => Position(
  latitude: latitude,
  longitude: longitude,
  timestamp: DateTime.utc(2026, 12, 18, 20),
  accuracy: 10,
  altitude: 0,
  altitudeAccuracy: 0,
  heading: 0,
  headingAccuracy: 0,
  speed: 0,
  speedAccuracy: 0,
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

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late GeolocatorPlatform original;
  late ThurayaContent content;

  setUpAll(() async {
    await _loadFonts();
    content = await const ThurayaRepository().loadContent();
  });

  setUp(() {
    original = GeolocatorPlatform.instance;
  });

  tearDown(() {
    GeolocatorPlatform.instance = original;
  });

  group('DeviceLocation', () {
    test('uses the stored position first and does not wait for a fix', () async {
      final _FakeGeolocator platform = _FakeGeolocator(
        lastKnown: _position(30.1, 31.4),
        current: _position(1, 2),
      );
      GeolocatorPlatform.instance = platform;

      final LocationOutcome outcome = await DeviceLocation.resolve();

      expect(outcome, isA<LocationFix>());
      final LocationFix fix = outcome as LocationFix;
      expect(fix.point.latitude, 30.1);
      expect(fix.point.longitude, 31.4);
      expect(platform.lastKnownCalls, 1);
      expect(platform.currentCalls, 0, reason: 'the stored position was enough');
    });

    test('asks for a fresh fix, with a time limit, when nothing is stored',
        () async {
      final _FakeGeolocator platform = _FakeGeolocator(
        current: _position(29.07, 31.09),
      );
      GeolocatorPlatform.instance = platform;

      final LocationOutcome outcome = await DeviceLocation.resolve();

      expect(outcome, isA<LocationFix>());
      expect((outcome as LocationFix).point.latitude, 29.07);
      expect(platform.currentCalls, 1);
      expect(platform.currentTimeLimit, DeviceLocation.fixTimeout);
    });

    test('a switched-off service says so', () async {
      final _FakeGeolocator platform = _FakeGeolocator(serviceEnabled: false);
      GeolocatorPlatform.instance = platform;

      final LocationOutcome outcome = await DeviceLocation.resolve();

      expect(
        (outcome as LocationUnavailable).reason,
        LocationFailure.serviceDisabled,
      );
      expect(platform.lastKnownCalls, 0);
    });

    test('a permission that is off for good says so', () async {
      GeolocatorPlatform.instance = _FakeGeolocator(
        permission: LocationPermission.deniedForever,
      );

      final LocationOutcome outcome = await DeviceLocation.resolve();

      expect(
        (outcome as LocationUnavailable).reason,
        LocationFailure.deniedForever,
      );
    });

    test('a declined request says so', () async {
      GeolocatorPlatform.instance = _FakeGeolocator(
        permission: LocationPermission.denied,
        answerToRequest: LocationPermission.denied,
      );

      final LocationOutcome outcome = await DeviceLocation.resolve();

      expect((outcome as LocationUnavailable).reason, LocationFailure.denied);
    });

    test('a fix that never arrives says so', () async {
      GeolocatorPlatform.instance = _FakeGeolocator(
        currentError: TimeoutException('no fix'),
      );

      final LocationOutcome outcome = await DeviceLocation.resolve();

      expect((outcome as LocationUnavailable).reason, LocationFailure.noFix);
    });

    test('the two settings screens are reachable', () async {
      final _FakeGeolocator platform = _FakeGeolocator();
      GeolocatorPlatform.instance = platform;

      expect(await DeviceLocation.openAppSettings(), isTrue);
      expect(await DeviceLocation.openLocationSettings(), isTrue);
      expect(platform.appSettingsCalls, 1);
      expect(platform.locationSettingsCalls, 1);
    });
  });

  group('on screen', () {
    Future<void> boot(WidgetTester tester, _FakeGeolocator platform) async {
      GeolocatorPlatform.instance = platform;
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(430, 932);
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        ThurayaApp(
              repository: _PreloadedRepository(content),
          clockStart: DateTime.utc(2026, 12, 18, 20),
        ),
      );
      for (int i = 0; i < 10 && find.byType(HomeShell).evaluate().isEmpty; i++) {
        await tester.pump(const Duration(milliseconds: 20));
      }
      addTearDown(() async {
        await tester.pumpWidget(const SizedBox());
        await tester.pump();
      });
    }

    Future<void> tapText(WidgetTester tester, String text) async {
      await tester.ensureVisible(find.text(text).first);
      await tester.pump();
      await tester.tap(find.text(text).first);
      // Long enough for the card's open or close transition to finish.
      for (int i = 0; i < 12; i++) {
        await tester.pump(const Duration(milliseconds: 40));
      }
    }

    testWidgets('a stored position fills both coordinates and opens nothing', (
      WidgetTester tester,
    ) async {
      await boot(tester, _FakeGeolocator(lastKnown: _position(30.1, 31.4)));
      await tapText(tester, SkyStrings.useMyLocation);

      // The fields show two decimals, so the fix is visible where the user
      // types coordinates by hand.
      expect(find.text('30.10'), findsOneWidget);
      expect(find.text('31.40'), findsOneWidget);
      expect(find.byType(LocationDialog), findsNothing);
      expect(find.text(SkyStrings.statusConnect), findsOneWidget);
    });

    testWidgets('a permission denied for good opens the card that fixes it', (
      WidgetTester tester,
    ) async {
      final _FakeGeolocator platform = _FakeGeolocator(
        permission: LocationPermission.deniedForever,
      );
      await boot(tester, platform);
      await tapText(tester, SkyStrings.useMyLocation);

      expect(find.byType(LocationDialog), findsOneWidget);
      expect(find.text(SkyStrings.locationDeniedForeverTitle), findsOneWidget);
      expect(find.text(SkyStrings.locationDeniedForeverBody), findsOneWidget);
      // The pointing status line is untouched: the message is in the card.
      expect(find.text(SkyStrings.statusConnect), findsOneWidget);

      await tapText(tester, SkyStrings.openAppSettings);

      expect(find.byType(LocationDialog), findsNothing);
      expect(platform.appSettingsCalls, 1);
      expect(tester.takeException(), isNull);
    });

    testWidgets('a switched-off service opens the card for the location settings',
        (WidgetTester tester) async {
      final _FakeGeolocator platform = _FakeGeolocator(serviceEnabled: false);
      await boot(tester, platform);
      await tapText(tester, SkyStrings.useMyLocation);

      expect(find.text(SkyStrings.locationServiceOffTitle), findsOneWidget);
      expect(find.text(SkyStrings.locationServiceOffBody), findsOneWidget);

      await tapText(tester, SkyStrings.openLocationSettings);

      expect(find.byType(LocationDialog), findsNothing);
      expect(platform.locationSettingsCalls, 1);
    });

    testWidgets('a declined request offers another try that works', (
      WidgetTester tester,
    ) async {
      // The first attempt is declined, the second is granted: the card's
      // action has to lead somewhere, not just repeat the same message.
      final _FakeGeolocator platform = _FakeGeolocator(
        permission: LocationPermission.denied,
        answerToRequest: LocationPermission.denied,
        lastKnown: _position(30.1, 31.4),
      );
      await boot(tester, platform);
      await tapText(tester, SkyStrings.useMyLocation);

      expect(find.text(SkyStrings.locationDeniedTitle), findsOneWidget);
      expect(find.text(SkyStrings.locationDeniedBody), findsOneWidget);

      platform.permission = LocationPermission.whileInUse;
      await tapText(tester, SkyStrings.tryAgain);

      expect(find.byType(LocationDialog), findsNothing);
      expect(find.text('30.10'), findsOneWidget);
      expect(find.text('31.40'), findsOneWidget);
    });

    testWidgets('a fix that never arrives offers another try', (
      WidgetTester tester,
    ) async {
      await boot(tester, _FakeGeolocator(currentError: TimeoutException('x')));
      await tapText(tester, SkyStrings.useMyLocation);

      expect(find.text(SkyStrings.locationNoFixTitle), findsOneWidget);
      expect(find.text(SkyStrings.locationNoFixBody), findsOneWidget);
      expect(find.text(SkyStrings.tryAgain), findsOneWidget);
    });

    testWidgets('cancel closes the card and changes nothing', (
      WidgetTester tester,
    ) async {
      final _FakeGeolocator platform = _FakeGeolocator(
        permission: LocationPermission.deniedForever,
      );
      await boot(tester, platform);
      await tapText(tester, SkyStrings.useMyLocation);
      expect(find.byType(LocationDialog), findsOneWidget);

      await tapText(tester, SkyStrings.cancel);

      expect(find.byType(LocationDialog), findsNothing);
      expect(platform.appSettingsCalls, 0);
      expect(find.text('45'), findsOneWidget, reason: 'latitude is unchanged');
      expect(find.text(SkyStrings.statusConnect), findsOneWidget);
    });

    testWidgets('the card never opens on its own', (
      WidgetTester tester,
    ) async {
      await boot(tester, _FakeGeolocator(permission: LocationPermission.denied));
      for (int i = 0; i < 30; i++) {
        await tester.pump(const Duration(milliseconds: 50));
      }
      expect(find.byType(LocationDialog), findsNothing);
    });

    testWidgets('the note reads from the left, like the site', (
      WidgetTester tester,
    ) async {
      await boot(tester, _FakeGeolocator());
      final Text note = tester.widget<Text>(
        find.text(SkyStrings.simulatorNote),
      );
      expect(note.textAlign, isNot(TextAlign.center));
    });
  });
}
