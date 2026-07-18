# Backend API design

Fastify (Node.js) + TypeScript, with Swagger/OpenAPI at `/docs`. Endpoints are versioned under
`/api/v1`. See [../backend](../backend) for the runnable scaffold.

## Endpoints

| Method | Path                                   | Purpose                                             |
| ------ | -------------------------------------- | --------------------------------------------------- |
| GET    | `/health`                              | Liveness probe.                                     |
| POST   | `/api/v1/analyze`                      | Transcript → delivery plan (+ mints `attemptId`).   |
| POST   | `/api/v1/attempts/:attemptId/score`    | Recording metrics → combined pitch/pace/emotion score. |

Interactive docs: `GET /docs`. Raw OpenAPI JSON: `GET /docs/json`.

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

## The "backend AI" is stubbed on purpose

Neither the transcript analysis nor the emotion pass calls a real model in the scaffold. The
env vars `AI_API_KEY` / `AI_MODEL` (default `claude-opus-4-8`) are placeholders. Replace:

- `src/lib/deliveryPlan.ts` — the stubbed transcript→plan generator, and
- the `emotion` stub in `src/routes/score.ts` — with a real audio/feature analysis pass
  (see [04-voice-analysis.md](04-voice-analysis.md) for why Claude needs extracted features
  rather than raw audio).
