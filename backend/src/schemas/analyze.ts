import { Type, type Static } from '@sinclair/typebox';
import { Intent } from './intent.js';

/**
 * Schemas for POST /api/v1/analyze — the delivery plan (second step).
 *
 * The request mirrors the first step's output: the confirmed script + the creator's chosen
 * intent. Claude splits the script into segments and each segment into words, assigning
 * emphasis and a per-word target pitch (hz). The SERVER computes all millisecond timings
 * (segment and word startMs/endMs) from word counts and targetWpm — see docs/02 and docs/03.
 *
 * These TypeBox schemas do triple duty: request/response validation, OpenAPI docs, and TS types
 * (via Static<>). No $id is set — they're inlined into the route schemas.
 */

const Level = Type.Union([Type.Literal('low'), Type.Literal('medium'), Type.Literal('high')]);

/** Speaker gender — drives the target pitch band (males and females sit in different F0 ranges). */
export const Gender = Type.Union([Type.Literal('male'), Type.Literal('female')]);
export type Gender = Static<typeof Gender>;

export const Word = Type.Object({
  text: Type.String(),
  startMs: Type.Integer({ minimum: 0, description: 'Computed on the server.' }),
  endMs: Type.Integer({ minimum: 0 }),
  hz: Type.Number({ description: 'Target pitch (F0) for this word — the note the user traces.' }),
});
export type Word = Static<typeof Word>;

export const Segment = Type.Object({
  id: Type.Integer({ minimum: 0 }),
  text: Type.String(),
  startMs: Type.Integer({ minimum: 0, description: 'Computed on the server from word counts and targetWpm.' }),
  endMs: Type.Integer({ minimum: 0 }),
  emphasis: Level,
  pauseAfterMs: Type.Integer({ minimum: 0 }),
  words: Type.Array(Word, {
    description: 'The segment split into words, each with server-computed timing and a target pitch.',
  }),
});
export type Segment = Static<typeof Segment>;

export const DeliveryPlan = Type.Object({
  attemptId: Type.String({ description: 'Ties this plan to the later scoring call.' }),
  script: Type.String(),
  language: Type.String(),
  delivery: Type.Object({
    targetWpm: Type.Integer(),
    pitch: Type.Object({
      baseHz: Type.Number(),
      minHz: Type.Number(),
      maxHz: Type.Number(),
    }),
  }),
  // The creator's chosen intent (from POST /api/v1/intent), echoed back and used to shape the plan.
  intent: Intent,
  segments: Type.Array(Segment),
});
export type DeliveryPlan = Static<typeof DeliveryPlan>;

export const AnalyzeBody = Type.Object({
  script: Type.String({ minLength: 1, maxLength: 5000, description: "The creator's confirmed script." }),
  intent: Intent,
  gender: Gender,
  language: Type.Optional(Type.String({ default: 'en' })),
  targetWpm: Type.Optional(
    Type.Integer({
      minimum: 60,
      maximum: 300,
      description: 'Optional pace override (WPM); if omitted the AI picks a pace from the intent.',
    }),
  ),
});
export type AnalyzeBody = Static<typeof AnalyzeBody>;
