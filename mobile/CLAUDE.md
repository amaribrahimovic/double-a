# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## What this is

A karaoke-style coaching app for short-form video delivery (TikTok/Reels/Shorts). The user
pastes a transcript; the backend turns it into a **delivery plan** (cleaned transcript + per-segment
target pitch/pace/emphasis + an intended emotional profile); the app renders it as a karaoke UI where
the user records themselves performing it, then the recording is scored against the plan.

The `docs/` directory is the **source of truth for *why* the system is shaped the way it is** — read it
before making design decisions. Read in order: `01-project-overview` → `02-architecture-and-flow` →
`03-ai-response-schema` → `04-voice-analysis` → `05-backend-api-design`.

## Monorepo layout

| Dir        | State                                                                                          |
| ---------- | ---------------------------------------------------------------------------------------------- |
| `backend/` | **Real & runnable.** Fastify + TypeScript. The AI and DSP work is stubbed but end-to-end runnable. |
| `docs/`    | Design context (the "why"). Source of truth for the API contract and voice-analysis approach.  |
| `mobile/`  | **Scaffold only** — no Dart code yet. `PROJECT_STRUCTURE.md` is the agreed Flutter conventions template. |

## Backend commands

Run from `backend/`:

```bash
npm install
npm run dev        # tsx watch, hot reload on :3000
npm run typecheck  # tsc --noEmit — run this before considering backend work done
npm run build      # compile to dist/
npm start          # run compiled dist/server.js
```

Swagger UI at `http://localhost:3000/docs`; raw OpenAPI at `/docs/json`. No `.env` is required —
every config value has a default (`config.ts`). There is currently **no test runner or linter** configured.

Smoke-test the core flow (the `attemptId` from step 1 feeds step 2):

```bash
curl -s localhost:3000/api/v1/analyze -H 'content-type: application/json' \
  -d '{"transcript":"Hey guys, here is the one trick nobody tells you."}'
curl -s localhost:3000/api/v1/attempts/<attemptId>/score -H 'content-type: application/json' \
  -d '{"segments":[{"id":0,"measuredPitchContour":[180,200,210],"actualDurationMs":700}]}'
```

## Backend architecture — the load-bearing ideas

These span multiple files and are the whole point of the design:

- **The attempt-ID handoff.** `POST /analyze` mints an `attemptId`, builds the plan *including the
  `intendedDelivery` emotional target*, and stores it server-side (`lib/attemptStore.ts`, an in-memory
  `Map`). `POST /attempts/:id/score` retrieves that plan by ID so it scores *actual vs. intended* — the
  client never resends the target. This is why analysis and scoring must agree on the stored plan.

- **LLM vs. server division of labor.** The model's job is kept narrow: corrected transcript, per-segment
  text/emphasis, coarse pitch contours, and the `intendedDelivery` profile. The **server** owns everything
  the LLM is unreliable at — most importantly `startMs`/`endMs` timing, computed from word counts and
  `targetWpm` (`segmentDurationMs = (words / wpm) * 60000`), never asked of the model. See
  `withServerTiming()` in `lib/deliveryPlan.ts`.

- **Stub-with-fallback pattern.** `POST /analyze` calls Claude when `AI_API_KEY` is set (`generateDeliveryPlan`)
  and falls back to a deterministic stub (`buildDeliveryPlan`) when it's unset *or the call throws*, so the
  endpoint always returns a schema-valid plan. Both paths emit the identical `DeliveryPlan` shape — swapping
  the real model in means keeping that schema intact. The `emotion` block in `routes/score.ts` is still a
  hard `status: "pending"` stub.

- **Claude access goes through one service.** `services/claude.ts` (`claude.generateJSON`) is the single,
  reusable structured-output wrapper (JSON-schema-constrained, adaptive thinking, model from `AI_MODEL`,
  default `claude-opus-4-8`). New AI endpoints should reuse it, not instantiate their own client.

- **Schemas are TypeBox.** `schemas/*.ts` define validation, OpenAPI docs, **and** TS types in one place;
  routes use `FastifyPluginAsyncTypebox` so `req.body`/`req.params` are typed from the schema. `app.ts`
  (`buildApp()`) wires plugins + routes and is reusable (no listener) so tests can import it.

- **⚠️ Claude has no native audio input** (text/images/PDF only). Any emotion/affect analysis must run on an
  audio-native model (Gemini/GPT-4o audio) or on *extracted acoustic features* fed to Claude — not raw audio.
  See `docs/04-voice-analysis.md`. Objective pitch/pace stays weighted higher than fuzzy emotion in the
  combined score (0.6/0.4 in `routes/score.ts`).

- **⚠️ Database credential is intentionally in source.** The Neon Postgres URL is hardcoded in
  `src/db/connection.ts` (not `.env`) by design, so the mobile dev can find it. It's therefore in git history —
  if the repo is shared publicly, rotate the password in Neon. Never connect to Postgres directly from mobile
  (ships the credential in the binary); route mobile through this backend. Use the pooled `app.pg` decorator.

## Mobile (Flutter) — conventions before code exists

`mobile/` has no Dart yet. When building it, follow `mobile/PROJECT_STRUCTURE.md` exactly — it defines a
feature-first GetX + repository-pattern layout with **strict layer boundaries**. The critical rules:

- Layers import downward only: `modules → services → data → domain → utils → core`. **Never import from another
  module.** `domain/` is pure Dart (no Flutter, no I/O). `data/` is pure I/O (DTOs + Retrofit repos + mappers).
  `services/` holds orchestration/session state; a class that only wraps one repo call is a `domain/` usecase, not a service.
- DTO (matches API, lives in `data/`) vs. entity (UI-facing, lives in `domain/`); mappers convert at the repo boundary.
  Controllers call usecases, not repositories directly.
- `test/` mirrors `lib/` path-for-path. Repositories use Retrofit → regenerate with
  `dart run build_runner build --delete-conflicting-outputs`.
- The "Adding a New Feature" checklist in `PROJECT_STRUCTURE.md` is the canonical workflow.
