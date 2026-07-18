import type { FastifyPluginAsyncTypebox } from '@fastify/type-provider-typebox';
import { Type } from '@sinclair/typebox';
import { TypeCompiler } from '@sinclair/typebox/compiler';
import { AnalyzeDeliveryBody, AnalyzeDeliveryResult } from '../schemas/deliveryAnalysis.js';
import { Segment } from '../schemas/analyze.js';
import { Intent } from '../schemas/intent.js';
import { ErrorResponse } from '../schemas/common.js';
import { computeDeliveryAnalysis } from '../lib/deliveryAnalysis.js';
import { AudioDecodeError, AudioValidationError } from '../lib/audioFeatures.js';
import { buildDeliveryCoaching, generateDeliveryCoaching, type Coaching, type CoachingInput } from '../lib/deliveryCoaching.js';
import { claude } from '../services/claude.js';

/**
 * POST /api/v1/analyze-delivery
 * The third step: the creator uploads their recording + the plan's segments + chosen intent. The
 * server decodes the WAV and extracts pitch/energy/pace (src/lib/audioFeatures.ts), scores it
 * (src/lib/scoring.ts), and Claude writes the coaching prose (stub fallback when AI_API_KEY is
 * unset). Multipart: `segments`/`intent` arrive as JSON strings and are validated here against the
 * existing Segment/Intent schemas. See docs/04-voice-analysis.md and docs/05-backend-api-design.md.
 */

// Compiled once; the multipart body types the JSON fields as strings, so we validate them here.
const SegmentsCheck = TypeCompiler.Compile(Type.Array(Segment));
const IntentCheck = TypeCompiler.Compile(Intent);

const analyzeDeliveryRoutes: FastifyPluginAsyncTypebox = async (app) => {
  const parseJsonField = <T>(raw: string, check: { Check: (value: unknown) => boolean }, name: string): T => {
    let parsed: unknown;
    try {
      parsed = JSON.parse(raw);
    } catch {
      throw app.httpErrors.badRequest(`Field "${name}" is not valid JSON.`);
    }
    if (!check.Check(parsed)) {
      throw app.httpErrors.badRequest(`Field "${name}" does not match the expected schema.`);
    }
    return parsed as T;
  };

  app.post(
    '/analyze-delivery',
    {
      schema: {
        tags: ['analysis'],
        consumes: ['multipart/form-data'],
        summary: 'Analyze a recording against a delivery plan (server DSP + Claude coaching).',
        description:
          'Upload the recording (WAV, 16 kHz mono preferred) plus the plan segments and chosen intent. ' +
          'The server extracts F0/RMS/pace from the audio and scores pitch & pace; Claude writes the ' +
          'verdict and coaching prose (stub fallback when AI_API_KEY is unset). segments/intent are ' +
          'JSON-encoded form fields.',
        body: AnalyzeDeliveryBody,
        response: { 200: AnalyzeDeliveryResult, 400: ErrorResponse, 415: ErrorResponse },
      },
    },
    async (req) => {
      const segments = parseJsonField<Segment[]>(req.body.segments, SegmentsCheck, 'segments');
      const intent = parseJsonField<Intent>(req.body.intent, IntentCheck, 'intent');

      let source: 'claude' | 'stub' = 'stub';
      const coach = async (input: CoachingInput): Promise<Coaching> => {
        if (claude.isConfigured()) {
          try {
            const coaching = await generateDeliveryCoaching(input);
            source = 'claude';
            return coaching;
          } catch (err) {
            req.log.warn({ err }, 'Claude coaching failed; using deterministic stub');
          }
        }
        return buildDeliveryCoaching(input);
      };

      try {
        // req.body.audio is a Buffer at runtime (multipart keyValues); the type provider doesn't
        // narrow Type.Unsafe<Buffer>, so assert it here.
        const audio = req.body.audio as Buffer;
        const result = await computeDeliveryAnalysis(audio, segments, intent, coach);
        req.log.info({ segments: segments.length, source }, 'analyzed delivery');
        return result;
      } catch (err) {
        if (err instanceof AudioDecodeError) throw app.httpErrors.unsupportedMediaType(err.message);
        if (err instanceof AudioValidationError) throw app.httpErrors.badRequest(err.message);
        throw err;
      }
    },
  );
};

export default analyzeDeliveryRoutes;
