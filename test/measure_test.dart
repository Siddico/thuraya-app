@Tags(<String>['golden'])
library;

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:thuraya_app/app.dart';
import 'package:thuraya_app/core/sky_strings.dart';
import 'package:thuraya_app/features/shell/view/home_shell.dart';
import 'package:thuraya_app/features/simulator/view/simulator_view.dart';
import 'package:thuraya_app/features/simulator/viewmodel/simulator_viewmodel.dart';
import 'package:thuraya_app/features/simulator/view/widgets/stage_view.dart';
import 'package:thuraya_app/features/simulator/view/widgets/sim_controls.dart';
import 'package:thuraya_app/widgets/object_chip.dart';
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

String r(Rect rect) =>
    'x=${rect.left.toStringAsFixed(2)} y=${rect.top.toStringAsFixed(2)} '
    'w=${rect.width.toStringAsFixed(2)} h=${rect.height.toStringAsFixed(2)} '
    'bottom=${rect.bottom.toStringAsFixed(2)}';

void main() {
  setUpAll(_loadFonts);

  testWidgets('measure 360x800', (WidgetTester tester) async {
    tester.view.devicePixelRatio = 1.6;
    tester.view.physicalSize = const Size(576, 1280);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ThurayaApp(clockStart: DateTime.utc(2026, 12, 18, 20)),
    );
    for (int i = 0; i < 40 && find.byType(HomeShell).evaluate().isEmpty; i++) {
      await tester.pump(const Duration(milliseconds: 20));
    }
    await tester.runAsync(() async {
      for (final Element e in find.byType(Image).evaluate()) {
        await precacheImage((e.widget as Image).image, e);
      }
    });
    await tester.pump(const Duration(milliseconds: 50));

    final List<String> out = <String>[];
    out.add('title  ${r(tester.getRect(find.text(SkyStrings.appTitle)))}');
    out.add(
      'desc   ${r(tester.getRect(find.text(SkyStrings.appDescription)))}',
    );
    out.add('stage  ${r(tester.getRect(find.byType(StageView)))}');
    out.add('hint   ${r(tester.getRect(find.text(SkyStrings.simulatorHint)))}');
    final Finder chips = find.byType(ObjectChip);
    for (int i = 0; i < chips.evaluate().length; i++) {
      out.add('chip$i ${r(tester.getRect(chips.at(i)))}');
    }
    out.add('ctl    ${r(tester.getRect(find.byType(SimControls)))}');
    for (final Element e
        in find
            .descendant(
              of: find.byType(SimControls),
              matching: find.byWidgetPredicate(
                (Widget w) => w is Text || w is SkyChip || w is SelectableText,
              ),
            )
            .evaluate()) {
      final RenderBox box = e.renderObject! as RenderBox;
      final Offset o = box.localToGlobal(Offset.zero);
      out.add(
        '  ctl-child ${e.widget.runtimeType} '
        '${e.widget is Text ? (e.widget as Text).data : ''} '
        'y=${o.dy.toStringAsFixed(2)} h=${box.size.height.toStringAsFixed(2)}',
      );
    }
    final SimulatorViewModel vm = Provider.of<SimulatorViewModel>(
      tester.element(find.byType(SimulatorView)),
      listen: false,
    );
    out.add('status ${r(tester.getRect(find.text(vm.status)))}');
    // ignore: avoid_print
    print('\nMEASURE_BEGIN\n${out.join('\n')}\nMEASURE_END');
    await tester.pumpWidget(const SizedBox());
    await tester.pump();
  });
}
