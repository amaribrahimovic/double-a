# Karaoke backend

Fastify (Node.js) + TypeScript backend for the karaoke-style delivery-coaching app. It analyzes
a transcript into a **delivery plan** and scores a recording's **pitch/pace** against it, with an
emotion pass stubbed for later. The design context lives in [`../docs`](../docs).

## Requirements

- Node.js >= 20 (developed on Node 22)

## Setup

```bash
cd backend
npm install
cp .env.example .env   # optional — defaults work without a .env
```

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
| POST   | `/api/v1/analyze`                   | Transcript → delivery plan (mints `attemptId`).  |
| POST   | `/api/v1/attempts/:attemptId/score` | Recording metrics → combined pitch/pace/emotion. |
| GET    | `/docs`                             | Swagger UI.                                      |
| GET    | `/docs/json`                        | Raw OpenAPI JSON.                                |

### Try it

```bash
# 1) Analyze a transcript — note the attemptId in the response.
curl -s http://localhost:3000/api/v1/analyze \
  -H 'content-type: application/json' \
  -d '{"transcript":"Hey guys, here is the one trick nobody tells you. Watch this."}'

# 2) Score a recording against that plan (use the attemptId from step 1).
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
    analyze.ts         # POST /api/v1/analyze
    score.ts           # POST /api/v1/attempts/:attemptId/score
  schemas/             # TypeBox schemas (validation + OpenAPI + TS types)
    common.ts analyze.ts score.ts
  lib/
    attemptStore.ts    # in-memory attemptId -> delivery plan (swap for Redis/DB)
    deliveryPlan.ts    # STUB transcript -> plan generator (swap for a real model)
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
  and the objective pitch/pace scoring math.
- **Stubbed:** the transcript→plan "AI" (`src/lib/deliveryPlan.ts`) is deterministic, and the
  emotion pass in `src/routes/score.ts` returns `status: "pending"`. Each stub notes what a
  production implementation would do. Note: the Claude API accepts text/images/PDF but **not raw
  audio**, so emotion analysis needs an audio-native model or acoustic features — see
  [`../docs/04-voice-analysis.md`](../docs/04-voice-analysis.md).

The `AI_API_KEY` / `AI_MODEL` env vars are placeholders for that future work.
