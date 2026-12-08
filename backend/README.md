# EduMate educational assistant backend

The Flutter app sends lesson text and a task to this service. All AI keys are
read only from the backend environment; they must never be added to Flutter,
Android, Windows, web, or committed to git.

## Run locally

1. Copy `.env.example` to `.env`. Set `GROQ_API_KEY` (recommended) or keep
   `GEMINI_API_KEY`; real keys only ever live in the gitignored `.env`.
2. From `backend/`, run `npm install`, `npm run build`, then `npm start`.
3. Configure Flutter with the backend URL:

   ```powershell
   flutter run --dart-define=EDUMATE_BACKEND_URL=http://localhost:3001/api/v1
   ```

   For an Android emulator use `http://10.0.2.2:3001/api/v1`. For a physical
   device, bind the backend to a reachable interface (`HOST=0.0.0.0`) and use
   the host machine's LAN address for local development. Keep the development
   firewall scoped to your device and use HTTPS for release builds.
4. Deploy behind HTTPS and set `CORS_ORIGINS` to the exact web-app origins.
   Set `HOST=0.0.0.0` only when the deployment environment requires binding
   beyond localhost.
   The in-memory per-IP limit is a small single-process safeguard; use a
   distributed rate limiter at the gateway for a multi-instance deployment.
   `CORS_ORIGINS` is a browser policy, not authentication. This app has no user
   identity provider yet; before exposing the service publicly, require
   authenticated sessions at a trusted gateway and apply per-user quotas there.
   Do not embed a shared backend token in the Flutter app.

### AI providers (no credit card required)

The backend tries configured providers in this order and moves on when a
request is transiently rate-limited or overloaded:

1. **Groq** (`GROQ_API_KEY`, `GROQ_MODEL=qwen/qwen3.8-27b`) — permanent free
   tier, free sign-up at <https://console.groq.com/keys> with **no visa/card**,
   very fast, strong Arabic, guaranteed strict JSON. OpenAI-compatible endpoint.
2. **OpenRouter** (`OPENROUTER_API_KEY`, `OPENROUTER_MODEL=openrouter/free`) —
   also free without a card, 50 free requests/day on the free tier; useful for
   trying other Arabic models such as Gemma.
3. **Gemini** (`GEMINI_API_KEY`, `GEMINI_MODEL=gemini-flash-lite-latest`) —
   existing fallback; a transient failure is retried once with
   `GEMINI_FALLBACK_MODEL` (default `gemini-3.1-flash-lite`).

Placeholders that still start with `REPLACE_WITH` are treated as unconfigured.
If every provider is unavailable, the engine answers with a short reading taken
strictly from the submitted lesson text; it never invents facts outside it.

## Tutor API

`POST /api/v1/tutor/respond` accepts JSON with `task` (`explain`, `ask`,
`hint`, or `evaluate`), `lesson_text`, and the applicable question/answer
fields. Optional `mistake_count` and `learning_level` are bounded integers.
The backend rejects unknown fields, oversized input, and malformed task data.
It limits request volume and only permits configured browser origins in
production.

Successful responses contain exactly:

`speech_text`, `caption_text`, `mascot_animation`, `assistance_level`,
`target_element`, `explanation`, `requires_user_action`, and `is_out_of_scope`.

The model must provide an exact evidence quote internally. If the quote is
missing or does not occur in the supplied lesson, the backend replaces the
answer with an out-of-scope refusal. Hints escalate with repeated mistakes
(levels 1 through 4); incorrect answers receive progressively more guidance.
`learning_level` changes explanation complexity without widening lesson
knowledge. Level 0 is the app's non-interrupting, no-request state; requests
are sent only after a child action, and a correct evaluation needs no further
instructional assistance. This is a grounding safeguard, not a mathematical
guarantee against every model error; supervise child-facing deployments and
keep the refusal path available.
