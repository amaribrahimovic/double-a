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

Set `AI_API_KEY` in `.env` to enable the Claude-backed AI steps (`/intent`, `/analyze`). Without
a key each falls back to a deterministic stub, so the server still runs end-to-end.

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
| POST   | `/api/v1/attempts/:attemptId/score` | Recording metrics → combined pitch/pace/emotion. |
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
  -d '{"script":"Hey guys, here is the one trick nobody tells you. Watch this.","intent":{"deliveryEmotion":["playful","confident"],"evokedEmotion":["curious","amused"],"audience":["gen-z"],"energy":0.8}}'

# 3) Score a recording against that plan (use the attemptId from step 2).
curl -s http://localhost:3000/api/v1/attempts/<attemptId>/score \
  -H 'content-type: application/json' \
  -d '{"segments":[{"id":0,"measuredPitchContour":[180,200,210],"actualDurationMs":700}]}'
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
  db/
    connection.ts      # the Postgres connection string (hardcoded on purpose — see Database)
  routes/
    health.ts          # GET /health, GET /health/db
    intent.ts          # POST /api/v1/intent
    analyze.ts         # POST /api/v1/analyze
    score.ts           # POST /api/v1/attempts/:attemptId/score
  schemas/             # TypeBox schemas (validation + OpenAPI + TS types)
    common.ts intent.ts analyze.ts score.ts
  services/
    claude.ts          # reusable Claude (Anthropic) client + structured-JSON helper
  lib/
    attemptStore.ts    # in-memory attemptId -> delivery plan (swap for Redis/DB)
    scriptIntent.ts    # /intent: Claude grammar pass + intent suggestions (+ stub fallback)
    deliveryPlan.ts    # /analyze: Claude script+intent -> plan, segments -> words (+ stub fallback)
    scoring.ts         # objective pitch/pace scoring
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
  the objective pitch/pace scoring math, and the **Claude-backed text AI** —
  [`src/services/claude.ts`](src/services/claude.ts) powers `/intent`
  ([`src/lib/scriptIntent.ts`](src/lib/scriptIntent.ts)) and `/analyze`
  ([`src/lib/deliveryPlan.ts`](src/lib/deliveryPlan.ts)). Configure `AI_API_KEY` / `AI_MODEL`
  (default `claude-opus-4-8`) in `.env`. Each AI step has a deterministic fallback used when the
  key is missing or a call fails, so nothing hard-blocks on the model.
- **Stubbed:** the emotion pass in `src/routes/score.ts` returns `status: "pending"`. The Claude
  API accepts text/images/PDF but **not raw audio**, so emotion analysis needs an audio-native
  model or extracted acoustic features — see [`../docs/04-voice-analysis.md`](../docs/04-voice-analysis.md).
