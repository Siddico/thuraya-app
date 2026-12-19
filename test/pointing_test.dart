import 'package:flutter_test/flutter_test.dart';
import 'package:thuraya_app/features/simulator/model/pointing.dart';

/// Device frame: x right, y up the screen, z out of the screen. The aim axis is
/// -z (out of the back of the phone).
void main() {
  const List<double> flat = <double>[0, 0, 9.81];
  const List<double> upright = <double>[0, 9.81, 0];

  test('phone flat on a table aims at the ground', () {
    final Pointing? p = PointingSolver.from(
      accelerometer: flat,
      magnetometer: const <double>[0, 45, -10],
    );
    expect(p, isNotNull);
    expect(p!.altitude, closeTo(-90, 0.01));
  });

  test('phone upright, back to the north horizon, aims at north', () {
    final Pointing? p = PointingSolver.from(
      accelerometer: upright,
      magnetometer: const <double>[0, -10, -45],
    );
    expect(p, isNotNull);
    expect(p!.altitude, closeTo(0, 0.01));
    expect(p.azimuth, closeTo(0, 0.01));
  });

  test('phone turned a quarter turn clockwise aims east', () {
    // Same pose rotated about the vertical: the field now lies along +x.
    final Pointing? p = PointingSolver.from(
      accelerometer: upright,
      magnetometer: const <double>[-45, -10, 0],
    );
    expect(p, isNotNull);
    expect(p!.azimuth, closeTo(90, 0.01));
  });

  test('phone held 45 degrees up aims 45 degrees above the horizon', () {
    // Tilted back 45 degrees: up sits between +y and -z in the device frame.
    final Pointing? p = PointingSolver.from(
      accelerometer: const <double>[0, 6.936, -6.936],
      magnetometer: const <double>[0, -38.9, -24.75],
    );
    expect(p, isNotNull);
    expect(p!.altitude, closeTo(45, 0.5));
  });

  test('declination rotates magnetic north to true north', () {
    final Pointing? magnetic = PointingSolver.from(
      accelerometer: upright,
      magnetometer: const <double>[0, -10, -45],
    );
    final Pointing? trueNorth = PointingSolver.from(
      accelerometer: upright,
      magnetometer: const <double>[0, -10, -45],
      declination: 4.75,
    );
    expect(magnetic, isNotNull);
    expect(trueNorth, isNotNull);
    expect(trueNorth!.azimuth, closeTo(magnetic!.azimuth + 4.75, 0.001));
  });

  test('azimuth stays in 0..360 when the correction wraps', () {
    final Pointing? p = PointingSolver.from(
      accelerometer: upright,
      magnetometer: const <double>[0, -10, -45],
      declination: -10,
    );
    expect(p, isNotNull);
    expect(p!.azimuth, inInclusiveRange(0, 360));
    expect(p.azimuth, closeTo(350, 0.01));
  });

  test('degenerate readings return null instead of a wrong bearing', () {
    expect(
      PointingSolver.from(
        accelerometer: const <double>[0, 0, 0],
        magnetometer: const <double>[0, 45, -10],
      ),
      isNull,
    );
    expect(
      PointingSolver.from(
        accelerometer: upright,
        magnetometer: const <double>[0, 0, 0],
      ),
      isNull,
    );
    expect(
      PointingSolver.from(
        accelerometer: const <double>[0, 0],
        magnetometer: const <double>[0, 45, -10],
      ),
      isNull,
    );
    expect(
      PointingSolver.from(
        accelerometer: const <double>[double.nan, 0, 9.81],
        magnetometer: const <double>[0, 45, -10],
      ),
      isNull,
    );
  });

  test('separation measures degrees between sky directions', () {
    const Pointing p = Pointing(altitude: 45, azimuth: 0);
    expect(PointingSolver.separation(p, 45, 0), closeTo(0, 0.001));
    expect(PointingSolver.separation(p, 0, 0), closeTo(45, 0.001));
    expect(PointingSolver.separation(p, 45, 180), closeTo(90, 0.001));
  });
}
