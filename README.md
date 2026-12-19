# Thuraya

A native Flutter companion app for **Thuraya** (ثريا), the smart motorized
alt-azimuth telescope: a two-axis mount on a tripod, driven by two geared
stepper motors and an ESP32. The app reproduces the Thuraya project site
(<https://thurayasimulatur.vercel.app/>) as native Flutter widgets and keeps the
interactive pointing simulator working.

Thuraya is the Arabic name for the Pleiades, the star cluster the icon shows.
The name is Thuraya everywhere: the launcher, the header, the Dart package
(`thuraya_app`) and the Android application id (`com.thuraya.app`).

| | |
| --- | --- |
| ![Icon](docs/brand/icon-source.png) | ![Launcher icons](docs/brand/launcher-icons.png) |

| Phone | Desktop |
| --- | --- |
| ![Simulator](docs/screenshots/simulator-phone.png) | ![Simulator on a desktop window](docs/screenshots/simulator-desktop.png) |

## What it does

The app opens straight onto the simulator: connect to the mount, pick a target,
tap Go and watch the tube slew and track. The maths is the real pointing maths:
Keplerian elements for the planets, the Moon's own low-precision lunar theory
with the parallax of the observer folded in, local sidereal time, hour angle and
the altitude/azimuth conversion, advanced on a frame ticker with a selectable
clock speed (real time, ×60, ×600).

Double-tapping the drawing runs the two-axis show: the mount pans to the
selected object and then through the next two that are up, on the same pointing
loop the Go button uses, and settles tracking the last one.

The app opens light, like the site, and does not follow the system appearance.

## Brand

The icon is the delivered photograph of the Pleiades over a mountain ridge,
`docs/brand/icon-source.png` (1226x1226), kept exactly as delivered. Every
launcher icon is a LANCZOS downscale of that one file and nothing else: no
brightness, no saturation, no crop.

* **Adaptive icon.** The photograph is the background layer, so the launcher's
  mask crops it edge to edge; there is no foreground layer, which would shrink
  it into the safe zone and leave a margin.
* **Name.** Display name Thuraya / ثريا. Android label `Thuraya`, header title
  from `SkyStrings.appTitle`, package id and repo unchanged.
* **Opening.** The app opens straight onto the simulator: no film, no splash
  animation, no cross-fade. The Android window is the app's own light
  background in both `values` and `values-night`, so there is no flash of
  another colour before the first frame.
* **Hero.** The simulator stage keeps the site's artwork and coordinates; the
  only change is an entrance that draws it in and settles the tube, ending on
  the exact resting pose so pointing behaviour and readouts are untouched.

* **Phone compass.** A card under the status line reads the phone's own
  accelerometer and magnetometer: where the phone is aimed (azimuth from true
  north and altitude) and the closest catalog object, within 5°. The azimuth is
  corrected to true north with the WMM 2025 declination for the simulator's
  coordinates, or for the last known device position while the coordinates are
  still the 45/0 default. A phone without these sensors says so in one line and
  the simulator is untouched.

Proof images live in `docs/brand/`.

## Project structure

```
lib/
├── main.dart                     # entry point
├── app.dart                      # MaterialApp, providers, content gate
├── core/
│   ├── sky_strings.dart          # every user-visible string
│   └── theme/
│       ├── sky_colors.dart       # the seven CSS variables, light + dark
│       ├── sky_theme.dart        # ThemeData built from the palette
│       ├── sky_layout.dart       # spacing, radii and breakpoints from the CSS
│       └── sky_typography.dart   # Patrick Hand / IBM Plex Sans / IBM Plex Mono
├── data/
│   ├── models/                   # SkyObject, ThurayaContent
│   └── repositories/
│       └── thuraya_repository.dart# reads the bundled JSON, one seam for a future API
├── features/
│   ├── shell/                    # the page frame: header + simulator
│   └── simulator/
│       ├── model/                # pure maths: astronomy, pointing, WMM declination,
│       │                         # plus device_location and sensor_pointing (plugins)
│       ├── viewmodel/            # SimulatorViewModel (all simulator state)
│       └── view/                 # SimulatorView, StageView, SimControls
└── widgets/                      # shared, reusable widgets
assets/
├── data/                         # sky_objects.json
├── stage/                        # the three drawings of the telescope stage
└── google_fonts/                 # bundled typefaces (no network at runtime)
```

## Architecture

**MVVM with `provider`.** The screen has a view model that owns its state and
logic; the views only read from it and forward gestures.

* **Model** — immutable data classes plus `ThurayaRepository`, which reads
  `assets/data/*.json`. Swapping the repository for an HTTP client is the only
  change needed to load the content from a server later.
* **ViewModel** — `SimulatorViewModel`: connection, target, pointing loop,
  coordinates, the status line and the next step after a location attempt.
* **View** — `HomeShell` (the page frame) and the simulator's widgets. No logic
  in the widgets.

`provider` was chosen over Riverpod because the graph is small and linear: the
content gate loads the bundled content once and creates the simulator view model
from it; there are no global singletons. `SimulatorViewModel` takes its location
resolver as a constructor argument, so the pointing loop is testable without a
device.

## Design decisions

**Native, not a WebView.** The site is a single static page. Wrapping it would
have shipped a browser in an app frame; the brief was the opposite — no address
bar, no browser chrome, instant start, offline. Every screen here is a widget
tree, and the content is bundled, so the app opens with no network at all.

**The telescope stage is the original artwork.** The site draws the stage as one
SVG whose viewBox is 1400×614: a hand-drawn sketch plus three animated overlays.
`assets/stage/` holds those exact three drawings, and `StageView` reproduces the
overlays at the coordinates the SVG uses — the tube rotates about (274, 228),
the azimuth dot travels on the ellipse around (278, 330), the phone overlays sit
at (885, 362) and (1045, 298), and the readouts sit at x = 28. Nothing was
redrawn by hand, so the drawing matches the site pixel for pixel at any width.

**Colours, type and spacing come from the CSS, not from estimates.**
`SkyColors` holds `--bg`, `--paper`, `--ink`, `--mute`, `--ind`, `--line` and
`--ok` for both themes; `SkyLayout` holds the page width, gutters, radii and the
media-query breakpoints; `SkyTypography` holds the families and the sizes the
stylesheet uses (`clamp(30px, 5vw, 46px)` for the title, 15px/1.55 for body
text, 26px for `h2`).

**Fonts are bundled.** Patrick Hand, IBM Plex Sans (400/500/600) and IBM Plex
Mono live in `google_fonts/` and are declared both as assets for `google_fonts`
and as families in `pubspec.yaml` (so `flutter_svg` can resolve the family used
by the diagram). Nothing is fetched at runtime.

**Content is data, not code.** The sky-object list is a JSON asset parsed into
typed models, so the copy can be updated without touching a widget.

**The status line and the note follow the site's own rules.** `.status` is plain
text — left aligned, 14px, mute, no frame — and `.note` is a 330px block centred
on the page whose text reads from the left.

## Responsive behaviour

| Width | Behaviour |
| --- | --- |
| `< 600` | single column; the control row wraps; the stage fills the width |
| `> 900` | the page is centred at the site's 1100px measure; the title reaches its 46px cap |

The header, the stage and every control keep the site's measurements at all
widths, and the page scrolls as one document with the header included.

## Build

Requirements: Flutter 3.50+ (Dart 3.14), JDK 17, Android SDK with platform 34+.

```bash
flutter pub get
flutter analyze          # no issues
flutter test             # every test, goldens included
flutter test --exclude-tags golden   # what CI runs
flutter build apk --release --split-per-abi --tree-shake-icons
```

The APKs are written to `build/app/outputs/flutter-apk/app-<abi>-release.apk`.
`--split-per-abi` emits one APK per architecture instead of a universal one, and
`--tree-shake-icons` replaces the 1.6 MB Material icon font with a subset that
only holds the four icons the app uses.

### APK builds

CI (`.github/workflows/android.yml`) builds four APKs on every push to `main`
and on every pull request, and uploads them as one artifact named
`thuraya-apk`:

| File | ABIs inside | Installs on |
| --- | --- | --- |
| `app-arm64-v8a-release.apk` | arm64-v8a | nearly every phone from 2017 on |
| `app-armeabi-v7a-release.apk` | armeabi-v7a | older 32-bit ARM phones |
| `app-x86_64-release.apk` | x86_64 | emulators and x86 tablets |
| `thuraya-universal-release.apk` | all three | any device, when you are not sure which file to pick |

The universal APK comes from the same command without `--split-per-abi`, so it
carries all three native libraries and is the largest of the four. To build it
locally:

```bash
flutter build apk --release --tree-shake-icons
```

All four are signed with the debug key (see above); add a keystore before
publishing anywhere.

### Next step

Over-the-air Dart updates are not wired up yet. The next step is
[Shorebird](https://shorebird.dev): `shorebird init`, then
`shorebird release android --artifact apk` for the build people install, and
`shorebird patch android` for later Dart-only changes.

### Tests

`test/behavior_test.dart` drives the app the way a person would:

1. the app opens on the simulator under its own title;
2. the Connect chip toggles the connection;
3. picking a target selects it, enables Go, and an object under the horizon
   cannot be selected;
4. Go starts a slew, moves the readings, and settles into tracking;
5. the clock selector changes the simulated time rate (×600 measured against
   real time);
6. the app opens light whatever the system appearance is.

`test/location_test.dart` runs the location path end to end against a stand-in
platform. The stored position is used before any wait for a fix; otherwise a
fresh fix is asked for with an 8-second limit. Each failure — permission off for
good, location switched off, permission declined, no fix in time — opens a card
in the app's own style over the page, with the one action that moves the user on:
open the app settings, open the location settings, or try again. Cancel closes
it and changes nothing, and the card never opens on its own.

`test/moon_test.dart` holds the Moon to an independent ephemeris (PyEphem's
libastro) at four dates and four places, and to the parallax the note promises.

`test/edge_cases_test.dart` covers scrolling, rapid taps, rotation, backgrounding
and the pointing maths; `test/behavior_test.dart` also drives the double-tap
show to its settling position; `test/resilience_test.dart` renders every size at
1×, 1.3× and 2× text scale.

The golden renders in `test/goldens/` are tagged `golden` and kept out of CI
because pixel output differs per renderer: `test/widget_test.dart` renders the
page at 390x844, 834x1112 and 1280x800, and `test/golden_sim_test.dart` renders
the simulator at ten sizes in light and dark. `test/docs_shots_test.dart`
regenerates the README screenshots.

### Size

The bundled Flutter assets come to about 290 KB: the bundled typefaces
(212 KB), the three stage drawings (68 KB) and the sky-object list (8 KB). The
Material icon font adds 1.6 MB before `--tree-shake-icons` cuts it down to the
handful of icons the app actually draws.

Android configuration: `applicationId com.thuraya.app`, `minSdk 24`,
`targetSdk 34`, `INTERNET` plus coarse/fine location (the "Use my location"
chip), and no video or media permission. The release build is signed with the debug key — add a keystore before
publishing.

## Limitations

* The Bluetooth link is not implemented: the simulator runs the pointing maths
  locally, exactly like the site does. The ESP32 side is not part of this app.
* There is no appearance toggle: the app opens light, like the site.
* No iOS folder: this build targets Android.
