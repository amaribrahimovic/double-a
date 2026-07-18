# Project overview

## The idea

A karaoke-style app for **short-form video delivery** (TikTok, Reels, Shorts). Instead of
singing along to a song, the user records themselves **performing a transcript** — a hook, a
script, a voiceover — and the app coaches them on *how well they delivered it*.

The user pastes a transcript. The backend AI analyzes it and returns a **delivery plan**: a
cleaned-up transcript plus a recommended pitch (intonation), pace, and per-segment emphasis.
The app renders that plan as a karaoke-style UI — words light up on a schedule and the user
follows a pitch line while recording. Afterward the recording is scored against the plan and
the user gets feedback on both the mechanics (did they hit the pitch and pace) and the
emotional delivery (did the tone fit the intent).

## Terminology (pinned so we don't drift)

The original brief used "frequency" and "tone" loosely. Concretely:

- **Frequency → pitch.** Fundamental frequency (F0), in Hz — the intonation contour we want
  the user to trace. Not an FFT peak; use a proper pitch detector (YIN).
- **Speed → pace.** Words per minute (WPM), or equivalently per-segment target durations.
- **Tone → two different things:**
  - **Prosody** — pitch + loudness + rhythm. Cheap to measure on-device in real time.
  - **Emotion / affect** — happy, urgent, calm. Needs an ML model or a multimodal LLM; it
    cannot be measured frame-by-frame on the phone.

The MVP leans on **prosody matching** (objective, instant, on-device) and adds **emotion
feedback** as an asynchronous backend pass. See [04-voice-analysis.md](04-voice-analysis.md).

## What makes it feel good

Karaoke is fun because feedback is *immediate*. So the app has two feedback tiers:

- **Instant, on-device:** pitch and pace scoring while and right after recording.
- **Async, backend:** emotion/affect coaching plus an authoritative combined score, shown a
  few seconds later while an "analyzing your delivery…" state is displayed.

Never block the whole UX on the backend round-trip — see
[02-architecture-and-flow.md](02-architecture-and-flow.md).

## Stack

- **Mobile:** Flutter (records audio, runs the karaoke UI, measures pitch/pace locally).
- **Backend:** Fastify (Node.js), TypeScript, with Swagger/OpenAPI docs. Lives in
  [../backend](../backend).
