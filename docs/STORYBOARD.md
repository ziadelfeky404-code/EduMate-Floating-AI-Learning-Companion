# EduMate Storyboard (v1 draft)

> Draft generated from product review + implementation state. Validate with user testing before treating as final.

## Logo
- Generated local draft assets: `docs/assets/edumate-logo.png`, `docs/assets/edumate-logo-horizontal.png`
- Style: original friendly robot-buddy with book/cap, turquoise/blue/yellow, child-friendly, no copyrighted characters.
- Note: AI image generation via OpenCode was unavailable (insufficient credits); this is a local draft placeholder for review.

## 1) Onboarding
- **Goal:** build trust, set language/accessibility, get consents.
- **Frames:** Welcome mascot -> Choose language/age/learning level -> Accessibility (font, contrast, captions, reduced motion, TTS) -> Permissions explained (notifications optional, overlay optional, screen reading/capture consent) -> Finish.
- **CTA:** "????" / "Start".
- **Character:** welcoming, points to key choices, never blocks skipping optional permissions.

## 2) Dashboard / Home
- **Goal:** one clear next action.
- **Frames:** Greeting + today's goal -> "Continue lesson" card -> Quick actions (Upload PDF, Ask tutor, Scan screen, Practice quiz) -> Progress summary.
- **CTA:** Continue / Upload file.
- **Character:** idle roam; celebrates progress; suggests next step.

## 3) Library / Upload Files
- **Goal:** get learning content in safely.
- **Frames:** File picker (PDF/images/text/docs best-effort) -> Extraction progress -> Quality check ("text readable?") -> Create lesson plan.
- **CTA:** Upload / Create lesson.
- **Edge cases:** scanned PDF/OCR low confidence, mirrored text, large file, unsupported file -> show clear fallback.

## 4) Lesson / PDF Plan
- **Goal:** turn content into structured learning.
- **Frames:** Lesson header + source -> Objectives -> Key concepts -> Step-by-step explanation -> Visual/example -> Quick check -> Summary.
- **CTA:** Start lesson / Next / Ask buddy.
- **Character:** points to current section, explains in short steps, grounded to source.

## 5) Quiz / Interactive Questions
- **Goal:** assess understanding kindly.
- **Frames:** One question at a time -> 2-3 options / true-false / short answer -> Immediate supportive feedback -> Hint -> Retry/next -> Result.
- **CTA:** Check answer.
- **Accessibility:** large targets, read aloud, no harsh timer by default.

## 6) Settings / Privacy
- **Goal:** user control and transparency.
- **Frames:** Accessibility & voice -> Buddy appearance/opacity -> Overlay permission -> Screen reading consent -> Data/delete local data -> About/credits.
- **CTA:** Save.
- **Privacy:** explicit consent before capture; show when capture/reading active; no secrets in app.

## 7) Progress / Parent
- **Goal:** supportive insight, not surveillance.
- **Frames:** Minutes learned -> Lessons completed -> Strengths -> Needs practice -> Recommendations.
- **CTA:** View report / Practice again.

## Implementation status (honest)
- Implemented/draft: logo draft assets, storyboard doc, overlay opacity control, TTS improvements, ChatGPT review capture.
- Not fully implemented: hosted backend deploy, full PDF-to-lesson pipeline, NotebookLM video flow, full Accessibility auto-interaction, device-verified screen capture/overlay/voice.
