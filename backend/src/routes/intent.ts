import type { FastifyPluginAsyncTypebox } from '@fastify/type-provider-typebox';
import { IntentBody, IntentResult } from '../schemas/intent.js';
import { buildScriptIntent, generateScriptIntent } from '../lib/scriptIntent.js';
import { claude } from '../services/claude.js';

/**
 * POST /api/v1/intent
 * The first step from the app: the creator submits a script and a shouldModify flag. When
 * shouldModify is true Claude grammar-corrects the script (content untouched); when false it's
 * returned unchanged. Claude also suggests a delivery intent — up to 4 ranked options each for
 * deliveryEmotion / evokedEmotion / audience (best-first) plus an energy level.
 *
 * Uses the Claude service when AI_API_KEY is set, falling back to a deterministic stub otherwise
 * (or if the call fails), so the endpoint always returns a valid result. See docs/05.
 */
const intentRoutes: FastifyPluginAsyncTypebox = async (app) => {
  app.post(
    '/intent',
    {
      schema: {
        tags: ['scripting'],
        summary: 'Grammar-check a script (optional) and suggest a delivery intent.',
        description:
          'shouldModify=true grammar-corrects the script (never the content); false returns it ' +
          'unchanged. Returns up to 4 ranked options each for deliveryEmotion, evokedEmotion, and ' +
          'audience (index 0 = top recommendation), plus a 0–1 energy level. Falls back to a ' +
          'deterministic stub when AI_API_KEY is unset.',
        body: IntentBody,
        response: { 200: IntentResult },
      },
    },
    async (req) => {
      let result: IntentResult;
      let source: 'claude' | 'stub' = 'stub';

      if (claude.isConfigured()) {
        try {
          result = await generateScriptIntent(req.body);
          source = 'claude';
        } catch (err) {
          req.log.warn({ err }, 'Claude intent generation failed; using deterministic stub');
          result = buildScriptIntent(req.body);
        }
      } else {
        result = buildScriptIntent(req.body);
      }

      req.log.info({ shouldModify: req.body.shouldModify, source }, 'built script intent');
      return result;
    },
  );
};

export default intentRoutes;
