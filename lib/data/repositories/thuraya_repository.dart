import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;

import '../models/sky_object.dart';
import '../models/thuraya_content.dart';

/// Reads the bundled content assets.
///
/// Swapping these JSON files for a remote API later only means replacing this
/// class; nothing above it knows where the data comes from.
class ThurayaRepository {
  const ThurayaRepository();

  static const String _skyObjectsAsset = 'assets/data/sky_objects.json';

  Future<ThurayaContent> loadContent() async {
    final String raw = await rootBundle.loadString(_skyObjectsAsset);
    final Map<String, dynamic> objects = jsonDecode(raw) as Map<String, dynamic>;

    return ThurayaContent(
      skyObjects: (objects['objects'] as List<dynamic>)
          .map((dynamic e) => SkyObject.fromJson(e as Map<String, dynamic>))
          .toList(growable: false),
    );
  }
}
