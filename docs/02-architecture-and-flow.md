# Architecture & flow

## End-to-end flow

```
┌──────────┐  1. script + shouldModify   ┌─────────────────────────────┐
│  Flutter │ ──────────────────────────► │  POST /api/v1/intent        │
│   app    │                             │  (Claude: grammar + intent) │
│          │ ◄────────────────────────── │  returns script + intent    │
└──────────┘  2. script + intent options └─────────────────────────────┘
     │
     │  creator confirms the script and picks an intent (index 0 = recommended)
     │
     │ 3. confirmed script + chosen intent
     ▼
┌──────────┐                             ┌─────────────────────────────┐
│  Flutter │ ──────────────────────────► │  POST /api/v1/analyze       │
│   app    │                             │  (Claude → delivery plan)   │
│          │ ◄────────────────────────── │  returns plan + attemptId   │
└──────────┘  4. delivery plan           └─────────────────────────────┘
     │
     │ 5. karaoke UI: user records, following the pitch line.
     │    On-device: measure pitch (F0) + loudness (RMS) + pace per segment.
     │    → INSTANT local pitch/pace score shown the moment they stop.
     │
     │ 6. send recording + on-device pitch curve + attemptId
     ▼
┌─────────────────────────────────────────────────────────────────┐
│  POST /api/v1/attempts/:attemptId/score                          │
│   a. compare user pitch/pace vs. the stored delivery plan        │
│   b. analyze the emotional delivery vs. the intended profile     │
│  returns the final combined result                               │
└─────────────────────────────────────────────────────────────────┘
```

Step 1 (`/intent`) is where the creator prepares the script — an optional grammar clean-up plus
AI-suggested delivery intent (delivery emotion, evoked emotion, audience, energy), each offered
best-first so the app can pre-select the top pick. See
[05-backend-api-design.md](05-backend-api-design.md).

Optionally, off the delivery plan (step 4), the app can call `POST /api/v1/demo` to play an **audio
demo** of how the script should sound (Claude directs the read; ElevenLabs synthesizes it) — a
reference the creator hears before recording. This is separate from the karaoke rehearsal loop.

## Four things that will bite you if not designed for now

### 1. Emotion "fit" needs a *target*, established in step 2 (structural)

To judge whether the emotional delivery "fits," you need something to compare against. That
reference is the **intent** the creator chose in step 1 (delivery emotion, evoked emotion,
audience, energy) — confirmed into the analysis step, not invented fresh during scoring. The
analysis response echoes it back, and the scoring step judges *actual vs. intended* (the top
`deliveryEmotion` is the primary target), not an absolute label. Without this the two AI steps
disagree and the user can't tell what they were aiming for. See the `intent` field in
[03-ai-response-schema.md](03-ai-response-schema.md).

This is why we need an **attempt ID**: the analysis step stores the intent (and the timed plan)
server-side keyed by that ID; the client sends back only `audio + pitch curve + attemptId`,
and the backend retrieves the reference. See [05-backend-api-design.md](05-backend-api-design.md).

### 2. A text LLM cannot hear emotion

If step (b) sends only the transcript to a text model, it can judge word choice but not
delivery — a monotone reading and an enthusiastic one produce the same transcript. Emotion
analysis has to run on the audio (or on acoustic features extracted from it). Options and the
important note that **Claude has no native audio input** are in
[04-voice-analysis.md](04-voice-analysis.md).

This is why `POST /api/v1/analyze-delivery` splits the work: the **server** decodes the recording
and extracts pitch/energy/pace (DSP), computes the scores, and **Claude** — text-only — turns
those numbers into the verdict and coaching. Claude never receives the audio.

### 3. Don't block the whole UX on the backend round-trip

Upload + model inference is seconds. If the only feedback is the final backend result, the app
feels dead after recording. So:

- Keep on-device pitch/pace scoring **live** during recording (the karaoke bars).
- Show that pitch/pace result **instantly** on stop.
- Display "analyzing your delivery…" while the backend emotion pass runs, then merge it in.

Two tiers: **instant local** (pitch, pace) and **async backend** (emotion + authoritative
combined score). The backend can re-verify pitch, but the user never waits on it to see
*something*. Efficiency win: send the on-device pitch curve alongside the audio so the backend
cross-checks rather than recomputes.

### 4. Don't let the fuzzy score dominate the number

Pitch/pace are objective; emotion is noisy and culturally variable. Present emotion as
**directional coaching** ("try more energy on the hook"), not a hard verdict ("emotion: 62%").
Decide the weighting early — keep the objective signals weighted higher in the combined score.
The boilerplate weights pitch/pace at 0.6/0.4 and treats emotion as advisory.

## Timing is computed, not hallucinated

LLMs are unreliable at millisecond timestamps and drift. The LLM returns the segment/word split,
per-segment emphasis, a per-word target pitch (`hz`), and an overall WPM; the **backend computes**
every `startMs`/`endMs` — for segments **and** words — from word counts and target WPM:

```
segmentDurationMs = (wordCount / targetWpm) * 60000   // then split across the segment's words
```

For much better timing later, render the corrected transcript with a TTS that returns word
timestamps and use those as the reference track (which also yields a real pitch contour to
compare against instead of an LLM guess).
