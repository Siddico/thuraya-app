import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../../core/sky_strings.dart';
import '../../../../core/theme/sky_colors.dart';
import '../../../../core/theme/sky_layout.dart';
import '../../../../core/theme/sky_typography.dart';

/// The interactive stage of the simulator.
///
/// The original page renders one SVG whose viewBox is 1400x614 and whose
/// artwork is a hand-drawn raster sketch with three animated overlays: the
/// tube image rotates about (274, 228), the azimuth dot travels on an ellipse
/// around (278, 330) and the phone overlays sit at fixed coordinates. Every
/// coordinate, size and transform below is copied from that SVG, so the
/// drawing matches the site pixel for pixel once it has settled.
///
/// The only thing added is an entrance: when the tab opens the sketch fades up,
/// the tripod rises into place and the tube swings down onto it. The animation
/// ends on the exact resting pose, so it changes how the stage arrives, never
/// what it shows or what the simulator does.
class StageView extends StatefulWidget {
  const StageView({
    super.key,
    required this.azimuth,
    required this.altitude,
    required this.targetShortName,
    required this.targetLabel,
    required this.connected,
    required this.slewing,
    required this.onConnect,
    required this.onGo,
    required this.onShowcase,
  });

  static const double _width = SkyLayout.stageWidth;
  static const double _height = SkyLayout.stageHeight;
  static const double _tubePivotX = 274;
  static const double _tubePivotY = 228;
  static const double _tubeRestAngle = 46;
  static const double _dotCenterX = 278;
  static const double _dotCenterY = 330;
  static const double _dotRadiusX = 46;
  static const double _dotRadiusY = 8;
  static const double _bluetoothX = 885;
  static const double _bluetoothY = 362;
  static const double _goX = 1045;
  static const double _goY = 298;

  /// `OBJ[0].n.split(' ')[0].toUpperCase()`: the one patch the artwork bakes in.
  static const String _bakedInPatchTarget = 'SATURN';

  /// How long the entrance takes, and when each part of it lands.
  static const Duration entranceDuration = Duration(milliseconds: 900);
  static const double _paperStart = 0.00;
  static const double _paperEnd = 0.55;
  static const double _baseStart = 0.06;
  static const double _baseEnd = 0.58;
  static const double _tubeStart = 0.12;
  static const double _tubeEnd = 0.72;
  static const double _uiStart = 0.45;
  static const double _uiEnd = 1.00;

  final double azimuth;
  final double altitude;
  final String targetShortName;
  final String targetLabel;
  final bool connected;
  final bool slewing;
  final VoidCallback onConnect;
  final VoidCallback onGo;

  /// Runs the two-axis show: a double tap on the drawing.
  final VoidCallback onShowcase;

  @override
  State<StageView> createState() => _StageViewState();
}

class _StageViewState extends State<StageView>
    with SingleTickerProviderStateMixin {
  late final AnimationController _entrance = AnimationController(
    vsync: this,
    duration: StageView.entranceDuration,
  )..forward();
  bool _motionChecked = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_motionChecked) {
      return;
    }
    _motionChecked = true;
    // With "remove animations" turned on the stage simply opens settled.
    if (MediaQuery.maybeDisableAnimationsOf(context) ?? false) {
      _entrance.value = 1;
    }
  }

  @override
  void dispose() {
    _entrance.dispose();
    super.dispose();
  }

  static double _beat(double t, double start, double end, Curve curve) {
    if (t >= end) {
      return 1;
    }
    if (t <= start) {
      return 0;
    }
    return curve.transform((t - start) / (end - start));
  }

  @override
  Widget build(BuildContext context) {
    final SkyColors sky = context.sky;
    return AnimatedBuilder(
      animation: _entrance,
      builder: (BuildContext context, Widget? child) {
        final double t = _entrance.value;
        final double paper = _beat(
          t,
          StageView._paperStart,
          StageView._paperEnd,
          Curves.easeOutCubic,
        );
        final double base = _beat(
          t,
          StageView._baseStart,
          StageView._baseEnd,
          Curves.easeOutCubic,
        );
        final double tube = _beat(
          t,
          StageView._tubeStart,
          StageView._tubeEnd,
          Curves.easeOutBack,
        );
        final double ui = _beat(
          t,
          StageView._uiStart,
          StageView._uiEnd,
          Curves.easeOutCubic,
        );
        return _buildStage(sky, paper, base, tube, ui);
      },
    );
  }

  Widget _buildStage(
    SkyColors sky,
    double paper,
    double base,
    double tube,
    double ui,
  ) {
    final double radians = widget.azimuth * math.pi / 180;
    final double dotX =
        StageView._dotCenterX + StageView._dotRadiusX * math.sin(radians);
    final double dotY =
        StageView._dotCenterY - StageView._dotRadiusY * math.cos(radians);
    // The entrance swings the tube in from above and settles it exactly on the
    // angle the pointing maths asks for, so a slew that starts mid-entrance
    // still lands on the right pose.
    final double tubeAngle =
        (StageView._tubeRestAngle - widget.altitude) * math.pi / 180 +
        (1 - tube) * -10 * math.pi / 180;
    // easeOutBack overshoots by design; the transforms want the overshoot, the
    // opacities do not.
    final double paperFade = paper.clamp(0.0, 1.0);
    final double baseFade = base.clamp(0.0, 1.0);
    final double tubeFade = tube.clamp(0.0, 1.0);
    final double uiFade = ui.clamp(0.0, 1.0);
    final double tubeDrop = (1 - tube) * -18;
    final double baseRise = (1 - base) * 16;

    // `.stagebox` is border-box: the 1px frame sits inside the column and the
    // drawing fills the content box, so the SVG gets the full column width.
    return Semantics(
      container: true,
      label: SkyStrings.stageLabel,
      child: Container(
        decoration: BoxDecoration(
          border: Border.all(color: sky.line),
          borderRadius: BorderRadius.circular(SkyLayout.stageRadius),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(SkyLayout.stageRadius - 1),
          child: ColoredBox(
            color: sky.stage,
            child: AspectRatio(
              aspectRatio: StageView._width / StageView._height,
              child: FittedBox(
                fit: BoxFit.contain,
                child: SizedBox(
                  width: StageView._width,
                  height: StageView._height,
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: <Widget>[
                      Positioned.fill(
                        child: Opacity(
                          opacity: paperFade,
                          child: Transform.scale(
                            scale: 1 + (1 - paper) * 0.012,
                            child: Image.asset(
                              'assets/stage/bg.jpeg',
                              fit: BoxFit.fill,
                              filterQuality: FilterQuality.medium,
                            ),
                          ),
                        ),
                      ),
                      Positioned.fill(
                        child: Opacity(
                          opacity: tubeFade,
                          child: Transform.translate(
                            offset: Offset(0, tubeDrop),
                            child: Transform(
                              transform: Matrix4.identity()
                                ..translateByDouble(
                                  StageView._tubePivotX,
                                  StageView._tubePivotY,
                                  0,
                                  1,
                                )
                                ..rotateZ(tubeAngle)
                                ..translateByDouble(
                                  -StageView._tubePivotX,
                                  -StageView._tubePivotY,
                                  0,
                                  1,
                                ),
                              child: Stack(
                                clipBehavior: Clip.none,
                                children: <Widget>[
                                  Positioned(
                                    left: 165,
                                    top: 125,
                                    width: 215,
                                    height: 200,
                                    child: Image.asset(
                                      'assets/stage/tube.png',
                                      filterQuality: FilterQuality.medium,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                      Positioned(
                        left: 250,
                        top: 205 + baseRise,
                        width: 102,
                        height: 135,
                        child: Opacity(
                          opacity: baseFade,
                          child: Image.asset(
                            'assets/stage/base.png',
                            filterQuality: FilterQuality.medium,
                          ),
                        ),
                      ),
                      _azimuthDot(sky, dotX, dotY, uiFade),
                      // The drawing answers a double tap with the two-axis
                      // show. It sits over the artwork but under the two drawn
                      // buttons, so those still answer a single tap at once.
                      Positioned.fill(
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onDoubleTap: widget.onShowcase,
                        ),
                      ),
                      _bluetooth(sky, uiFade),
                      _goButton(sky, uiFade),
                      _readouts(sky, uiFade),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _azimuthDot(SkyColors sky, double dotX, double dotY, double opacity) {
    return Positioned(
      left: dotX - 5,
      top: dotY - 5,
      child: Opacity(
        opacity: opacity,
        alwaysIncludeSemantics: true,
        child: Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(
            color: sky.ind,
            shape: BoxShape.circle,
            border: Border.all(color: Colors.white, width: 1.5),
          ),
        ),
      ),
    );
  }

  Widget _bluetooth(SkyColors sky, double opacity) {
    return Positioned(
      left: StageView._bluetoothX - 24,
      top: StageView._bluetoothY - 24,
      child: Opacity(
        opacity: opacity,
        alwaysIncludeSemantics: true,
        child: Semantics(
          button: true,
          label: SkyStrings.bluetoothToggle,
          child: GestureDetector(
            onTap: widget.onConnect,
            behavior: HitTestBehavior.opaque,
            child: MouseRegion(
              cursor: SystemMouseCursors.click,
              child: SizedBox(
                width: 48,
                height: 48,
                child: Center(
                  child: Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: sky.ind.withValues(
                        alpha: widget.connected ? 0.55 : 0,
                      ),
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _goButton(SkyColors sky, double opacity) {
    // The base sketch already has the "GO ON SATURN" patch drawn into it, so
    // the site hides the live patch for Saturn and shows it for everything
    // else; drawing it on Saturn would print the name twice.
    final bool showPatch =
        widget.targetShortName.isNotEmpty &&
        widget.targetShortName != StageView._bakedInPatchTarget;
    final double patchFontSize = showPatch
        ? math.min(14, 70 / widget.targetShortName.length)
        : 13;
    return Positioned(
      left: StageView._goX - 30,
      top: StageView._goY - 30,
      child: Opacity(
        opacity: opacity,
        alwaysIncludeSemantics: true,
        child: Semantics(
          button: true,
          label: SkyStrings.goToSelected,
          child: GestureDetector(
            onTap: widget.onGo,
            behavior: HitTestBehavior.opaque,
            child: MouseRegion(
              cursor: SystemMouseCursors.click,
              child: SizedBox(
                width: 60,
                height: 60,
                child: Stack(
                  alignment: Alignment.center,
                  children: <Widget>[
                    if (showPatch)
                      Container(
                        width: 52,
                        height: 52,
                        decoration: const BoxDecoration(
                          color: Color(0xFFF6F6F6),
                          shape: BoxShape.circle,
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: <Widget>[
                            Text(
                              SkyStrings.goOn,
                              style: SkyTypography.hand(
                                fontSize: 11,
                                color: const Color(0xFF999999),
                                height: 1,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              widget.targetShortName,
                              style: SkyTypography.hand(
                                fontSize: patchFontSize,
                                color: const Color(0xFF111111),
                                height: 1,
                              ),
                            ),
                          ],
                        ),
                      ),
                    Container(
                      width: 60,
                      height: 60,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: widget.slewing ? sky.ind : Colors.transparent,
                          width: 3,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _readouts(SkyColors sky, double opacity) {
    final TextStyle style = SkyTypography.hand(
      fontSize: 20,
      height: 1.3,
      color: sky.ind,
    );
    return Positioned(
      left: 28,
      top: 99,
      child: Opacity(
        opacity: opacity,
        alwaysIncludeSemantics: true,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Text(
              '${SkyStrings.readoutAzimuth} ${widget.azimuth.toStringAsFixed(1)}°',
              style: style,
            ),
            Text(
              '${SkyStrings.readoutAltitude} ${widget.altitude.toStringAsFixed(1)}°',
              style: style,
            ),
            Text(
              '${SkyStrings.readoutTarget} ${widget.targetLabel}',
              style: style,
            ),
          ],
        ),
      ),
    );
  }
}
