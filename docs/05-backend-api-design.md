# Backend API design

Fastify (Node.js) + TypeScript, with Swagger/OpenAPI at `/docs`. Endpoints are versioned under
`/api/v1`. See [../backend](../backend) for the runnable scaffold.

## Endpoints

| Method | Path                                   | Purpose                                             |
| ------ | -------------------------------------- | --------------------------------------------------- |
| GET    | `/health`                              | Liveness probe.                                     |
| POST   | `/api/v1/intent`                       | Script (+ `shouldModify`) → grammar-checked script + suggested delivery intent. |
| POST   | `/api/v1/analyze`                      | Transcript → delivery plan (+ mints `attemptId`).   |
| POST   | `/api/v1/attempts/:attemptId/score`    | Recording metrics → combined pitch/pace/emotion score. |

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

The creator's confirmed script + chosen intent then feed the delivery-plan step (`/analyze`).
The `intent` here is the creator-facing *choice* surface; the `intendedDelivery` profile inside
the delivery plan (see [03-ai-response-schema.md](03-ai-response-schema.md)) is the internal
*scoring target* — related, but separate, so scoring stays decoupled from the picker UI.

## The attempt-ID handoff

The whole design hinges on tying the *analysis* output to the *scoring* input:

1. `POST /api/v1/analyze` runs the AI (stubbed), builds the delivery plan **including the
   `intendedDelivery` profile**, mints an `attemptId`, and **stores the plan server-side keyed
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
  breakdown, and an `emotion` block (currently a `pending` stub echoing the intended emotion).

## Audio format (for when audio upload is added)

Clips are TikTok-length (seconds), so don't overthink compression:

- **Record 16 kHz mono** — the standard input rate for speech/emotion models and plenty for
  pitch (voice F0 tops out around 300 Hz).
- Prefer **WAV or FLAC** (lossless) at that length — a few hundred KB, and lossless keeps the
  prosody cues clean.
- Avoid aggressive low-bitrate AAC/Opus, which can smear the exact prosody cues the emotion
  model reads.

When added, the upload path becomes `multipart/form-data` (`@fastify/multipart`) carrying the
clip + `attemptId`, with the on-device pitch curve sent alongside so the backend cross-checks
rather than recomputes.

## The backend AI

The text-based AI steps call **Claude** through one reusable service
([`src/services/claude.ts`](../backend/src/services/claude.ts)) — configured by `AI_API_KEY` /
`AI_MODEL` (default `claude-opus-4-8`):

- `src/lib/scriptIntent.ts` — grammar pass + intent suggestions (`/intent`), and
- `src/lib/deliveryPlan.ts` — transcript → delivery plan (`/analyze`).

Each has a **deterministic fallback** used when `AI_API_KEY` is unset or a call fails, so every
endpoint still returns a valid, schema-conformant response without a key.

Still stubbed: the **emotion pass** in `src/routes/score.ts` returns `status: "pending"`. It
needs the *audio* (or extracted acoustic features), which Claude can't take directly — see
[04-voice-analysis.md](04-voice-analysis.md) for why, and the paths to wire it up.
