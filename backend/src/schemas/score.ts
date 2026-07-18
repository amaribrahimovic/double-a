import { Type, type Static } from '@sinclair/typebox';

/**
 * Schemas for POST /api/v1/attempts/:attemptId/score.
 *
 * The boilerplate accepts on-device measured metrics as JSON (not the audio file yet)
 * so the attempt-ID handoff and objective scoring are demonstrated with clean Swagger.
 * Production adds a multipart audio upload for the emotion pass. See docs/05-backend-api-design.md.
 */

export const ScoreParams = Type.Object({
  attemptId: Type.String(),
});
export type ScoreParams = Static<typeof ScoreParams>;

export const ScoreBody = Type.Object({
  segments: Type.Array(
    Type.Object({
      id: Type.Integer({ minimum: 0 }),
      measuredPitchContour: Type.Array(Type.Number(), {
        description: 'F0 (Hz) the app measured for this segment (per frame or resampled).',
      }),
      actualDurationMs: Type.Integer({ minimum: 0, description: 'How long the user actually took on this segment.' }),
      meanRms: Type.Optional(Type.Number({ description: 'Mean loudness/energy for this segment.' })),
    }),
    { minItems: 1 },
  ),
});
export type ScoreBody = Static<typeof ScoreBody>;

const SegmentScore = Type.Object({
  id: Type.Integer(),
  pitchScore: Type.Number({ description: '0-100, how well the pitch shape matched.' }),
  paceScore: Type.Number({ description: '0-100, how close the duration was to target.' }),
});

export const ScoreResult = Type.Object({
  attemptId: Type.String(),
  pitchScore: Type.Number({ description: '0-100 aggregate pitch score.' }),
  paceScore: Type.Number({ description: '0-100 aggregate pace score.' }),
  overallScore: Type.Number({ description: 'Weighted combined score (objective signals weighted higher).' }),
  emotion: Type.Object({
    status: Type.Union([Type.Literal('pending'), Type.Literal('done'), Type.Literal('skipped')], {
      description: '`pending` in the boilerplate — the async multimodal pass is not wired up yet.',
    }),
    intendedEmotion: Type.String({ description: 'The target from the stored delivery plan.' }),
    detectedEmotion: Type.Optional(Type.String()),
    feedback: Type.Optional(Type.String({ description: 'Natural-language coaching from the emotion pass.' })),
  }),
  perSegment: Type.Array(SegmentScore),
});
export type ScoreResult = Static<typeof ScoreResult>;
