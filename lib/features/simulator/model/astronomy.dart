import 'dart:math' as math;

import '../../../data/models/sky_object.dart';

/// Altitude/azimuth pair in degrees.
class AltAz {
  const AltAz({required this.alt, required this.az});

  final double alt;
  final double az;
}

/// A geographic position in degrees.
class GeoPoint {
  const GeoPoint({required this.latitude, required this.longitude});

  final double latitude;
  final double longitude;
}

/// Low-precision orbital elements, ported one-for-one from the simulator that
/// runs on the Thuraya site. Accuracy is about one degree.
class _Elements {
  const _Elements({
    required this.n0,
    required this.n1,
    required this.i0,
    required this.i1,
    required this.w0,
    required this.w1,
    required this.a,
    required this.e0,
    required this.e1,
    required this.m0,
    required this.m1,
  });

  final double n0;
  final double n1;
  final double i0;
  final double i1;
  final double w0;
  final double w1;
  final double a;
  final double e0;
  final double e1;
  final double m0;
  final double m1;
}

/// Pure astronomy helpers. No Flutter imports so the maths stays unit testable.
abstract final class Astronomy {
  static const double _deg = math.pi / 180;

  static const Map<String, _Elements> _planets = <String, _Elements>{
    'sun': _Elements(
      n0: 0,
      n1: 0,
      i0: 0,
      i1: 0,
      w0: 282.9404,
      w1: 4.70935e-5,
      a: 1,
      e0: 0.016709,
      e1: -1.151e-9,
      m0: 356.0470,
      m1: 0.9856002585,
    ),
    'ven': _Elements(
      n0: 76.6799,
      n1: 2.4659e-5,
      i0: 3.3946,
      i1: 2.75e-8,
      w0: 54.8910,
      w1: 1.38374e-5,
      a: 0.72333,
      e0: 0.006773,
      e1: -1.302e-9,
      m0: 48.0052,
      m1: 1.6021302244,
    ),
    'mar': _Elements(
      n0: 49.5574,
      n1: 2.11081e-5,
      i0: 1.8497,
      i1: -1.78e-8,
      w0: 286.5016,
      w1: 2.92961e-5,
      a: 1.523688,
      e0: 0.093405,
      e1: 2.516e-9,
      m0: 18.6021,
      m1: 0.5240207766,
    ),
    'jup': _Elements(
      n0: 100.4542,
      n1: 2.76854e-5,
      i0: 1.303,
      i1: -1.557e-7,
      w0: 273.8777,
      w1: 1.64505e-5,
      a: 5.20256,
      e0: 0.048498,
      e1: 4.469e-9,
      m0: 19.895,
      m1: 0.0830853001,
    ),
    'sat': _Elements(
      n0: 113.6634,
      n1: 2.3898e-5,
      i0: 2.4886,
      i1: -1.081e-7,
      w0: 339.3939,
      w1: 2.97661e-5,
      a: 9.55475,
      e0: 0.055546,
      e1: -9.499e-9,
      m0: 316.967,
      m1: 0.0334442282,
    ),
  };

  static double norm(double angle) => (angle % 360 + 360) % 360;

  static double julianDay(double unixMilliseconds) =>
      unixMilliseconds / 86400000 + 2440587.5;

  static List<double> _kepler(_Elements e, double d) {
    final double n = (e.n0 + e.n1 * d) * _deg;
    final double i = (e.i0 + e.i1 * d) * _deg;
    final double w = (e.w0 + e.w1 * d) * _deg;
    final double a = e.a;
    final double ec = e.e0 + e.e1 * d;
    final double m = (e.m0 + e.m1 * d) * _deg;

    double eccentricAnomaly = m + ec * math.sin(m) * (1 + ec * math.cos(m));
    for (int k = 0; k < 6; k++) {
      eccentricAnomaly -= (eccentricAnomaly -
              ec * math.sin(eccentricAnomaly) -
              m) /
          (1 - ec * math.cos(eccentricAnomaly));
    }

    final double xv = a * (math.cos(eccentricAnomaly) - ec);
    final double yv = a * math.sqrt(1 - ec * ec) * math.sin(eccentricAnomaly);
    final double v = math.atan2(yv, xv);
    final double r = math.sqrt(xv * xv + yv * yv);
    final double u = v + w;

    return <double>[
      r * (math.cos(n) * math.cos(u) - math.sin(n) * math.sin(u) * math.cos(i)),
      r * (math.sin(n) * math.cos(u) + math.cos(n) * math.sin(u) * math.cos(i)),
      r * math.sin(u) * math.sin(i),
      r,
      u,
    ];
  }

  /// Right ascension and declination for a planet key, in degrees.
  static ({double ra, double dec}) planetRaDec(String key, double jd) {
    final double d = jd - 2451543.5;
    final List<double> sun = _kepler(_planets['sun']!, d);
    final double sx = sun[3] * math.cos(sun[4]);
    final double sy = sun[3] * math.sin(sun[4]);

    final List<double> p = _kepler(_planets[key]!, d);
    final double x = p[0] + sx;
    final double y = p[1] + sy;
    final double z = p[2];
    final double ecl = (23.4393 - 3.563e-7 * d) * _deg;
    final double ye = y * math.cos(ecl) - z * math.sin(ecl);
    final double ze = y * math.sin(ecl) + z * math.cos(ecl);

    return (
      ra: norm(math.atan2(ye, x) / _deg),
      dec: math.atan2(ze, math.sqrt(x * x + ye * ye)) / _deg,
    );
  }

  static ({double ra, double dec}) equatorialOf(SkyObject object, double jd) {
    final String? planet = object.planet;
    if (planet != null) {
      return planetRaDec(planet, jd);
    }
    return (ra: object.ra ?? 0, dec: object.dec ?? 0);
  }


  // The Moon moves too fast for a fixed RA/Dec, so it gets its own ephemeris:
  // the main periodic terms of Meeus, Astronomical Algorithms (ch. 47), then
  // the horizontal parallax that shifts it for an observer on the ground.
  // Against the JPL-derived reference in `test/moon_test.dart` it lands within
  // a few hundredths of a degree.

  /// Longitude terms: D, M, M', F and the coefficient in 1e-6 degrees.
  static const List<List<double>> _moonLongitude = <List<double>>[
    <double>[0, 0, 1, 0, 6288774],
    <double>[2, 0, -1, 0, 1274027],
    <double>[2, 0, 0, 0, 658314],
    <double>[0, 0, 2, 0, 213618],
    <double>[0, 1, 0, 0, -185116],
    <double>[0, 0, 0, 2, -114332],
    <double>[2, 0, -2, 0, 58793],
    <double>[2, -1, -1, 0, 57066],
    <double>[2, 0, 1, 0, 53322],
    <double>[2, -1, 0, 0, 45758],
    <double>[0, 1, -1, 0, -40923],
    <double>[1, 0, 0, 0, -34720],
    <double>[0, 1, 1, 0, -30383],
    <double>[2, 0, 0, -2, 15327],
    <double>[0, 0, 1, 2, -12528],
    <double>[0, 0, 1, -2, 10980],
    <double>[4, 0, -1, 0, 10675],
    <double>[0, 0, 3, 0, 10034],
    <double>[4, 0, -2, 0, 8548],
    <double>[2, 1, -1, 0, -7888],
    <double>[2, 1, 0, 0, -6766],
    <double>[1, 0, -1, 0, -5163],
    <double>[1, 1, 0, 0, 4987],
    <double>[2, -1, 1, 0, 4036],
    <double>[2, 0, 2, 0, 3994],
    <double>[4, 0, 0, 0, 3861],
    <double>[2, 0, -3, 0, 3665],
    <double>[0, 1, -2, 0, -2689],
    <double>[2, 0, -1, 2, -2602],
    <double>[2, -1, -2, 0, 2390],
    <double>[1, 0, 1, 0, -2348],
    <double>[2, -2, 0, 0, 2236],
    <double>[0, 1, 2, 0, -2120],
    <double>[0, 2, 0, 0, -2069],
    <double>[2, -2, -1, 0, 2048],
    <double>[2, 0, 1, -2, -1773],
    <double>[2, 0, 0, 2, -1595],
    <double>[4, -1, -1, 0, 1215],
    <double>[0, 0, 2, 2, -1110],
    <double>[3, 0, -1, 0, -892],
    <double>[2, 1, 1, 0, -810],
    <double>[4, -1, -2, 0, 759],
    <double>[0, 2, -1, 0, -713],
    <double>[2, 2, -1, 0, -700],
    <double>[2, 1, -2, 0, 691],
    <double>[2, -1, 0, -2, 596],
    <double>[4, 0, 1, 0, 549],
    <double>[0, 0, 4, 0, 537],
    <double>[4, -1, 0, 0, 520],
    <double>[1, 0, -2, 0, -487],
    <double>[2, 1, 0, -2, -399],
    <double>[0, 0, 2, -2, -381],
    <double>[1, 1, 1, 0, 351],
    <double>[3, 0, -2, 0, -340],
    <double>[4, 0, -3, 0, 330],
    <double>[2, -1, 2, 0, 327],
    <double>[0, 2, 1, 0, -323],
    <double>[1, 1, -1, 0, 299],
    <double>[2, 0, 3, 0, 294],
  ];

  /// Latitude terms: the same arguments, in 1e-6 degrees.
  static const List<List<double>> _moonLatitude = <List<double>>[
    <double>[0, 0, 0, 1, 5128122],
    <double>[0, 0, 1, 1, 280602],
    <double>[0, 0, 1, -1, 277693],
    <double>[2, 0, 0, -1, 173237],
    <double>[2, 0, -1, 1, 55413],
    <double>[2, 0, -1, -1, 46271],
    <double>[2, 0, 0, 1, 32573],
    <double>[0, 0, 2, 1, 17198],
    <double>[2, 0, 1, -1, 9266],
    <double>[0, 0, 2, -1, 8822],
    <double>[2, -1, 0, -1, 8216],
    <double>[2, 0, -2, -1, 4324],
    <double>[2, 0, 1, 1, 4200],
    <double>[2, 1, 0, -1, -3359],
    <double>[2, -1, -1, 1, 2463],
    <double>[2, -1, 0, 1, 2211],
    <double>[2, -1, -1, -1, 2065],
    <double>[0, 1, -1, -1, -1870],
    <double>[4, 0, -1, -1, 1828],
    <double>[0, 1, 0, 1, -1794],
    <double>[0, 0, 0, 3, -1749],
    <double>[0, 1, -1, 1, -1565],
    <double>[1, 0, 0, 1, -1491],
    <double>[0, 1, 1, 1, -1475],
    <double>[0, 1, 1, -1, -1410],
    <double>[0, 1, 0, -1, -1344],
    <double>[1, 0, 0, -1, -1335],
    <double>[0, 0, 3, 1, 1107],
    <double>[4, 0, 0, -1, 1021],
    <double>[4, 0, -1, 1, 833],
  ];

  /// Distance terms, in 1e-3 km.
  static const List<List<double>> _moonDistance = <List<double>>[
    <double>[0, 0, 1, 0, -20905355],
    <double>[2, 0, -1, 0, -3699111],
    <double>[2, 0, 0, 0, -2955968],
    <double>[0, 0, 2, 0, -569925],
    <double>[0, 1, 0, 0, 48888],
    <double>[0, 0, 0, 2, -3149],
    <double>[2, 0, -2, 0, 246158],
    <double>[2, -1, -1, 0, -152138],
    <double>[2, 0, 1, 0, -170733],
    <double>[2, -1, 0, 0, -204586],
    <double>[0, 1, -1, 0, -129620],
    <double>[1, 0, 0, 0, 108743],
    <double>[0, 1, 1, 0, 104755],
    <double>[2, 0, 0, -2, 10321],
    <double>[0, 0, 1, -2, 79661],
    <double>[4, 0, -1, 0, -34782],
    <double>[0, 0, 3, 0, -23210],
    <double>[4, 0, -2, 0, -21636],
    <double>[2, 1, -1, 0, 24208],
    <double>[2, 1, 0, 0, 30824],
    <double>[1, 0, -1, 0, -8379],
    <double>[1, 1, 0, 0, -16675],
    <double>[2, -1, 1, 0, -12831],
    <double>[2, 0, 2, 0, -10445],
    <double>[4, 0, 0, 0, -11650],
    <double>[2, 0, -3, 0, 14403],
    <double>[0, 1, -2, 0, -7003],
    <double>[2, -1, -2, 0, 10056],
    <double>[1, 0, 1, 0, 6322],
    <double>[2, -2, 0, 0, -9884],
    <double>[0, 1, 2, 0, 5751],
    <double>[0, 2, 0, 0, -4950],
    <double>[2, -2, -1, 0, 4130],
    <double>[2, 0, 0, 2, -3958],
    <double>[4, -1, -1, 0, 3258],
    <double>[0, 0, 2, 2, 2616],
    <double>[3, 0, -1, 0, -1897],
    <double>[2, 1, 1, 0, -2117],
    <double>[4, -1, -2, 0, 2354],
  ];

  static double _moonTerm(
    List<double> term,
    double d,
    double m,
    double mp,
    double f,
    double e, {
    required bool cosine,
  }) {
    final double argument = (term[0] * d + term[1] * m + term[2] * mp + term[3] * f) * _deg;
    final double factor = math.pow(e, term[1].abs()).toDouble();
    return term[4] * factor * (cosine ? math.cos(argument) : math.sin(argument));
  }

  /// The Moon's geocentric right ascension and declination, in degrees.
  static ({double ra, double dec}) moonRaDec(double jd) {
    final double t = (jd - 2451545.0) / 36525.0;
    final double lp = 218.3164477 +
        481267.88123421 * t -
        0.0015786 * t * t +
        t * t * t / 538841 -
        t * t * t * t / 65194000;
    final double d = 297.8501921 +
        445267.1114034 * t -
        0.0018819 * t * t +
        t * t * t / 545868 -
        t * t * t * t / 113065000;
    final double m = 357.5291092 +
        35999.0502909 * t -
        0.0001536 * t * t +
        t * t * t / 24490000;
    final double mp = 134.9633964 +
        477198.8675055 * t +
        0.0087414 * t * t +
        t * t * t / 69699 -
        t * t * t * t / 14712000;
    final double f = 93.2720950 +
        483202.0175233 * t -
        0.0036539 * t * t -
        t * t * t / 3526000 +
        t * t * t * t / 863310000;
    final double a1 = 119.75 + 131.849 * t;
    final double a2 = 53.09 + 479264.290 * t;
    final double a3 = 313.45 + 481266.484 * t;
    final double e = 1 - 0.002516 * t - 0.0000074 * t * t;

    double sl = 0;
    for (final List<double> term in _moonLongitude) {
      sl += _moonTerm(term, d, m, mp, f, e, cosine: false);
    }
    sl += 3958 * math.sin(a1 * _deg) +
        1962 * math.sin((lp - f) * _deg) +
        318 * math.sin(a2 * _deg);

    double sb = 0;
    for (final List<double> term in _moonLatitude) {
      sb += _moonTerm(term, d, m, mp, f, e, cosine: false);
    }
    sb += -2235 * math.sin(lp * _deg) +
        382 * math.sin(a3 * _deg) +
        175 * math.sin((a1 - f) * _deg) +
        175 * math.sin((a1 + f) * _deg) +
        127 * math.sin((lp - mp) * _deg) -
        115 * math.sin((lp + mp) * _deg);

    final double lambda = norm(lp + sl / 1e6) * _deg;
    final double beta = sb / 1e6 * _deg;
    final double obliquity = (23.4392911 - 0.0130042 * t) * _deg;

    final double ra = math.atan2(
      math.sin(lambda) * math.cos(obliquity) -
          math.tan(beta) * math.sin(obliquity),
      math.cos(lambda),
    );
    final double dec = math.asin(
      math.sin(beta) * math.cos(obliquity) +
          math.cos(beta) * math.sin(obliquity) * math.sin(lambda),
    );
    return (ra: norm(ra / _deg), dec: dec / _deg);
  }

  /// The Moon's distance from the Earth's centre, in kilometres.
  static double moonDistance(double jd) {
    final double t = (jd - 2451545.0) / 36525.0;
    final double d = 297.8501921 +
        445267.1114034 * t -
        0.0018819 * t * t +
        t * t * t / 545868 -
        t * t * t * t / 113065000;
    final double m = 357.5291092 +
        35999.0502909 * t -
        0.0001536 * t * t +
        t * t * t / 24490000;
    final double mp = 134.9633964 +
        477198.8675055 * t +
        0.0087414 * t * t +
        t * t * t / 69699 -
        t * t * t * t / 14712000;
    final double f = 93.2720950 +
        483202.0175233 * t -
        0.0036539 * t * t -
        t * t * t / 3526000 +
        t * t * t * t / 863310000;
    final double e = 1 - 0.002516 * t - 0.0000074 * t * t;
    double sr = 0;
    for (final List<double> term in _moonDistance) {
      sr += _moonTerm(term, d, m, mp, f, e, cosine: true);
    }
    return 385000.56 + sr / 1000;
  }

  /// Horizon coordinates for the Moon, with the parallax of an observer on the
  /// ground folded in: the Moon is close enough that it drops by up to about a
  /// degree compared with where it would be seen from the Earth's centre.
  static AltAz moonAltAz({
    required double jd,
    required double latitude,
    required double longitude,
  }) {
    final ({double ra, double dec}) coords = moonRaDec(jd);
    final double lst =
        norm(280.46061837 + 360.98564736629 * (jd - 2451545) + longitude);
    final double ha = (lst - coords.ra) * _deg;
    final double dec = coords.dec * _deg;
    final double phi = latitude * _deg;

    final double alt = math.asin(
      math.sin(dec) * math.sin(phi) +
          math.cos(dec) * math.cos(phi) * math.cos(ha),
    );
    final double az = norm(
      math.atan2(
                math.sin(ha),
                math.cos(ha) * math.sin(phi) - math.tan(dec) * math.cos(phi),
              ) /
              _deg +
          180,
    );

    final double parallax =
        math.asin(6378.14 / moonDistance(jd)) / _deg * math.cos(alt);
    return AltAz(alt: alt / _deg - parallax, az: az);
  }

  /// Horizon coordinates for [object] seen from [latitude]/[longitude].
  static AltAz altAz({
    required SkyObject object,
    required double jd,
    required double latitude,
    required double longitude,
  }) {
    if (object.isMoon) {
      return moonAltAz(jd: jd, latitude: latitude, longitude: longitude);
    }
    final ({double ra, double dec}) coords = equatorialOf(object, jd);
    final double lst =
        norm(280.46061837 + 360.98564736629 * (jd - 2451545) + longitude);
    final double ha = (lst - coords.ra) * _deg;
    final double d = coords.dec * _deg;
    final double p = latitude * _deg;

    final double alt = math.asin(
          math.sin(d) * math.sin(p) + math.cos(d) * math.cos(p) * math.cos(ha),
        ) /
        _deg;
    final double az = norm(
      math.atan2(
                math.sin(ha),
                math.cos(ha) * math.sin(p) - math.tan(d) * math.cos(p),
              ) /
              _deg +
          180,
    );
    return AltAz(alt: alt, az: az);
  }
}
