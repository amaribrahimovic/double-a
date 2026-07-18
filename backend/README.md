# Karaoke backend

Fastify (Node.js) + TypeScript backend for the karaoke-style delivery-coaching app. It
grammar-checks a script and suggests a delivery **intent**, analyzes a script into a **delivery
plan**, and scores a recording's **pitch/pace** against it (emotion pass stubbed for later). The
text AI steps call **Claude** via one reusable service ([`src/services/claude.ts`](src/services/claude.ts)),
each with a deterministic fallback so the endpoints run without an API key. The design context
lives in [`../docs`](../docs).

## Requirements

- Node.js >= 20 (developed on Node 22)

## Setup

```bash
cd backend
npm install
cp .env.example .env   # optional — defaults work without a .env
```

Set `AI_API_KEY` in `.env` to enable the Claude-backed AI steps (`/intent`, `/analyze`,
`/analyze-delivery`). Without a key each falls back to a deterministic stub, so the server still
runs end-to-end. Set `ELEVENLABS_API_KEY` (+ a **premade** `ELEVENLABS_VOICE_ID`) to enable the
`/demo` text-to-speech — it has no stub, so without a key `/demo` returns 503.

## Run

```bash
npm run dev       # tsx watch, hot reload
# or
npm run build && npm start
```

Then open **http://localhost:3000/docs** for the interactive Swagger UI. Other scripts:

- `npm run typecheck` — `tsc --noEmit`
- `npm run build` — compile to `dist/`
- `npm start` — run the compiled server

## Endpoints

| Method | Path                                | Purpose                                          |
| ------ | ----------------------------------- | ------------------------------------------------ |
| GET    | `/health`                           | Liveness probe.                                  |
| GET    | `/health/db`                        | Postgres connectivity check (`SELECT now()`).    |
| POST   | `/api/v1/intent`                    | Script (+ `shouldModify`) → grammar-checked script + suggested delivery intent. |
| POST   | `/api/v1/analyze`                   | Script + intent → delivery plan, split to words (mints `attemptId`). |
| POST   | `/api/v1/analyze-delivery`          | Recording (WAV) + segments + intent → delivery-match + per-segment breakdown + coaching (DSP + Claude). |
| POST   | `/api/v1/demo`                      | Delivery plan → MP3 demo of how it should sound (Claude direction + ElevenLabs). |
| POST   | `/api/v1/attempts/:attemptId/score` | Recording metrics (JSON) → combined pitch/pace/emotion. |
| GET    | `/docs`                             | Swagger UI.                                      |
| GET    | `/docs/json`                        | Raw OpenAPI JSON.                                |

### Try it

```bash
# 1) Prepare a script: fix grammar (shouldModify) + get intent suggestions.
curl -s http://localhost:3000/api/v1/intent \
  -H 'content-type: application/json' \
  -d '{"script":"me and my friend was going to the store and we seen the new phone","shouldModify":true}'

# 2) Turn a script + chosen intent into a delivery plan — note the attemptId.
curl -s http://localhost:3000/api/v1/analyze \
  -H 'content-type: application/json' \
  -d '{"script":"Hey guys, here is the one trick nobody tells you. Watch this.","intent":{"deliveryEmotion":["playful","confident"],"evokedEmotion":["curious","amused"],"audience":["gen-z"],"energy":0.8},"gender":"female"}'

# 3) Analyze a recording against the plan (multipart: WAV + segments + intent).
#    take.wav must be 16 kHz mono WAV; segments come from step 2's response.
curl -s http://localhost:3000/api/v1/analyze-delivery \
  -F audio=@take.wav \
  -F 'segments=[{"id":0,"text":"hey there","startMs":0,"endMs":800,"emphasis":"medium","pauseAfterMs":120,"words":[{"text":"hey","startMs":0,"endMs":400,"hz":200},{"text":"there","startMs":400,"endMs":800,"hz":205}]}]' \
  -F 'intent={"deliveryEmotion":["playful","confident"],"evokedEmotion":["curious"],"audience":["gen-z"],"energy":0.8}'

# 3b) Or score client-measured metrics as JSON (use the attemptId from step 2).
curl -s http://localhost:3000/api/v1/attempts/<attemptId>/score \
  -H 'content-type: application/json' \
  -d '{"segments":[{"id":0,"measuredPitchContour":[180,200,210],"actualDurationMs":700}]}'

# 4) Hear a demo of how the plan should sound (needs ELEVENLABS_API_KEY). Body is the
#    full plan from step 2; saves an MP3.
curl -s http://localhost:3000/api/v1/demo \
  -H 'content-type: application/json' \
  -d @plan.json --output demo.mp3
```

## Layout

```
src/
  server.ts            # entry: builds the app and listens
  app.ts               # buildApp(): registers plugins + routes
  config.ts            # env-backed config with defaults
  plugins/
    swagger.ts         # @fastify/swagger + swagger-ui
    postgres.ts        # @fastify/postgres → decorates app.pg (pooled Neon connection)
    multipart.ts       # @fastify/multipart (audio upload for /analyze-delivery)
  db/
    connection.ts      # the Postgres connection string (hardcoded on purpose — see Database)
  routes/
    health.ts          # GET /health, GET /health/db
    intent.ts          # POST /api/v1/intent
    analyze.ts         # POST /api/v1/analyze
    analyzeDelivery.ts # POST /api/v1/analyze-delivery
    demo.ts            # POST /api/v1/demo
    score.ts           # POST /api/v1/attempts/:attemptId/score
  schemas/             # TypeBox schemas (validation + OpenAPI + TS types)
    common.ts intent.ts analyze.ts deliveryAnalysis.ts score.ts
  services/
    claude.ts          # reusable Claude (Anthropic) client + structured-JSON helper
    elevenlabs.ts      # reusable ElevenLabs (TTS) client + synthesize -> Buffer
  lib/
    attemptStore.ts    # in-memory attemptId -> delivery plan (swap for Redis/DB)
    scriptIntent.ts    # /intent: Claude grammar pass + intent suggestions (+ stub fallback)
    deliveryPlan.ts    # /analyze: Claude script+intent -> plan, segments -> words (+ stub fallback)
    audioFeatures.ts   # /analyze-delivery: WAV decode + F0 (YIN) / RMS / voiced-duration DSP
    deliveryAnalysis.ts# /analyze-delivery: orchestrator — DSP -> scores -> coaching -> response
    deliveryCoaching.ts# /analyze-delivery: Claude coaching prose over the numbers (+ stub fallback)
    demoDirection.ts   # /demo: Claude performance markup for the TTS (+ deterministic fallback)
    demoAudio.ts       # /demo: orchestrator — direct -> voice settings -> ElevenLabs -> cache
    scoring.ts         # objective pitch/pace scoring (shared by /analyze-delivery and /score)
```

## Database

Postgres is hosted on [Neon](https://neon.tech). The connection string lives — intentionally,
so it's easy to find and share — in [`src/db/connection.ts`](src/db/connection.ts), **not** in
`.env`. `@fastify/postgres` ([`src/plugins/postgres.ts`](src/plugins/postgres.ts)) manages a
pooled connection and decorates the app with `app.pg`; use it in any route:

```ts
const { rows } = await app.pg.query('select * from your_table where id = $1', [id]);
```

Verify connectivity with `GET /health/db`. The string uses `sslmode=require`, which `pg`
verifies against the system CA store (Neon uses publicly-trusted certs) — no extra ssl config.

> ⚠️ It's a live credential in source, so it's in git history for good. If this repo is shared
> publicly, rotate the password in the Neon dashboard. Don't connect to Postgres directly from
> the mobile app (it ships the credential in the binary) — go through this backend.

## What's real vs. stubbed

- **Real:** the Fastify app, schema-validated endpoints, Swagger docs, the attempt-ID handoff,
  the objective pitch/pace scoring math, the **Claude-backed text AI** —
  [`src/services/claude.ts`](src/services/claude.ts) powers `/intent`
  ([`src/lib/scriptIntent.ts`](src/lib/scriptIntent.ts)) and `/analyze`
  ([`src/lib/deliveryPlan.ts`](src/lib/deliveryPlan.ts)) — and the **audio analysis** in
  `/analyze-delivery`: the server decodes the WAV, extracts F0/RMS/pace
  ([`src/lib/audioFeatures.ts`](src/lib/audioFeatures.ts)) and measures the `pitchMatch`/`pace`
  sub-scores, then **Claude judges the overall delivery-match score** + coaching + per-segment
  breakdown ([`src/lib/deliveryCoaching.ts`](src/lib/deliveryCoaching.ts)). Configure `AI_API_KEY` /
  `AI_MODEL` (default `claude-opus-4-8`) in `.env`. Each AI step has a deterministic fallback used
  when the key is missing or a call fails, so nothing hard-blocks on the model.
- **Real (needs a key, no stub):** the `/demo` text-to-speech — Claude directs the read
  ([`src/lib/demoDirection.ts`](src/lib/demoDirection.ts)) and **ElevenLabs**
  ([`src/services/elevenlabs.ts`](src/services/elevenlabs.ts)) synthesizes it, cached by attemptId.
  Requires `ELEVENLABS_API_KEY` + a **premade** `ELEVENLABS_VOICE_ID` (library voices need a paid
  plan via the API); without a key it returns 503. The demo conveys the intended *feel*, not the
  exact pitch/timing (TTS makes its own prosody).
- **Partial / upgrade paths:** `/analyze-delivery`'s "delivery match" is **prosody-based** — Claude
  scores it by reasoning over the extracted energy/pitch/pace numbers, not by hearing the voice;
  genuine speech-emotion recognition (an audio-native model or a dedicated SER model) is the upgrade.
  Audio must be **WAV** (16 kHz mono); AAC/m4a is
  rejected until transcoding is added. The JSON `/attempts/:attemptId/score` keeps a `pending`
  emotion stub as the lightweight on-device-metrics path. See
  [`../docs/04-voice-analysis.md`](../docs/04-voice-analysis.md).
