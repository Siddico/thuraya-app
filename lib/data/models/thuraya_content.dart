import 'package:flutter/foundation.dart';

import 'sky_object.dart';

/// Immutable snapshot of the bundled content, loaded once at start-up.
@immutable
class ThurayaContent {
  const ThurayaContent({required this.skyObjects});

  final List<SkyObject> skyObjects;
}
