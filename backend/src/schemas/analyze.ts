import { Type, type Static } from '@sinclair/typebox';

/**
 * Schemas for POST /api/v1/analyze — the delivery plan.
 * These TypeBox schemas do triple duty: request/response validation, OpenAPI docs,
 * and TypeScript types (via Static<>). See docs/03-ai-response-schema.md.
 *
 * Note: no $id is set — the schemas are inlined into the route schemas rather than
 * registered with fastify.addSchema(), which keeps ajv from tripping over duplicate ids.
 */

const Level = Type.Union([Type.Literal('low'), Type.Literal('medium'), Type.Literal('high')]);

export const Segment = Type.Object({
  id: Type.Integer({ minimum: 0 }),
  text: Type.String(),
  startMs: Type.Integer({ minimum: 0, description: 'Computed on the server from word count and targetWpm.' }),
  endMs: Type.Integer({ minimum: 0 }),
  emphasis: Level,
  targetPitchContour: Type.Array(Type.Number(), {
    description: 'Coarse Hz shape the user traces across this segment.',
  }),
  pauseAfterMs: Type.Integer({ minimum: 0 }),
});
export type Segment = Static<typeof Segment>;

export const IntendedDelivery = Type.Object({
  primaryEmotion: Type.String({ description: 'Target emotion the emotion pass scores against.' }),
  energy: Level,
  notes: Type.String(),
  emphasisSegments: Type.Array(Type.Integer({ minimum: 0 }), {
    description: 'Segment ids that should carry the most emphasis.',
  }),
});
export type IntendedDelivery = Static<typeof IntendedDelivery>;

export const DeliveryPlan = Type.Object({
  attemptId: Type.String({ description: 'Ties this plan to the later scoring call.' }),
  correctedTranscript: Type.String(),
  language: Type.String(),
  delivery: Type.Object({
    targetWpm: Type.Integer(),
    toneLabel: Type.String(),
    pitch: Type.Object({
      baseHz: Type.Number(),
      minHz: Type.Number(),
      maxHz: Type.Number(),
    }),
  }),
  intendedDelivery: IntendedDelivery,
  segments: Type.Array(Segment),
});
export type DeliveryPlan = Static<typeof DeliveryPlan>;

export const AnalyzeBody = Type.Object({
  transcript: Type.String({ minLength: 1, maxLength: 5000 }),
  language: Type.Optional(Type.String({ default: 'en' })),
  targetWpm: Type.Optional(
    Type.Integer({ minimum: 60, maximum: 300, default: 150, description: 'Words per minute to pace to.' }),
  ),
});
export type AnalyzeBody = Static<typeof AnalyzeBody>;
