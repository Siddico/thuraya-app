import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:thuraya_app/core/sky_strings.dart';
import 'package:thuraya_app/features/simulator/model/sensor_pointing.dart';
import 'package:thuraya_app/features/simulator/view/widgets/pointing_card.dart';

/// The card is the only place the sensor reading reaches the screen, so these
/// tests feed it streams the way a phone would.
void main() {
  Widget host(Widget child) => MaterialApp(home: Scaffold(body: child));

  testWidgets('waiting line before the first reading', (WidgetTester tester) async {
    final SensorPointing sensors = SensorPointing(
      accelerometerStream: const Stream<List<double>>.empty(),
      magnetometerStream: const Stream<List<double>>.empty(),
    )..start();
    addTearDown(sensors.dispose);
    await tester.pumpWidget(
      host(PointingCard(sensors: sensors, targets: const <PointingTarget>[])),
    );
    await tester.pump();
    expect(find.text(SkyStrings.sensorsWaiting), findsOneWidget);
  });

  testWidgets('a phone without these sensors says so', (WidgetTester tester) async {
    final SensorPointing sensors = SensorPointing(
      accelerometerStream: const Stream<List<double>>.empty(),
      magnetometerStream: const Stream<List<double>>.empty(),
    )..start();
    addTearDown(sensors.dispose);
    await tester.pumpWidget(
      host(PointingCard(sensors: sensors, targets: const <PointingTarget>[])),
    );
    await tester.pump(const Duration(seconds: 5));
    expect(find.text(SkyStrings.sensorsUnavailable), findsOneWidget);
  });

  testWidgets('a reading names the aim and the closest object', (WidgetTester tester) async {
    final StreamController<List<double>> acceleration =
        StreamController<List<double>>();
    final StreamController<List<double>> magneticField =
        StreamController<List<double>>();
    addTearDown(acceleration.close);
    addTearDown(magneticField.close);
    final SensorPointing sensors = SensorPointing(
      accelerometerStream: acceleration.stream,
      magnetometerStream: magneticField.stream,
    )..start();
    addTearDown(sensors.dispose);
    await tester.pumpWidget(
      host(
        PointingCard(
          sensors: sensors,
          targets: const <PointingTarget>[
            PointingTarget(name: 'Polaris', altitude: 0, azimuth: 0),
            PointingTarget(name: 'Sirius', altitude: 20, azimuth: 160),
          ],
        ),
      ),
    );
    // Phone upright with its back to the north horizon.
    acceleration.add(<double>[0, 9.81, 0]);
    magneticField.add(<double>[0, -10, -45]);
    await tester.pump();
    await tester.pump();

    expect(find.text(SkyStrings.pointingLabel), findsOneWidget);
    expect(find.textContaining('Alt 0°'), findsOneWidget);
    expect(find.textContaining('Closest: Polaris'), findsOneWidget);
  });

  testWidgets('aiming away from everything says so', (WidgetTester tester) async {
    final StreamController<List<double>> acceleration =
        StreamController<List<double>>();
    final StreamController<List<double>> magneticField =
        StreamController<List<double>>();
    addTearDown(acceleration.close);
    addTearDown(magneticField.close);
    final SensorPointing sensors = SensorPointing(
      accelerometerStream: acceleration.stream,
      magnetometerStream: magneticField.stream,
    )..start();
    addTearDown(sensors.dispose);
    await tester.pumpWidget(
      host(
        PointingCard(
          sensors: sensors,
          targets: const <PointingTarget>[
            PointingTarget(name: 'Polaris', altitude: 0, azimuth: 0),
          ],
        ),
      ),
    );
    // Phone upright with its back to the southern horizon.
    acceleration.add(<double>[0, 9.81, 0]);
    magneticField.add(<double>[0, -10, 45]);
    await tester.pump();
    await tester.pump();
    expect(find.text(SkyStrings.pointingNoObject), findsOneWidget);
  });
}
