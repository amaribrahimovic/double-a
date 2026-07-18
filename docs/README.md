# Project context docs

These files capture the design thinking behind the karaoke-style delivery-coaching app,
so the intent survives across sessions and new contributors. They are the source of truth
for *why* the backend is shaped the way it is.

Read them in order:

1. [01-project-overview.md](01-project-overview.md) — what the app is and who it's for.
2. [02-architecture-and-flow.md](02-architecture-and-flow.md) — the end-to-end flow and the two feedback tiers.
3. [03-ai-response-schema.md](03-ai-response-schema.md) — what the analysis endpoint returns and why.
4. [04-voice-analysis.md](04-voice-analysis.md) — measuring pitch/pace on-device and emotion on the backend.
5. [05-backend-api-design.md](05-backend-api-design.md) — endpoints, the attempt-ID handoff, and audio format.

The runnable backend lives in [../backend](../backend); the Flutter app lives in `../mobile`
(untouched for now). The backend intentionally implements these docs as stubs so the
scaffolding is real and runnable while the AI/DSP work is filled in later — every stub notes
what a production implementation would do.
