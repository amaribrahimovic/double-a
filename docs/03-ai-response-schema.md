# AI response schema (the delivery plan)

The analysis endpoint does **not** return three loose numbers. It returns a **timed segment
list** plus an **intended delivery profile**, because that's what actually drives a karaoke UI
(words light up on a schedule) and what the later emotion pass compares against.

## Shape

```jsonc
{
  "attemptId": "b0c1…",                 // ties this plan to the later scoring call
  "correctedTranscript": "Hey guys, here's the one trick nobody tells you...",
  "language": "en",
  "delivery": {
    "targetWpm": 150,
    "toneLabel": "energetic-conversational",
    "pitch": { "baseHz": 180, "minHz": 140, "maxHz": 240 }
  },
  "intendedDelivery": {                 // the TARGET the emotion pass scores against
    "primaryEmotion": "excited",
    "energy": "high",
    "notes": "Product reveal — build energy into the hook at segment 1, warm and confident throughout.",
    "emphasisSegments": [1]
  },
  "segments": [
    {
      "id": 0,
      "text": "Hey guys,",
      "startMs": 0,
      "endMs": 650,
      "emphasis": "medium",
      "targetPitchContour": [170, 195, 210],   // the line the user traces
      "pauseAfterMs": 200
    },
    {
      "id": 1,
      "text": "here's the one trick",
      "startMs": 850,
      "endMs": 1900,
      "emphasis": "high",
      "targetPitchContour": [180, 200, 230, 215],
      "pauseAfterMs": 100
    }
  ]
}
```

## What each part is for

- `startMs` / `endMs` — drive the highlight sweep. **Computed on the server** from word counts
  and `targetWpm`, not asked of the LLM (see timing note in
  [02-architecture-and-flow.md](02-architecture-and-flow.md)).
- `targetPitchContour` — the coarse Hz shape the user traces (Smule/SingStar style).
- `emphasis` — lets the UI bold/scale words the AI thinks should be punched.
- `intendedDelivery` — **the reference for the emotion pass.** Stored server-side keyed by
  `attemptId`; the scoring step judges *actual delivery vs. this*, so feedback is coherent
  instead of an absolute guess.

## Division of labor: LLM vs. server

Keep the LLM's job narrow. It returns:

- `correctedTranscript`
- per-segment `text` + `emphasis`
- a coarse pitch shape and `targetWpm`
- the `intendedDelivery` profile

The **server** then:

- validates the JSON against a strict schema (Fastify's built-in JSON-schema validation, via
  TypeBox, does this — see [../backend](../backend)),
- computes `startMs`/`endMs` from word counts and `targetWpm`,
- mints the `attemptId` and persists the plan (incl. `intendedDelivery`).

In the boilerplate the "LLM" is a deterministic stub (`src/lib/deliveryPlan.ts`) that produces
a plausible plan from the transcript, so the endpoint is runnable end-to-end. Swapping in a
real model means replacing that one function and keeping the same validated schema.
