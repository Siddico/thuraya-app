import 'package:flutter_test/flutter_test.dart';
import 'package:thuraya_app/features/simulator/model/magnetic_declination.dart';

/// Reference declinations from the NOAA World Magnetic Model 2025 (pygeomag
/// 1.1.0 with the official WMM_2025.COF coefficient file, altitude 0 km).
void main() {
  void check(double lat, double lon, DateTime when, double expected) {
    final double actual = MagneticDeclination.at(
      latitude: lat,
      longitude: lon,
      when: when,
    );
    expect(
      actual,
      closeTo(expected, 0.01),
      reason: 'declination at $lat,$lon on ${when.toIso8601String()}',
    );
  }

  test('Cairo agrees with WMM across the model epoch', () {
    check(30.0444, 31.2357, DateTime.utc(2026, 1, 1), 4.7515);
    check(30.0444, 31.2357, DateTime.utc(2026, 7, 1), 4.7640);
    check(30.0444, 31.2357, DateTime.utc(2027, 1, 1), 4.7765);
  });

  test('other cities agree with WMM', () {
    check(51.5, -0.12, DateTime.utc(2026, 1, 1), 1.0799);
    check(-33.87, 151.21, DateTime.utc(2026, 1, 1), 12.8107);
    check(45.0, 0.0, DateTime.utc(2026, 1, 1), 1.4406);
  });

  test('edge latitudes agree with WMM', () {
    check(-89.0, 10.0, DateTime.utc(2026, 1, 1), -40.3232);
    check(0.0, -60.0, DateTime.utc(2026, 1, 1), -16.8064);
  });

  test('declination drifts with the annual secular variation', () {
    final double a = MagneticDeclination.at(
      latitude: 30.0444,
      longitude: 31.2357,
      when: DateTime.utc(2025, 1, 1),
    );
    final double b = MagneticDeclination.at(
      latitude: 30.0444,
      longitude: 31.2357,
      when: DateTime.utc(2030, 1, 1),
    );
    expect(b, greaterThan(a));
    expect(b - a, inInclusiveRange(0.1, 0.4));
  });
}
