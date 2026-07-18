import { Type, type Static } from '@sinclair/typebox';
import { Segment } from './analyze.js';
import { Intent } from './intent.js';

/**
 * Schemas for POST /api/v1/analyze-delivery — the third step.
 *
 * The creator uploads their recording plus the delivery plan's segments and their chosen intent.
 * The server extracts pitch/energy/pace from the audio (DSP), scores it, and Claude writes the
 * coaching prose. See docs/05-backend-api-design.md and docs/04-voice-analysis.md.
 *
 * The request is multipart/form-data, so `segments` and `intent` arrive as JSON strings and are
 * parsed + validated in the route handler against the existing Segment/Intent schemas.
 */

/**
 * Multipart request body. In @fastify/multipart 'keyValues' mode the file field arrives as a
 * Buffer and text fields as strings, so `audio` uses `format: 'binary'` with NO `type` — that
 * passes ajv for a Buffer (a `type: 'string'` here would reject it) while hinting a file to
 * Swagger. `segments`/`intent` are JSON strings, parsed + validated in the route handler.
 */
export const AnalyzeDeliveryBody = Type.Object({
  audio: Type.Unsafe<Buffer>({ format: 'binary', description: 'The recording — WAV (16 kHz mono preferred).' }),
  segments: Type.String({ description: 'JSON array of the delivery plan Segment objects.' }),
  intent: Type.String({ description: 'JSON Intent object the creator chose.' }),
});
export type AnalyzeDeliveryBody = Static<typeof AnalyzeDeliveryBody>;

const EnergyLabel = Type.Union([Type.Literal('low'), Type.Literal('medium'), Type.Literal('high')]);

const Headline = Type.Object({
  type: Type.Literal('deliveryMatch'),
  label: Type.Literal('Delivery match'),
  score: Type.Integer({ minimum: 0, maximum: 100, description: 'Overall delivery-match score (server-computed).' }),
  verdict: Type.String({ description: 'One-line comparison of delivered vs. intended (Claude).' }),
  comparedTo: Type.Object({
    deliveryEmotion: Type.Array(Type.String(), { description: "The creator's chosen delivery emotions." }),
    energy: EnergyLabel,
  }),
});

const SupportingStats = Type.Object({
  pitchMatch: Type.Object({
    score: Type.Integer({ minimum: 0, maximum: 100 }),
    label: Type.Literal('Pitch match'),
  }),
  pace: Type.Object({
    score: Type.Integer({ minimum: 0, maximum: 100 }),
    label: Type.Literal('Pace'),
    actualWpm: Type.Integer({ minimum: 0, description: 'Measured speaking rate from the audio.' }),
    targetWpm: Type.Integer({ minimum: 0, description: 'Derived from the plan segments.' }),
    verdict: Type.String({ description: 'e.g. "slightly slow", "on pace", "a bit fast".' }),
  }),
});

/** One per plan segment: the mistakes made in that segment (Claude). Empty mistakes = delivered well. */
const SegmentBreakdown = Type.Object({
  id: Type.Integer({ minimum: 0, description: 'Segment id (matches previousData.segments).' }),
  text: Type.String(),
  mistakes: Type.Array(Type.String(), {
    description: 'The mistakes made in this segment; empty if it was delivered well.',
  }),
  note: Type.String({ description: 'A short per-segment coaching note.' }),
});

export const AnalyzeDeliveryResult = Type.Object({
  aiGeneratedData: Type.Object({
    headline: Headline,
    supportingStats: SupportingStats,
    coaching: Type.Object({
      primary: Type.String({ description: 'The single most useful coaching cue (Claude).' }),
      audienceNote: Type.String({ description: 'One line tying the delivery to the target audience (Claude).' }),
    }),
    fullBreakdown: Type.Array(SegmentBreakdown, {
      description: 'Per-segment breakdown of the mistakes made, one entry per segment (Claude).',
    }),
  }),
  previousData: Type.Object({
    segments: Type.Array(Segment),
    intent: Intent,
  }),
});
export type AnalyzeDeliveryResult = Static<typeof AnalyzeDeliveryResult>;
