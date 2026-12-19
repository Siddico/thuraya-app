import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'core/sky_strings.dart';
import 'core/theme/sky_colors.dart';
import 'core/theme/sky_theme.dart';
import 'data/models/thuraya_content.dart';
import 'data/repositories/thuraya_repository.dart';
import 'features/shell/view/home_shell.dart';
import 'features/simulator/model/device_location.dart';
import 'features/simulator/viewmodel/simulator_viewmodel.dart';

/// Root widget. Owns the repository and the appearance the app opens in.
class ThurayaApp extends StatelessWidget {
  const ThurayaApp({
    super.key,
    this.repository = const ThurayaRepository(),
    this.clockStart,
    this.frozenClock = false,
    this.themeMode = ThemeMode.light,
  });

  final ThurayaRepository repository;

  /// Fixes the simulator clock; used by tests so goldens are deterministic.
  final DateTime? clockStart;

  /// Holds the simulated sky at [clockStart] while the mount still slews.
  /// Golden tests use it to compare a settled pointing state with the site
  /// captured at the same instant.
  final bool frozenClock;

  /// The appearance the app opens in. The site has no appearance toggle, so
  /// the app opens light; tests pass [ThemeMode.dark] to cover the dark theme.
  final ThemeMode themeMode;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: SkyStrings.appTitle,
      // The content is English only: keep the layout LTR even when the phone
      // is set to Arabic, and keep the system text scale.
      locale: const Locale('en'),
      debugShowCheckedModeBanner: false,
      theme: SkyTheme.light(),
      darkTheme: SkyTheme.dark(),
      themeMode: themeMode,
      home: _ContentGate(
        repository: repository,
        clockStart: clockStart,
        frozenClock: frozenClock,
      ),
    );
  }
}

/// Loads the bundled content once, then provides the simulator view model.
class _ContentGate extends StatefulWidget {
  const _ContentGate({
    required this.repository,
    this.clockStart,
    this.frozenClock = false,
  });

  final ThurayaRepository repository;
  final DateTime? clockStart;
  final bool frozenClock;

  @override
  State<_ContentGate> createState() => _ContentGateState();
}

class _ContentGateState extends State<_ContentGate> {
  late final Future<ThurayaContent> _content = widget.repository.loadContent();

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<ThurayaContent>(
      future: _content,
      builder: (BuildContext context, AsyncSnapshot<ThurayaContent> snapshot) {
        final ThurayaContent? content = snapshot.data;
        if (content == null) {
          return ColoredBox(
            color: context.sky.bg,
            child: const SizedBox.expand(),
          );
        }
        return ChangeNotifierProvider<SimulatorViewModel>(
          create: (_) => SimulatorViewModel(
            objects: content.skyObjects,
            locationResolver: DeviceLocation.resolve,
            clockStart: widget.clockStart,
            frozenClock: widget.frozenClock,
          ),
          child: const HomeShell(),
        );
      },
    );
  }
}
