# Karaoke Coach — delivery coaching for short-form video

**Karaoke, but for how you speak.** Creators paste a script; the app turns it into a timed,
word-by-word *delivery plan* — target pitch, pace, and emphasis — renders it as a karaoke UI to
record against, then grades the take on pitch, pace, and emotional delivery.

Flutter client + Fastify/TypeScript backend, with Claude driving the language work and real DSP
(YIN pitch detection) doing the measurement.

<p align="center">
  <img alt="Flutter" src="https://img.shields.io/badge/Flutter-3.11-02569B?logo=flutter&logoColor=white">
  <img alt="Dart" src="https://img.shields.io/badge/Dart-GetX%20%2B%20Clean%20Arch-0175C2?logo=dart&logoColor=white">
  <img alt="TypeScript" src="https://img.shields.io/badge/TypeScript-Fastify%205-3178C6?logo=typescript&logoColor=white">
  <img alt="Claude" src="https://img.shields.io/badge/AI-Claude-D97757?logo=anthropic&logoColor=white">
  <img alt="ElevenLabs" src="https://img.shields.io/badge/TTS-ElevenLabs-000000">
  <img alt="OpenAPI" src="https://img.shields.io/badge/Docs-OpenAPI%2FSwagger-85EA2D?logo=swagger&logoColor=black">
</p>

---

## The flow

```
   ┌──────────────┐
   │ 1. /intent   │  script → grammar-checked script + ranked delivery intent
   │              │  (delivery emotion, evoked emotion, audience, energy)
   └──────┬───────┘
          │ creator confirms script + picks an intent
   ┌──────▼───────┐
   │ 2. /analyze  │  → timed delivery plan, split to WORDS
   │              │    each word: startMs, endMs, target hz  ·  mints attemptId
   └──────┬───────┘
          │            ( optional: /demo → ElevenLabs MP3 of how it should sound )
   ┌──────▼─────────────────────────────┐
   │ 3. karaoke UI — record             │  on-device: F0 + RMS + pace, live
   │    instant local pitch/pace score  │  no waiting on the network
   └──────┬─────────────────────────────┘
   ┌──────▼──────────────────┐
   │ 4. /analyze-delivery    │  server DSP extracts F0/RMS/WPM → scores →
   │                         │  Claude writes verdict, coaching, per-segment breakdown
   └─────────────────────────┘
```

## Design decisions worth reading

The interesting part of this project isn't the CRUD — it's the constraints, which are documented
in [`docs/`](docs) as the source of truth for *why* the system is shaped this way.

| Problem | Decision |
| --- | --- |
| **LLMs hallucinate millisecond timestamps.** | The LLM only returns the segment/word split, per-word target pitch, and an overall WPM. The **server computes every `startMs`/`endMs`** from word counts and target pace. Timing is arithmetic, not vibes. |
| **Claude has no audio input.** | Work is split: the **server** decodes the WAV and extracts F0 (YIN), RMS energy and speaking rate; it computes every number. **Claude writes only the prose.** It never sees the audio and never emits a score. |
| **"Does this delivery fit?" needs a target.** | The intent chosen in step 1 is stored server-side keyed by `attemptId` and echoed into the plan, so scoring judges *actual vs. intended* rather than guessing an absolute label. |
| **Network round-trips kill the karaoke feel.** | Two feedback tiers: instant on-device pitch/pace the moment recording stops, async backend coaching merged in behind an "analyzing…" state. |
| **Fuzzy scores invite arguments.** | Emotion is surfaced as directional coaching, never a precise-looking percentage. Objective signals dominate the combined score (pitch 0.6 / pace 0.4). |
| **A deep voice shouldn't score worse.** | Pitch is scored on **contour shape**, normalized to the speaker's own base pitch — and the plan is generated inside a gender-appropriate F0 band (male ≈ 85–180 Hz, female ≈ 165–255 Hz), clamped server-side. |
| **Demos shouldn't break without API keys.** | Every Claude-backed step has a deterministic, schema-conformant fallback, so the whole API runs end-to-end with no key set. |

## API

Fastify + TypeBox, versioned under `/api/v1`, fully typed and documented — interactive Swagger at
`GET /docs`, raw spec at `GET /docs/json`.

| Method | Path | Purpose |
| --- | --- | --- |
| `GET` | `/health` | Liveness probe |
| `POST` | `/api/v1/intent` | Script → grammar-checked script + ranked delivery intent |
| `POST` | `/api/v1/analyze` | Script + intent → timed, word-level delivery plan (+ `attemptId`) |
| `POST` | `/api/v1/analyze-delivery` | Recording (multipart WAV) → delivery match + coaching + per-segment breakdown |
| `POST` | `/api/v1/demo` | Delivery plan → MP3 reference read (Claude direction + ElevenLabs) |
| `POST` | `/api/v1/attempts/:id/score` | On-device metrics → combined pitch/pace score |

## Stack

**Mobile** — Flutter, GetX (state/routing/DI), Dio + Retrofit, feature-first clean architecture
with enforced one-way layer boundaries (`modules → services → data → domain → utils → core`),
`record` for streamed PCM, on-device YIN pitch detection.

**Backend** — Node 20+, Fastify 5, TypeScript, TypeBox schemas end-to-end (validation *is* the
OpenAPI spec), `@fastify/swagger`, `pitchfinder` (YIN) + `node-wav` for DSP, Anthropic SDK,
ElevenLabs SDK, Postgres plugin wired for persistence.

## Repo layout

```
backend/   Fastify + TypeScript API   →  backend/README.md
mobile/    Flutter client             →  mobile/README.md · mobile/PROJECT_STRUCTURE.md
docs/      Design docs — the "why"    →  docs/README.md
```

## Quickstart

```bash
# Backend — runs without any API keys (deterministic fallbacks)
cd backend && npm install && npm run dev
open http://localhost:3000/docs

# Mobile
cd mobile && flutter pub get && flutter run
```

Set `AI_API_KEY` to enable the Claude-backed steps and `ELEVENLABS_API_KEY` (+ a premade
`ELEVENLABS_VOICE_ID`) for the audio demo. See [`backend/.env.example`](backend/.env.example).

## Status

Working end-to-end prototype. The delivery plan, audio feature extraction, pitch/pace scoring,
coaching and TTS demo are implemented; genuine speech-emotion recognition and per-segment audio
alignment are the documented next steps — "delivery match" is prosody-based today. The attempt
store is an in-memory `Map` pending a Redis/Postgres swap.

## Docs

1. [Project overview](docs/01-project-overview.md) — what it is, and pinned terminology
2. [Architecture & flow](docs/02-architecture-and-flow.md) — the two feedback tiers, and the four traps
3. [AI response schema](docs/03-ai-response-schema.md) — the delivery plan, and the LLM/server split
4. [Voice analysis](docs/04-voice-analysis.md) — on-device prosody vs. backend emotion
5. [Backend API design](docs/05-backend-api-design.md) — endpoints, the attempt-ID handoff, audio format
