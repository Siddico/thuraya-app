import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:thuraya_app/core/sky_strings.dart';

/// The identity: the name, and the icon the app ships.
///
/// The icon is the delivered photograph, downscaled with LANCZOS and nothing
/// else: no brightness, no saturation, no crop. Every launcher icon is the same
/// file at its own density, and the adaptive icon uses it as a full-bleed
/// background so the launcher's mask crops it edge to edge.
void main() {
  test('the app is called Thuraya, and the title is the name alone', () {
    expect(SkyStrings.brandName, 'Thuraya');
    expect(SkyStrings.appTitle, 'Thuraya');
  });

  test('the delivered icon source is kept untouched', () {
    final File file = File('docs/brand/icon-source.png');
    expect(file.existsSync(), isTrue);
    final List<int> bytes = file.readAsBytesSync();
    expect(bytes.length, 1136615);
    expect(bytes.sublist(1, 4), <int>[0x50, 0x4E, 0x47]);
  });

  /// Width and height straight out of the PNG header.
  (int, int) pngSize(File file) {
    final ByteData data = ByteData.sublistView(file.readAsBytesSync());
    return (data.getUint32(16), data.getUint32(20));
  }

  test('every launcher icon is the photograph at its own density', () {
    const Map<String, int> legacy = <String, int>{
      'mdpi': 48,
      'hdpi': 72,
      'xhdpi': 96,
      'xxhdpi': 144,
      'xxxhdpi': 192,
    };
    const Map<String, int> adaptive = <String, int>{
      'mdpi': 108,
      'hdpi': 162,
      'xhdpi': 216,
      'xxhdpi': 324,
      'xxxhdpi': 432,
    };
    const String res = 'android/app/src/main/res';
    for (final MapEntry<String, int> entry in legacy.entries) {
      final File icon = File('$res/mipmap-${entry.key}/ic_launcher.png');
      expect(icon.existsSync(), isTrue, reason: entry.key);
      expect(pngSize(icon), (entry.value, entry.value), reason: entry.key);
    }
    for (final MapEntry<String, int> entry in adaptive.entries) {
      final File layer = File(
        '$res/mipmap-${entry.key}/ic_launcher_background.png',
      );
      expect(layer.existsSync(), isTrue, reason: entry.key);
      expect(pngSize(layer), (entry.value, entry.value), reason: entry.key);
    }
  });

  test('the adaptive icon is the photograph as a full-bleed background', () {
    const String path =
        'android/app/src/main/res/mipmap-anydpi-v26/ic_launcher.xml';
    final String xml = File(path).readAsStringSync();
    expect(
      xml,
      contains('<background android:drawable="@mipmap/ic_launcher_background" />'),
    );
    // A foreground layer would shrink the photograph into the safe zone and
    // leave a margin around it.
    expect(xml, isNot(contains('<foreground')));
  });
}
