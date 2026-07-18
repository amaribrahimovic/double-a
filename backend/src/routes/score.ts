import type { FastifyPluginAsyncTypebox } from '@fastify/type-provider-typebox';
import { ScoreBody, ScoreParams, ScoreResult } from '../schemas/score.js';
import { ErrorResponse } from '../schemas/common.js';
import { attemptStore } from '../lib/attemptStore.js';
import { average, round2, scorePace, scorePitch } from '../lib/scoring.js';

// Objective signals are weighted higher than the (fuzzy) emotion pass. See docs/02 §4.
const PITCH_WEIGHT = 0.6;
const PACE_WEIGHT = 0.4;

/**
 * POST /api/v1/attempts/:attemptId/score
 * Compares the on-device measured metrics against the stored delivery plan and returns a
 * combined score. The emotion block is a stub — see docs/04-voice-analysis.md for wiring it up.
 */
const scoreRoutes: FastifyPluginAsyncTypebox = async (app) => {
  app.post(
    '/attempts/:attemptId/score',
    {
      schema: {
        tags: ['analysis'],
        summary: 'Score a recording against the stored delivery plan.',
        description:
          'Retrieves the plan by attemptId, scores pitch (shape) and pace (duration) per segment, ' +
          'and returns a stubbed emotion block. Production adds an audio upload + multimodal pass.',
        params: ScoreParams,
        body: ScoreBody,
        response: { 200: ScoreResult, 404: ErrorResponse },
      },
    },
    async (req, reply) => {
      const plan = attemptStore.get(req.params.attemptId);
      if (!plan) {
        return reply.notFound('Unknown attemptId — call POST /api/v1/analyze first.');
      }

      const targetById = new Map(plan.segments.map((s) => [s.id, s]));

      const perSegment = req.body.segments.map((seg) => {
        const target = targetById.get(seg.id);
        if (!target) return { id: seg.id, pitchScore: 0, paceScore: 0 };
        // The per-word target pitches form the segment's target contour to compare shape against.
        const targetContour = target.words.map((w) => w.hz);
        return {
          id: seg.id,
          pitchScore: scorePitch(targetContour, seg.measuredPitchContour),
          paceScore: scorePace(target.endMs - target.startMs, seg.actualDurationMs),
        };
      });

      const pitchScore = round2(average(perSegment.map((s) => s.pitchScore)));
      const paceScore = round2(average(perSegment.map((s) => s.paceScore)));
      const overallScore = round2(PITCH_WEIGHT * pitchScore + PACE_WEIGHT * paceScore);

      return {
        attemptId: plan.attemptId,
        pitchScore,
        paceScore,
        overallScore,
        emotion: {
          // TODO: run the async emotion pass here (audio-native LLM, or extracted acoustic
          // features + Claude, or a dedicated SER model). detectedEmotion + feedback come from it.
          status: 'pending' as const,
          // The creator's top chosen delivery emotion is the target this pass scores against.
          intendedEmotion: plan.intent.deliveryEmotion[0],
        },
        perSegment,
      };
    },
  );
};

export default scoreRoutes;
