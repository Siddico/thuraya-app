/// Every user-visible string that is not part of the fetched content.
///
/// The copy is taken verbatim from the project site. Two runtime messages are
/// adapted for a native client: the browser-only wording ("in this browser")
/// becomes "on this device".
///
/// The app is called Thuraya; the site and the repository keep the Skykid name.
abstract final class SkyStrings {
  /// The name on the launcher.
  static const String brandName = 'Thuraya';

  /// The app's title, written here once: the header, the task switcher and the
  /// page title all read this value, so the final wording is a one-line change.
  /// The site still carries its old subtitle; the app's title is the name only.
  static const String appTitle = 'Thuraya';

  static const String appDescription =
      'A two-axis alt-azimuth telescope on a tripod, driven by two geared '
      'stepper motors and an ESP32. Pick an object on your phone, and the '
      'mount slews to it and keeps it centered. The simulator below runs the '
      'real pointing math.';

  // Simulator.
  static const String simulatorHint =
      'Tap the Bluetooth icon to connect, pick an object, then tap the button '
      'on the phone. The tube and base dot move as the motors would.';
  static const String simulatorNote =
      'Planet positions use low-precision orbital elements (about 1° accuracy). '
      'The Moon adds its main corrections and a parallax shift for your '
      'location (about 0.5°). The Sun is left out on purpose: never point a '
      'telescope at it without a certified solar filter.';
  static const String connect = 'Connect';
  static const String connected = 'Connected';
  static const String go = 'Go';
  static const String keepTracking = 'Keep tracking';
  static const String clock = 'Clock';
  static const String latitude = 'Lat';
  static const String longitude = 'Lon';
  static const String useMyLocation = 'Use my location';
  static const String clockRealTime = 'real time';
  static const String clock60 = '×60';
  static const String clock600 = '×600';
  static const String belowHorizonShort = 'down';
  static const String goOn = 'GO ON';
  static const String readoutAzimuth = 'AZIMUTH';
  static const String readoutAltitude = 'ALTITUDE';
  static const String readoutTarget = 'TARGET';
  static const String targetNone = 'NONE';
  static const String stageLabel =
      'Interactive design sketch of the Thuraya telescope, mount and phone app';
  static const String bluetoothToggle = 'Toggle Bluetooth connection';
  static const String goToSelected = 'Go to selected object';
  static const String readoutUnknown = '–';

  // Simulator status line.
  static const String statusConnect = 'Connect your telescope to begin.';
  static String statusBelowHorizon(String name) =>
      '$name is below the horizon right now.';
  static String statusReady(String name) => 'Ready. Go on $name.';
  static String statusSlewing(String name) => 'Slewing to $name…';
  static String statusTracking(String name) => 'Tracking $name';
  static String statusPointed(String name) =>
      'Pointed at $name. Tracking is off.';
  static String statusHasSet(String name) =>
      '$name has set. Choose another object.';

  // Sensor pointing card. The phone's own compass, under the status line.
  static const String pointingLabel = 'Phone pointing';
  static String pointingReadout(int azimuth, int altitude) =>
      'Az $azimuth\u00b0 \u00b7 Alt $altitude\u00b0';
  static String pointingClosest(String name, int separation) =>
      'Closest: $name \u00b7 $separation\u00b0 away';
  static const String pointingNoObject = 'No object within 5\u00b0 of the aim.';
  static const String sensorsWaiting = 'Reading the phone sensors\u2026';
  static const String sensorsUnavailable =
      'Sensors not available on this device.';

  // Location. The card that answers a failed attempt: a short title, one line
  // of explanation, and the one action that moves the user forward.
  static const String locationDeniedForeverTitle = 'Location permission is off';
  static const String locationDeniedForeverBody =
      'This app needs your permission to read the position. Turn it on in the '
      'app settings, or type the coordinates yourself.';
  static const String locationServiceOffTitle = 'Location is off';
  static const String locationServiceOffBody =
      'Location is switched off for the whole device. Turn it on in the '
      'location settings, or type the coordinates yourself.';
  static const String locationDeniedTitle = 'Permission declined';
  static const String locationDeniedBody =
      'The app cannot read your position without it. Try again and allow the '
      'request, or type the coordinates yourself.';
  static const String locationNoFixTitle = 'No location yet';
  static const String locationNoFixBody =
      'No position came back in time. Try again, or type the coordinates '
      'yourself.';
  static const String locationUnsupportedTitle = 'Location unavailable';
  static const String locationUnsupportedBody =
      'This device cannot provide a position. Type the latitude and longitude '
      'instead.';
  static const String openAppSettings = 'Open app settings';
  static const String openLocationSettings = 'Open location settings';
  static const String tryAgain = 'Try again';
  static const String cancel = 'Cancel';
  static const String close = 'Close';
}
