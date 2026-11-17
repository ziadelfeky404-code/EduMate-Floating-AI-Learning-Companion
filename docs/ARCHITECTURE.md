# EduMate (رفيق التعلّم الذكي)
## System Architecture & Engineering Blueprint

---

## 1. Overview & Pedagogical Mission
**EduMate** is an AI-powered floating educational companion designed specifically for children with learning difficulties, ADHD, autism spectrum conditions, and dyslexia. EduMate is rendered as a friendly 2D animated cartoon character that floats above other apps and windows (e.g. digital textbooks, PDF worksheets, reading apps, web browsers) to provide:
- Gentle scaffolding and hints (no direct solutions without thinking).
- Arabic-first accessible explanations.
- Adaptive repetition handling (detecting repeated mistakes and simplifying concepts).
- Motivational celebration and empathy animations.

---

## 2. Multi-Platform Architectural Pillars

### 2.1. Android Native Overlay (Kotlin)
- **Overlay Window:** `WindowManager.LayoutParams.TYPE_APPLICATION_OVERLAY`.
- **Service:** Foreground service (`EduMateOverlayService`) with `START_STICKY` and persistent notification.
- **Touch Dispatching:** Custom view tree with `FLAG_NOT_TOUCH_MODAL` so taps outside the character pass to the background app.
- **Permissions:** Checked via `Settings.canDrawOverlays(context)`. If false, smoothly prompts user to grant `ACTION_MANAGE_OVERLAY_PERMISSION`.

### 2.2. Windows Desktop Overlay (Win32 / Desktop Flutter)
- **Window:** Borderless, transparent, topmost window (`WS_EX_TOPMOST`, `WS_EX_LAYERED`).
- **Transparency & DWM:** Handled through desktop windowing interop (`DwmExtendFrameIntoClientArea`).
- **Modes:** Companion Mode (floating / docked), Study Panel Mode, Focus Mode.

### 2.3. User-Initiated Screen Perception & Privacy Guardrail
- **No Continuous Recording:** Strictly event-driven.
- **Explicit Trigger:** The child or educator taps "اقرأ الشاشة" (Read Screen) or "اشرح هذا" (Explain This).
- **Capture:**
  - Android: `MediaProjectionManager.createScreenCaptureIntent()` generates a single-frame snapshot after user consent.
  - Windows: Desktop Duplication or Win32 GDI crop of selected area.
- **OCR:** Local Google ML Kit (Android) or OCR / PDF text extraction (`syncfusion_flutter_pdf`).

### 2.4. Secure Backend & Grounded AI Agent
- **Zero Client Leakage:** API keys are never stored on client devices.
- **Grounded Prompting:** Gemini model restricted to the supplied lesson context. If an answer cannot be deduced from the material, the assistant politely declines and encourages asking a teacher/parent.
- **Pedagogical Scaffolding:**
  - First struggle: Keyword hint + Pointing animation.
  - Second struggle: Step-by-step breakdown.
  - Third struggle: Storytelling simplified analogy.

---

## 3. Character Animation States (Rive)
1. `idle`: Gentle breathing, smiling, blinking.
2. `walking`: Soft stroll across screen edge.
3. `running`: Hurrying across screens or eager transition.
4. `pointing`: Directing child's attention to specific lesson text.
5. `talking`: Synchronized mouth movement with TTS speech.
6. `thinking`: Hand on chin with small floating sparkles.
7. `celebrating`: Confetti jump, dance, victory cheer.
8. `encouraging`: Kind reassuring smile, head nod.
9. `hinting`: Holding a glowing lightbulb.
