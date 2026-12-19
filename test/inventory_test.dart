@Tags(<String>['golden'])
library;

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:thuraya_app/app.dart';
import 'package:thuraya_app/features/shell/view/home_shell.dart';
import 'package:thuraya_app/widgets/compact_dropdown.dart';
import 'package:thuraya_app/widgets/compact_number_field.dart';
import 'package:thuraya_app/widgets/object_chip.dart';
import 'package:thuraya_app/widgets/sky_checkbox.dart';
import 'package:thuraya_app/widgets/sky_chip.dart';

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
  for (final MapEntry<String, List<String>> e in families.entries) {
    final FontLoader l = FontLoader(e.key);
    for (final String p in e.value) {
      l.addFont(rootBundle.load(p));
    }
    await l.load();
  }
}

String describe(Widget w) {
  if (w is SkyChip) return 'SkyChip("${w.label}")';
  if (w is ObjectChip) return 'ObjectChip("${w.name} ${w.altitudeLabel}")';
  if (w is SkyCheckbox) return 'SkyCheckbox(${w.value})';
  if (w is CompactDropdown) return 'CompactDropdown(${w.value})';
  if (w is CompactNumberField) return 'CompactNumberField(${w.value})';
  if (w is TextField) return 'TextField("${w.controller?.text}")';
  if (w is Checkbox) return 'Checkbox';
  return w.runtimeType.toString();
}

void main() {
  setUpAll(_loadFonts);

  testWidgets('inventory', (WidgetTester tester) async {
    tester.view.devicePixelRatio = 2;
    tester.view.physicalSize = const Size(780, 1688);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ThurayaApp(clockStart: DateTime.utc(2026, 12, 18, 20)),
    );
    for (int i = 0; i < 60 && find.byType(HomeShell).evaluate().isEmpty; i++) {
      await tester.pump(const Duration(milliseconds: 20));
    }
    await tester.pump(const Duration(milliseconds: 100));

    final List<String> rows = <String>[];
    final Finder tappables = find.byWidgetPredicate((Widget w) {
      if (w is GestureDetector) return w.onTap != null;
      if (w is InkWell) return true;
      if (w is TextField) return true;
      if (w is Checkbox) return true;
      if (w is DropdownButton<dynamic>) return true;
      return false;
    });
    for (final Element e in tappables.evaluate()) {
      final RenderBox b = e.renderObject! as RenderBox;
      if (!b.hasSize) continue;
      final Offset o = b.localToGlobal(Offset.zero);
      rows.add(
        '${describe(e.widget)} y=${o.dy.toStringAsFixed(1)} '
        'x=${o.dx.toStringAsFixed(1)} w=${b.size.width.toStringAsFixed(1)} '
        'h=${b.size.height.toStringAsFixed(1)}',
      );
    }
    // ignore: avoid_print
    print('\nINV simulator (${rows.length})\n${rows.join('\n')}');
    await tester.pumpWidget(const SizedBox());
    await tester.pump();
  });
}
