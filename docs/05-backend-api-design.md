# Backend API design

Fastify (Node.js) + TypeScript, with Swagger/OpenAPI at `/docs`. Endpoints are versioned under
`/api/v1`. See [../backend](../backend) for the runnable scaffold.

## Endpoints

| Method | Path                                   | Purpose                                             |
| ------ | -------------------------------------- | --------------------------------------------------- |
| GET    | `/health`                              | Liveness probe.                                     |
| POST   | `/api/v1/intent`                       | Script (+ `shouldModify`) → grammar-checked script + suggested delivery intent. |
| POST   | `/api/v1/analyze`                      | Script + chosen intent → timed delivery plan, split to words (+ mints `attemptId`). |
| POST   | `/api/v1/analyze-delivery`             | Recording (audio) + segments + intent → delivery-match + coaching (server DSP + Claude). |
| POST   | `/api/v1/demo`                         | Delivery plan → MP3 demo of how it should sound (Claude direction + ElevenLabs TTS). |
| POST   | `/api/v1/attempts/:attemptId/score`    | Recording metrics (JSON) → combined pitch/pace/emotion score. |

Interactive docs: `GET /docs`. Raw OpenAPI JSON: `GET /docs/json`.

## The intent step (first call from the app)

`POST /api/v1/intent` is the **first** step: the creator writes a script, and before rehearsing
it they get an optional grammar clean-up plus AI-suggested *intent* to pick from.

- **Input:** `{ script, shouldModify }`.
  - `shouldModify: true` → Claude fixes **only the grammar** (spelling/punctuation/agreement) and
    leaves the wording, tone, slang, and meaning untouched.
  - `shouldModify: false` → the script is returned **exactly as submitted**.
- **Output:** `{ script, intent }`, where `intent` is:

  ```jsonc
  {
    "script": "My friend and I saw the new phone. It doesn't even have a charger.",
    "intent": {
      "deliveryEmotion": ["surprised", "incredulous", "casual", "annoyed"], // how to perform it
      "evokedEmotion":   ["surprised", "amused", "curious", "relatable"],    // what the viewer feels
      "audience":        ["gen-z", "tech enthusiasts", "millennials", "general"],
      "energy": 0.55                                                         // 0 (calm) … 1 (intense)
    }
  }
  ```

- **Ranked options:** `deliveryEmotion`, `evokedEmotion`, and `audience` return **up to 4**
  options each, ordered best-first — **index 0 is the AI's top recommendation**. The app can show
  index 0 pre-selected and let the creator swap in another option.
- `energy` is a single 0–1 float, not a list.

The creator's confirmed script + chosen intent then feed the delivery-plan step (`/analyze`),
which echoes the intent back and stores it as the scoring target — so the emotion pass judges the
delivery against exactly what the creator picked here.

## The delivery-plan step (second call from the app)

`POST /api/v1/analyze` takes the confirmed **script** + the chosen **intent** and returns a timed,
karaoke-ready plan.

- **Input:** `{ script, intent, gender }` (plus optional `language` and a `targetWpm` override).
  `gender` (`male` | `female`) sets the target pitch band — **male ≈ 85–180 Hz, female ≈ 165–255 Hz** —
  which the AI generates within and the server clamps to.
- **Output:** `{ attemptId, script, language, delivery, intent, segments }`, where each segment is
  split into **words**, and every word carries `startMs`/`endMs` + a target pitch `hz`.

Claude does the language work (segment/word split, emphasis, per-word pitch, overall WPM + pitch
range); the **server computes all timing** and mints/stores the `attemptId`. Full request/response
shape and the LLM-vs-server split are in [03-ai-response-schema.md](03-ai-response-schema.md).

## The delivery-analysis step (third call from the app)

`POST /api/v1/analyze-delivery` takes the **recording** and grades it against the plan. It's
`multipart/form-data` and self-contained (segments + intent travel in the request, not an
`attemptId`).

- **Input** (multipart): `audio` (WAV, 16 kHz mono preferred) · `segments` (JSON, the plan's
  segments) · `intent` (JSON, the chosen intent).
- **Output:** `{ aiGeneratedData: { headline, supportingStats, coaching, fullBreakdown }, previousData: { segments, intent } }`.
  `headline` is the overall delivery-match (score + verdict + what it was compared to);
  `supportingStats` holds `pitchMatch` and `pace` (with `actualWpm`/`targetWpm`); `coaching` is
  the prose; `fullBreakdown` is a Claude-generated **per-segment** list of the mistakes made
  (one entry per segment: `{ id, text, mistakes[], note }`, empty `mistakes` = delivered well).

**Claude has no audio input**, so the work splits (see [04-voice-analysis.md](04-voice-analysis.md)):
the **server** decodes the WAV and extracts F0 (pitch), RMS (energy), and speaking rate
(`src/lib/audioFeatures.ts`), and measures the objective **sub-metrics** — `pitchMatch` and `pace`
— by reusing `src/lib/scoring.ts`. **Claude then produces the overall `headline.score`** (a holistic
0–100 judgment of how well the voice matched the intended delivery, weighing the energy/expressiveness
match against the intent most heavily — so a technically-accurate but flat read doesn't score high),
plus the verdict, coaching, and per-segment `fullBreakdown`. Claude judges the score over the measured
numbers; it never sees the audio and never touches the pitch/pace sub-metrics. The per-segment mistakes
are grounded in each segment's demands (emphasis, role) + the overall measurements, not per-segment
audio (per-segment alignment is still the documented next step). A deterministic stub (energy-match
dominant) covers the no-key/failure path. `targetWpm` is derived from the segment timings; `actualWpm`
from the measured voiced duration. Bad/undecodable audio → 415; malformed `segments`/`intent` JSON → 400.

## The demo step (hear how it should sound)

`POST /api/v1/demo` turns a delivery plan into an **audio demo** — a reference read the creator can
listen to before recording, so they can hear the intended emotion, energy, and pacing.

- **Input:** the delivery plan JSON (the same shape `/analyze` returns).
- **Output:** `audio/mpeg` (an MP3). Cached in-memory by `attemptId`, so replays don't re-bill.

**Claude can't synthesize audio**, so the work splits (same philosophy as `/analyze-delivery`):
**Claude** rewrites the script into a performance-*directed* version — the same words, marked up
with SSML `<break>` pauses, CAPS emphasis, and ellipses from the intent + per-segment
`emphasis`/`pauseAfterMs` (`src/lib/demoDirection.ts`); the **server** derives voice settings
(stability/style from `intent.energy`, `speed` from `delivery.targetWpm`) and calls **ElevenLabs**
(`eleven_multilingual_v2`) via the reusable `src/services/elevenlabs.ts` (`src/lib/demoAudio.ts`).

Caveats: TTS generates its own prosody — the demo conveys the *feel*, not the exact per-word `hz`
or millisecond timing (and `speed` caps at 1.2×, so a very high `targetWpm` is faster but not
literal). **No audio stub:** without `ELEVENLABS_API_KEY` the endpoint returns **503**; a synthesis
failure returns **502** (with the ElevenLabs reason surfaced). Use a **premade** ElevenLabs voice
(`ELEVENLABS_VOICE_ID`) — shared Voice-Library voices need a paid plan to use via the API.

## The attempt-ID handoff

The whole design hinges on tying the *analysis* output to the *scoring* input:

1. `POST /api/v1/analyze` runs Claude, builds the timed delivery plan (segments split to words)
   **echoing the chosen `intent`**, mints an `attemptId`, and **stores the plan server-side keyed
   by that ID**. It returns the plan (with the `attemptId`) to the client.
2. The client records against the plan, measures pitch/pace on-device, then calls
   `POST /api/v1/attempts/:attemptId/score` with its measured metrics (and, in production, the
   audio).
3. The scoring endpoint **retrieves the stored plan by `attemptId`** so it can compare against
   the intended pitch and the intended emotion — the client never has to resend the target.

In the boilerplate the store is an **in-memory `Map`** (`src/lib/attemptStore.ts`). For
production, swap it for Redis or a database with a TTL (attempts are short-lived).

## Scoring request/response

The boilerplate scoring endpoint accepts **JSON metrics** (the on-device measured pitch curve
per segment + actual durations), not the audio file yet — this keeps Swagger clean while the
handoff and objective scoring are demonstrated. Production adds the audio.

- **Input:** per-segment `{ id, measuredPitchContour, actualDurationMs, meanRms? }`.
- **Output:** `pitchScore`, `paceScore`, `overallScore` (weighted 0.6/0.4), a per-segment
  breakdown, and an `emotion` block (a `pending` stub echoing the top chosen delivery emotion).
- Pitch is scored per segment against its **target contour = the segment's per-word `hz` values**
  (shape, normalized to each speaker's mean); pace against the segment's target duration.

## Audio format

`POST /api/v1/analyze-delivery` accepts the clip as `multipart/form-data` (`@fastify/multipart`).
Clips are TikTok-length (seconds), so don't overthink compression:

- **Record 16 kHz mono WAV** — the standard input rate for speech/pitch (voice F0 tops out around
  300 Hz), and what the server's WAV decoder expects.
- Prefer **WAV** (lossless PCM) at that length — a few hundred KB, and lossless keeps the prosody
  cues clean.
- ⚠️ **The server only decodes WAV/PCM today.** Mobile recorders (e.g. Flutter `record`) often
  default to **AAC/m4a**, which is rejected with 415 — configure the recorder to emit 16 kHz mono
  WAV, or add server-side transcoding (`ffmpeg`) later. Also avoid aggressive low-bitrate AAC/Opus,
  which smears the exact prosody cues the analysis reads.

## The backend AI

The AI steps call **Claude** through one reusable service
([`src/services/claude.ts`](../backend/src/services/claude.ts)) — configured by `AI_API_KEY` /
`AI_MODEL` (default `claude-opus-4-8`):

- `src/lib/scriptIntent.ts` — grammar pass + intent suggestions (`/intent`),
- `src/lib/deliveryPlan.ts` — script → delivery plan (`/analyze`),
- `src/lib/deliveryCoaching.ts` — coaching prose over the server-extracted audio features
  (`/analyze-delivery`); the numbers come from DSP + `src/lib/scoring.ts`, never Claude, and
- `src/lib/demoDirection.ts` — performance markup for the TTS demo (`/demo`).

Each has a **deterministic fallback** used when `AI_API_KEY` is unset or a call fails, so every
endpoint still returns a valid, schema-conformant response without a key.

The `/demo` endpoint also calls **ElevenLabs** for text-to-speech through a second reusable service
([`src/services/elevenlabs.ts`](../backend/src/services/elevenlabs.ts), `ELEVENLABS_*` env). Unlike
Claude, there's no audio stub — a missing `ELEVENLABS_API_KEY` is a hard 503.

Still stubbed: the **emotion pass** in the JSON `src/routes/score.ts` returns `status: "pending"`
— the richer audio-based coaching now lives in `/analyze-delivery` (see
[04-voice-analysis.md](04-voice-analysis.md)).
