import 'package:flutter/scheduler.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/sky_strings.dart';
import '../../../core/theme/sky_colors.dart';
import '../../../core/theme/sky_highlight.dart';
import '../../../core/theme/sky_layout.dart';
import '../../../core/theme/sky_typography.dart';
import '../../../widgets/highlight_text.dart';
import '../../../widgets/object_chip.dart';
import '../../../widgets/page_scroll_view.dart';
import '../model/device_location.dart';
import '../model/sensor_pointing.dart';
import '../viewmodel/simulator_viewmodel.dart';
import 'widgets/location_dialog.dart';
import 'widgets/pointing_card.dart';
import 'widgets/sim_controls.dart';
import 'widgets/stage_view.dart';

/// Simulator tab. Reads [SimulatorViewModel] and forwards gestures; all
/// pointing logic lives in the view model.
class SimulatorView extends StatefulWidget {
  const SimulatorView({super.key});

  @override
  State<SimulatorView> createState() => _SimulatorViewState();
}

class _SimulatorViewState extends State<SimulatorView>
    with SingleTickerProviderStateMixin {
  late final Ticker _ticker;
  late final SensorPointing _sensors;
  Duration _previous = Duration.zero;

  @override
  void initState() {
    super.initState();
    _ticker = createTicker(_onTick)..start();
    // The phone's own compass. It runs next to the simulator, never instead of
    // it: a phone without these sensors just shows one muted line.
    _sensors = SensorPointing(locationFallback: DeviceLocation.lastKnown)
      ..start();
  }

  void _onTick(Duration elapsed) {
    final double delta =
        (elapsed - _previous).inMicroseconds / Duration.microsecondsPerSecond;
    _previous = elapsed;
    if (delta <= 0) {
      return;
    }
    context.read<SimulatorViewModel>().advance(delta);
  }

  @override
  void dispose() {
    _sensors.dispose();
    _ticker.dispose();
    super.dispose();
  }

  /// Reads the position, and when there is none puts the reason and its one
  /// action in front of the user as a card in the app's own style.
  ///
  /// The card opens only from this tap, once per attempt: it never appears on
  /// its own, and closing it leaves the screen exactly as it was.
  Future<void> _useMyLocation(SimulatorViewModel viewModel) async {
    final LocationFailure? failure = await viewModel.useMyLocation();
    if (failure == null || !mounted) {
      return;
    }
    final bool? act = await showDialog<bool>(
      context: context,
      barrierColor: context.sky.ink.withValues(alpha: 0.32),
      builder: (BuildContext context) => LocationDialog.forFailure(
        failure,
        onAction: () => Navigator.of(context).pop(true),
      ),
    );
    if (act != true || !mounted) {
      return;
    }
    switch (failure) {
      case LocationFailure.deniedForever:
        await DeviceLocation.openAppSettings();
      case LocationFailure.serviceDisabled:
        await DeviceLocation.openLocationSettings();
      case LocationFailure.denied:
      case LocationFailure.noFix:
        await _useMyLocation(viewModel);
      case LocationFailure.unsupported:
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    final SimulatorViewModel viewModel = context.watch<SimulatorViewModel>();
    // The declination follows the position the simulator is using.
    _sensors.setLocation(viewModel.latitude, viewModel.longitude);
    final SkyColors sky = context.sky;

    return PageScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          StageView(
            azimuth: viewModel.azimuth,
            altitude: viewModel.altitude,
            targetShortName: viewModel.targetShortName,
            targetLabel: viewModel.target?.name.toUpperCase() ??
                SkyStrings.targetNone,
            connected: viewModel.connected,
            slewing: viewModel.slewing,
            onConnect: viewModel.toggleConnection,
            onGo: viewModel.go,
            onShowcase: viewModel.startShowcase,
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(2, 8, 2, 14),
            child: Text(
              SkyStrings.simulatorHint,
              style: SkyTypography.sans(
                fontSize: SkyLayout.hintFontSize,
                height: SkyTypography.bodyHeight,
                color: sky.mute,
              ),
            ),
          ),
          ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: SkyLayout.controlBarMaxWidth,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: <Widget>[
                    for (int i = 0; i < viewModel.objects.length; i++)
                      ObjectChip(
                        name: viewModel.objects[i].name,
                        altitudeLabel: viewModel.objectAltitudes[i] > 0
                            ? '${viewModel.objectAltitudes[i].round()}°'
                            : SkyStrings.belowHorizonShort,
                        selected: i == viewModel.selectedIndex,
                        enabled: viewModel.objectAltitudes[i] > 0,
                        onTap: () => viewModel.selectObject(i),
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                SimControls(
                  connected: viewModel.connected,
                  canGo: viewModel.canGo,
                  keepTracking: viewModel.keepTracking,
                  clockSpeed: viewModel.clockSpeed,
                  latitude: viewModel.latitude,
                  longitude: viewModel.longitude,
                  onToggleConnection: viewModel.toggleConnection,
                  onGo: viewModel.go,
                  onKeepTrackingChanged: viewModel.setKeepTracking,
                  onClockSpeedChanged: viewModel.setClockSpeed,
                  onLatitudeChanged: viewModel.setLatitude,
                  onLongitudeChanged: viewModel.setLongitude,
                  onUseMyLocation: () => _useMyLocation(viewModel),
                ),
                const SizedBox(height: 8),
                // `.status` on the site: the pointing status, plain left
                // aligned 14px text with no frame. Location problems are not
                // reported here; they open as a card over the page. The
                // client asked for this line to carry the highlighter stroke
                // from their marked page.
                ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 20),
                  child: HighlightText(
                    text: viewModel.status,
                    color: SkyHighlight.status,
                    enabled:
                        Theme.of(context).brightness == Brightness.light,
                    style: SkyTypography.sans(
                      fontSize: SkyLayout.statusFontSize,
                      height: SkyTypography.bodyHeight,
                      color: viewModel.statusOk ? sky.ok : sky.mute,
                      fontWeight:
                          viewModel.statusOk ? FontWeight.w600 : FontWeight.w400,
                    ),
                  ),
                ),
                PointingCard(
                  sensors: _sensors,
                  targets: <PointingTarget>[
                    for (int i = 0; i < viewModel.objects.length; i++)
                      PointingTarget(
                        name: viewModel.objects[i].name,
                        altitude: viewModel.objectAltitudes[i],
                        azimuth: viewModel.objectAzimuths[i],
                      ),
                  ],
                ),
                Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(
                      maxWidth: SkyLayout.noteMaxWidth,
                    ),
                    child: Padding(
                      padding: const EdgeInsets.only(top: 14),
                      // `.note` on the site: a 330px block centred on the
                      // page, with the text itself reading from the left.
                      child: Text(
                        SkyStrings.simulatorNote,
                        style: SkyTypography.sans(
                          fontSize: SkyLayout.noteFontSize,
                          height: SkyTypography.bodyHeight,
                          color: sky.mute,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
