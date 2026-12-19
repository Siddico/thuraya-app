import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:thuraya_app/data/models/sky_object.dart';
import 'package:thuraya_app/data/models/thuraya_content.dart';
import 'package:thuraya_app/data/repositories/thuraya_repository.dart';
import 'package:thuraya_app/features/simulator/model/astronomy.dart';

/// The Moon's position, checked against an independent ephemeris.
///
/// The expected numbers come from `ephem` 4.2.1 (the libastro library behind
/// PyEphem, which carries the JPL-derived lunar theory), read with the observer
/// at sea level and refraction switched off — the same geometric altitude and
/// azimuth this simulator computes. Four dates and four places, all well inside
/// the 1° the note promises: the largest error here is about 0.02°.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const double deg = math.pi / 180;

  const List<(String, double, double, double, double, double)> cases =
      <(String, double, double, double, double, double)>[
    // label, julian day, latitude, longitude, expected altitude, expected azimuth
    ('Cairo, 2026-12-19 20:00 UT', 2461390.333333, 30.0444, 31.2357, 6.692, 256.905),
    ('London, 2026-06-15 03:00 UT', 2461206.625, 51.5, -0.12, -2.277, 38.607),
    ('Sydney, 2027-03-05 10:30 UT', 2461464.9375, -33.87, 151.21, -20.551, 145.366),
    ('Default site, 2026-12-30 06:00 UT', 2461400.75, 45.0, 0.0, 36.837, 261.220),
  ];

  for (final (String label, double jd, double lat, double lon, double alt, double az)
      in cases) {
    test('the Moon matches the ephemeris: $label', () {
      final AltAz got = Astronomy.moonAltAz(jd: jd, latitude: lat, longitude: lon);
      final double deltaAz = ((got.az - az + 540) % 360) - 180;
      expect(got.alt, closeTo(alt, 1), reason: 'altitude at $label');
      expect(deltaAz.abs(), lessThan(1), reason: 'azimuth at $label');
      // The tight bound is what the implementation actually achieves.
      expect(got.alt, closeTo(alt, 0.25), reason: 'altitude at $label');
      expect(deltaAz.abs(), lessThan(0.25), reason: 'azimuth at $label');
    });
  }

  /// Where the Moon would sit seen from the Earth's centre, same formula.
  double geocentricAlt(double jd, double lat, double lon) {
    final ({double ra, double dec}) coords = Astronomy.moonRaDec(jd);
    final double lst = Astronomy.norm(
      280.46061837 + 360.98564736629 * (jd - 2451545) + lon,
    );
    final double ha = (lst - coords.ra) * deg;
    final double dec = coords.dec * deg;
    final double phi = lat * deg;
    return math.asin(
          math.sin(dec) * math.sin(phi) +
              math.cos(dec) * math.cos(phi) * math.cos(ha),
        ) /
        deg;
  }

  test('the parallax lowers the Moon by about the note\'s half a degree', () {
    const double jd = 2461390.333333;
    const double lat = 30.0444;
    const double lon = 31.2357;
    final AltAz topocentric = Astronomy.moonAltAz(
      jd: jd,
      latitude: lat,
      longitude: lon,
    );
    final double geocentric = geocentricAlt(jd, lat, lon);
    final double drop = geocentric - topocentric.alt;
    final double horizontalParallax =
        math.asin(6378.14 / Astronomy.moonDistance(jd)) / deg;

    // The drop is the horizontal parallax scaled by the cosine of the altitude.
    expect(drop, closeTo(horizontalParallax * math.cos(geocentric * deg), 0.002));
    expect(drop, greaterThan(0.5));
    expect(drop, lessThan(1.05));
  });

  test('the Moon is the first object, and the simulator routes it', () async {
    final ThurayaContent content = await const ThurayaRepository().loadContent();
    final SkyObject moon = content.skyObjects.first;
    expect(moon.name, 'Moon');
    expect(moon.isMoon, isTrue);

    final AltAz viaObject = Astronomy.altAz(
      object: moon,
      jd: 2461390.333333,
      latitude: 30.0444,
      longitude: 31.2357,
    );
    final AltAz direct = Astronomy.moonAltAz(
      jd: 2461390.333333,
      latitude: 30.0444,
      longitude: 31.2357,
    );
    expect(viaObject.alt, direct.alt);
    expect(viaObject.az, direct.az);
  });
}
