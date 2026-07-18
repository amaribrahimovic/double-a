import type { FastifyPluginAsyncTypebox } from '@fastify/type-provider-typebox';
import { AnalyzeBody, DeliveryPlan } from '../schemas/analyze.js';
import { buildDeliveryPlan, generateDeliveryPlan } from '../lib/deliveryPlan.js';
import { attemptStore } from '../lib/attemptStore.js';
import { claude } from '../services/claude.js';

/**
 * POST /api/v1/analyze
 * Transcript -> delivery plan. Uses the Claude service when AI_API_KEY is configured,
 * falling back to the deterministic stub if it isn't (or if the call fails), so the
 * endpoint always returns a valid plan. Mints an attemptId and stores the plan (including
 * the intendedDelivery target) so the later scoring call can compare against it.
 * See docs/03-ai-response-schema.md.
 */
const analyzeRoutes: FastifyPluginAsyncTypebox = async (app) => {
  app.post(
    '/analyze',
    {
      schema: {
        tags: ['analysis'],
        summary: 'Analyze a transcript and return a karaoke delivery plan.',
        description:
          'Claude produces the corrected transcript, per-segment emphasis/pitch, and the ' +
          'intendedDelivery profile (src/services/claude.ts); timing (startMs/endMs) is computed ' +
          'server-side from word counts and targetWpm. Falls back to a deterministic stub when ' +
          'AI_API_KEY is unset.',
        body: AnalyzeBody,
        response: { 200: DeliveryPlan },
      },
    },
    async (req) => {
      let plan: DeliveryPlan;
      let source: 'claude' | 'stub' = 'stub';

      if (claude.isConfigured()) {
        try {
          plan = await generateDeliveryPlan(req.body);
          source = 'claude';
        } catch (err) {
          req.log.warn({ err }, 'Claude delivery-plan generation failed; using deterministic stub');
          plan = buildDeliveryPlan(req.body);
        }
      } else {
        plan = buildDeliveryPlan(req.body);
      }

      attemptStore.save(plan);
      req.log.info(
        { attemptId: plan.attemptId, segments: plan.segments.length, source },
        'built delivery plan',
      );
      return plan;
    },
  );
};

export default analyzeRoutes;
