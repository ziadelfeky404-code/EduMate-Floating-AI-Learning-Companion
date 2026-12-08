# EduMate (رفيق التعلّم الذكي)
## System Architecture & Engineering Blueprint

> This document separates **implemented** behavior from the original design
> intent. Items marked "not implemented" are roadmap items, not verified
> features.

---

## 1. Overview & Pedagogical Mission

EduMate is an Arabic-first Flutter learning companion for children who benefit
from extra scaffolding (for example, learners with learning difficulties,
ADHD, autism spectrum conditions, or dyslexia). The current build provides a
five-page Flutter app, an animated placeholder mascot, optional native
floating windows, local document/image text recognition, and a grounded
Gemini-backed tutor API.

The pedagogical rules that are actually implemented are:

- The tutor prompt requires an exact evidence quote from the supplied lesson;
  unsupported answers are replaced with an out-of-scope refusal.
- Hints escalate from level 1 to 4 as mistakes accumulate.
- A correct evaluation returns `assistance_level: 0` and needs no further help.
- `learning_level` changes explanation complexity without widening the source
  material.
- Repeated mistakes switch the mascot to an encouraging state.

---

## 2. Multi-Platform Architectural Pillars

### 2.1 Android native overlay (Kotlin) — implemented

- `EduMateOverlayService` is a foreground service with a persistent
  notification and a hide action. It returns `START_STICKY`.
- The window uses `TYPE_APPLICATION_OVERLAY` on Android 8+ and
  `TYPE_PHONE` on older versions.
- The window is `FLAG_NOT_FOCUSABLE | FLAG_NOT_TOUCH_MODAL |
  FLAG_LAYOUT_IN_SCREEN`, so taps outside its small bounds continue to the app
  underneath.
- The mascot is drawn with a custom Android `Canvas` view. Tap to expand
  caption/controls, drag to reposition, and use Open/Hide buttons. Position
  and basic mascot settings are saved in `SharedPreferences`.
- `Settings.canDrawOverlays()` is checked before starting. The app opens
  `ACTION_MANAGE_OVERLAY_PERMISSION` and waits for the user to return.
- Visibility changes are broadcast to the Flutter side and forwarded over
  `MethodChannel('com.edumate.app/overlay')`.

**Not implemented on Android:** Rive rendering inside the native overlay,
`MediaProjectionManager` screen capture, ML Kit OCR, accessibility-text
reading, and persistent restart after force-stop or permission revocation.

### 2.2 Windows desktop overlay (Win32 / Flutter desktop) — implemented

- A separate borderless, topmost, layered Win32 window is created with
  `WS_EX_TOPMOST | WS_EX_TOOLWINDOW | WS_EX_LAYERED | WS_EX_NOACTIVATE`.
- Transparency uses a color key (`SetLayeredWindowAttributes(..., LWA_COLORKEY)`).
  DWM extended-frame blur is **not** used.
- The mascot is drawn with GDI primitives. Dragging, a close control,
  right-click Open/Hide actions, and click-through on transparent pixels are
  implemented.
- The same `com.edumate.app/overlay` method channel handles start/stop,
  visibility, character updates, and position.

**Not implemented on Windows:** Rive rendering in the native window, Study
Panel Mode, Focus Mode, and survival beyond the EduMate process lifetime.

### 2.3 User-initiated content perception — implemented where stated

- There is no continuous recording. `isContinuousRecordingActive` is always
  `false`.
- PDF text is extracted locally with `syncfusion_flutter_pdf` and preserved in
  reading order. Image-only PDFs return an actionable error instead of
  fabricated text.
- Image OCR uses bundled Tesseract Arabic and English models. It is available
  on Android, iOS, macOS, Linux, and web; it is explicitly unavailable on
  Windows.
- Screen-region capture is a one-shot, user-selected region with an explicit
  per-attempt confirmation and the app-level privacy preference. The
  practical full OCR flow is available on macOS and Linux. Windows can select
  a region but currently reports the complete flow as unsupported because
  image OCR is unavailable. Android and web report region capture as
  unsupported.
- Temporary OCR images and screenshot files are deleted after use. Content is
  held in memory only.
- Accessible text is behind an injectable interface; no native provider is
  registered, so the app reports it as unsupported rather than inventing text.

**Not implemented:** Android `MediaProjectionManager`, Google ML Kit, Win32
GDI crop plus OCR, a registered accessibility provider, and any automatic
screen monitoring.

### 2.4 Secure backend and grounded tutor — implemented

- Express API with `/api/v1/health` and `/api/v1/tutor/respond`.
- Requests are validated with strict Zod schemas (unknown fields rejected,
  bounded lengths and integers).
- The Gemini key is read only from backend environment variables. It is not
  embedded in Flutter, Android, Windows, web, or `.env.example`.
- CORS permits configured origins in production. A small in-memory per-IP
  limit of 30 requests/minute is present.
- The model must return an `evidence_quote`. The engine normalizes Arabic
  variants and refuses when the quote is absent from the lesson text.
- Provider failures return `503` when unconfigured and `502` on other
  provider errors; the client surfaces an error instead of inventing an
  offline answer.

**Not implemented:** user authentication, per-user quotas, a distributed rate
limiter, persistence of lesson history, and any claim that grounding is a
mathematical guarantee. Public deployment requires a trusted gateway with
authentication.

---

## 3. Character animation states

The Flutter controller implements ten states and tests cover their
transitions:

| State | Value | Source of truth |
| --- | ---: | --- |
| idle | 0 | `CharacterState` |
| walking | 1 | `CharacterState` |
| running | 2 | `CharacterState` |
| thinking | 3 | `CharacterState` |
| pointingLeft | 4 | `CharacterState` |
| pointingRight | 5 | `CharacterState` |
| talking | 6 | `CharacterState` |
| celebrating | 7 | `CharacterState` |
| encouraging | 8 | `CharacterState` |
| sleeping | 9 | `CharacterState` |

The dashboard renders a `CustomPainter` placeholder with blinking, bobbing,
facing, normalized movement, captions, and reduced-motion support. The Rive
runtime and state-machine wiring exist, but `MascotRiveAssets.defaultAssetPath`
is `null` and no `.riv` file is bundled, so Rive animation is **not complete
or tested**. Text-to-speech is now wired through `flutter_tts`: the mascot's
Arabic lines are spoken by the platform voice when available, with a toggle in
Accessibility settings; this is **implemented but not runtime-verified on a
phone yet**. Synchronized mouth movement is still not implemented. Native
overlay renderers are separate from the Flutter character and are not
Rive-backed.

---

## 4. Other current limitations

- Preferences and lesson counters are in memory only; they reset on app
  restart. Native overlay position is the exception and is saved locally on
  Android.
- The Family dashboard shows session/activity counts from the current app
  session. Parent updates are a preference flag only; no notification, sync,
  or backend endpoint exists.
- ARIA/accessibility settings (contrast, captions, reduced motion, font scale)
  are wired into the Flutter theme and tests, but no formal screen-reader or
  platform accessibility audit has been completed.
- Runtime overlay behavior on a physical Android device and Windows desktop
  has not been validated in this environment; see `docs/VALIDATION_REPORT.md`.
