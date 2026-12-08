# EduMate

EduMate is a Flutter learning companion with an animated mascot and optional
native, system-wide floating windows.

## Mascot animation

The Flutter mascot uses `MascotAnimationController` for the ten animation
states, speech, facing direction, and normalized movement. Tap within the
mascot's dashboard stage to move it to that point; call `moveTo(Offset(x, y))`
to animate toward a point programmatically. Coordinates are normalized to the
stage (`0.0` to `1.0`), and the controller updates position only while moving.

No Rive character file is included yet. `AnimatedCompanionCanvas` therefore
uses its lightweight CustomPainter placeholder. The Rive runtime is wired to a
state machine, but final character animation is **not complete or tested**
until the real `.riv` asset is added and validated.

To replace the placeholder:

1. Export the mascot to
   `assets/mascot/edumate_mascot.riv`, using the default artboard.
2. In that file, create a state machine named `MascotStateMachine` with number
   inputs `state`, `facing`, `positionX`, and `positionY`. Drive smooth
   transitions (around 150 ms) from the `state` input. Its values follow the
   `CharacterState` order in
   [character_state.dart](lib/features/character/models/character_state.dart):
   idle `0`, walking `1`, running `2`, thinking `3`, pointing-left `4`,
   pointing-right `5`, talking `6`, celebrating `7`, encouraging `8`, and
   sleeping `9`. `facing` is `-1` for left and `1` for right; position inputs
   are normalized from `0.0` to `1.0`.
3. Add `assets/mascot/` under the `flutter.assets` section in `pubspec.yaml`,
   and set `MascotRiveAssets.defaultAssetPath` in
   [rive_mascot_view.dart](lib/features/character/widgets/rive_mascot_view.dart)
   to `assets/mascot/edumate_mascot.riv`.
4. Run the Flutter tests, then verify every state and movement on a real
   Android device and Windows desktop. The native system-wide overlay renderers
   are separate from Flutter's Rive widget and are not Rive-backed yet.

## Global floating companion

### Android

- Enable the companion in **Assistant settings**. Android opens its
  **Display over other apps** permission page; the overlay starts only after
  the user grants that permission and returns to EduMate.
- A foreground service keeps the small, draggable `WindowManager` window
  available and displays a persistent notification with a hide action.
- Tap the mascot to expand its caption and controls. The overlay covers only
  its own small window bounds; touches elsewhere continue to reach the app
  underneath. Drag the mascot to reposition it. Its position is saved locally.
- Restore a hidden mascot by enabling it again in Assistant settings.
- Android may stop the service after a force-stop, permission revocation, or
  device-specific battery restrictions. Re-enable the companion from EduMate
  if that happens. The app does not request screen capture or record other
  applications. Android may place the overlay below system UI such as the
  status bar, keyboard, or secure screens.

### Windows

- Enable the companion in **Assistant settings**. EduMate creates a separate,
  topmost, borderless native window with a color-key transparent background.
- Drag the mascot to move it. Transparent pixels pass clicks through to other
  applications; the visible mascot and its close control remain interactive.
  Clicking the mascot opens EduMate. Right-click for Open/Hide actions.
- Restore a hidden mascot from Assistant settings. The companion runs in the
  EduMate process, so closing EduMate also closes the overlay; it does not
  persist across sign-out, reboot, or application exit.
- Windows does not require an overlay permission prompt. The native window is
  limited to the mascot's small bounds and does not intercept the rest of the
  desktop. Windows may hide it on the secure desktop (for example, UAC prompts
  or the lock screen).

### Other platforms

System-wide overlays are currently supported on Android and Windows only.
EduMate does not simulate a global overlay inside the app on web or other
platforms.

## Educational content recognition

The dashboard lets the learner choose a PDF or image. PDF text is extracted
locally with layout-aware ordering; PNG, JPEG, and WebP images use bundled
Tesseract Arabic and English models on Android, iOS, macOS, Linux, and web.
Image OCR is currently unsupported on Windows. The desktop Tesseract runtime
may also need to be installed on macOS or Linux. OCR may create a temporary
local image which is deleted when recognition ends; neither screenshots nor
selected files are retained. Clear the extracted lesson from its card when
finished.

PDFs without selectable text (such as scanned PDFs) currently need to be
exported as an image before OCR. Screen-region text recognition is available
on macOS and Linux through a one-shot, user-selected region capture. Windows
can capture a region, but image OCR is not yet available there, so the complete
flow is reported as unsupported. Android and web currently report region
capture as unsupported. The temporary screenshot is deleted after OCR; no
screenshot is sent to the tutor. Accessible-text reading is behind an
injectable interface, but no native provider is currently registered, so
unsupported apps/platforms are reported instead of fabricating content. Screen
capture is never automatic; the dashboard requires both the on-demand privacy
preference and a confirmation for each attempt. Some apps may block capture or
accessibility access.

## Validation

Run `flutter test` for Flutter tests and `flutter build apk --debug` for the
Android build. See [the validation report](../../docs/VALIDATION_REPORT.md) for
the commands actually run in this environment, observed results, and the
remaining acceptance checklist.

Verify the actual permission flow, dragging, hide/restore, and click-through
behavior on a target Android device and Windows desktop; a successful build
alone does not validate operating-system window behavior.
