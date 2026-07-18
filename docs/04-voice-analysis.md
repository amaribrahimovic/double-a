# Voice analysis

Two very different jobs: **prosody matching** (on-device, instant) and **emotion analysis**
(backend, async).

## On-device: pitch, loudness, pace (Flutter)

Core loop: capture raw PCM → chop into ~20–40 ms frames → per frame compute pitch and
loudness → aggregate per segment → compare to the target from the delivery plan → score.

| Target (from AI plan)          | Measured on device        | How                                             |
| ------------------------------ | ------------------------- | ----------------------------------------------- |
| per-word `hz` (word pitches)   | F0 per frame              | YIN pitch detector (`pitch_detector_dart`)      |
| emphasis / volume              | RMS energy per frame      | square samples, mean, sqrt — a few lines        |
| pace (`targetWpm` / durations) | actual segment duration   | voice-activity detection + your timers          |

Notes:

- **Pitch:** use a real detector (YIN). A raw FFT peak is inaccurate for voice. `fftea` is fine
  for a *visualizer* spectrum but not for F0.
- **Capture:** the `record` package can stream PCM; `mic_stream` / `flutter_audio_capture`
  give a raw `Stream<List<int>>`.
- **Scoring (pitch):** compare the **shape**, not absolute Hz — normalize by the speaker's base
  pitch first, so a deep voice isn't penalized. Mean absolute difference between the user's F0
  curve and the segment's per-word `hz` targets works. The backend uses the same idea in
  `src/lib/scoring.ts`.
- **Pace:** you already have `startMs`/`endMs` per segment (and per word), so compare the user's
  actual time-to-finish (via VAD) against the target duration.

Combine the three into a per-segment score → that's the karaoke feedback.

## Backend: emotion / affect (async)

This is speech emotion recognition (SER). It does **not** run comfortably frame-by-frame on
the phone, and it needs the *audio* (or acoustic features), not just the transcript.

### ⚠️ Claude has no native audio input

The Claude API accepts **text, images, and PDFs** — not audio. So "send the clip to Claude and
ask about the emotion" does not work as stated. Three realistic paths, in rough MVP order:

1. **Audio-native multimodal LLM** — Gemini or GPT-4o audio accept the clip directly. Send
   `clip + intent + script` and ask for structured coaching. Keeps the stack
   simple (the backend still just calls an AI API) and gives natural-language feedback like
   "you delivered the hook flatly — try lifting your pitch and pace here."

2. **Feature extraction + Claude for the coaching text** — extract acoustic features
   (pitch stats, energy, speaking rate, jitter/shimmer, pauses) on-device or in a small DSP
   service, then have **Claude** reason over those numbers + the script + the chosen
   `intent` to produce the coaching prose. Claude can't *hear* the audio, but
   it's strong at turning extracted prosodic features into natural-language guidance. This keeps
   the coaching model in the Claude family that the backend already targets. Current model:
   `claude-opus-4-8` (see `backend/src/config.ts`, `AI_MODEL`). **✅ This is the path
   `POST /api/v1/analyze-delivery` implements** — the backend decodes the WAV and extracts F0/RMS/
   speaking-rate server-side (`src/lib/audioFeatures.ts`, YIN pitch detection), scores it with
   `src/lib/scoring.ts`, and Claude writes the verdict + coaching (`src/lib/deliveryCoaching.ts`).

3. **Dedicated SER model** — a wav2vec2 emotion checkpoint (or a prosody API like Hume) behind
   a small Python microservice the backend calls. More consistent and cheaper at scale, but
   another service to run, and you lose the natural-language coaching. A v2 optimization.

Recommended: start with **path 1 or 2**; treat path 3 as v2.

### Present it as coaching, not a verdict

SER is noisy and culturally variable. Surface directional guidance ("try more energy on the
hook"), not a precise-looking score ("emotion: 62%") — users argue with numbers that feel
wrong. Weight the objective pitch/pace signals higher in the combined score.

## Where the backend stands

Two scoring surfaces:

- `POST /api/v1/analyze-delivery` (audio) — **path 2, implemented.** The server decodes the WAV,
  extracts F0/RMS/speaking-rate (`src/lib/audioFeatures.ts`), and measures the objective sub-metrics
  `pitchMatch` and `pace` (`src/lib/scoring.ts`). **Claude then judges the overall "Delivery match"
  score** (0–100, weighing how well the measured energy/expressiveness matched the intended energy
  most heavily — so a flat read doesn't score high just because pitch matched) and writes the
  coaching + per-segment breakdown (`src/lib/deliveryCoaching.ts`). It's prosody-based (Claude reasons
  over the extracted numbers, never the audio); genuine speech-emotion recognition (path 1's
  audio-native model, or path 3's SER) is the upgrade for a truer emotion read.
- `POST /api/v1/attempts/:attemptId/score` (JSON metrics) — **computes pitch/pace scores** from
  the client-sent measured curves against the stored plan (`src/lib/scoring.ts`), and returns an
  **emotion stub** (`status: "pending"`). Kept as the lightweight on-device-metrics path.
