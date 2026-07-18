import type { FastifyPluginAsyncTypebox } from '@fastify/type-provider-typebox';
import { Type } from '@sinclair/typebox';
import { DeliveryPlan } from '../schemas/analyze.js';
import { ErrorResponse } from '../schemas/common.js';
import { elevenlabs } from '../services/elevenlabs.js';
import { getDemo } from '../lib/demoAudio.js';

/**
 * POST /api/v1/demo
 * Takes a delivery plan and returns an audio DEMO (MP3) of how the script should be performed —
 * a reference read the creator can listen to before recording. Claude marks up the script with
 * performance cues (pauses, emphasis); the server derives voice settings from the intent/pace and
 * synthesizes with ElevenLabs (src/services/elevenlabs.ts). The audio is cached by attemptId.
 *
 * Unlike the Claude steps there is no audio stub: without ELEVENLABS_API_KEY this returns 503.
 * See docs/05-backend-api-design.md.
 */
const demoRoutes: FastifyPluginAsyncTypebox = async (app) => {
  app.post(
    '/demo',
    {
      schema: {
        tags: ['demo'],
        summary: 'Generate a spoken demo of the delivery plan (ElevenLabs TTS).',
        description:
          'Body is the delivery plan (same shape POST /api/v1/analyze returns). Returns audio/mpeg — ' +
          'a demo read directed from the intent + emphasis. Cached by attemptId. Returns 503 if ' +
          'ELEVENLABS_API_KEY is unset, 502 if synthesis fails.',
        body: DeliveryPlan,
        produces: ['audio/mpeg'],
        response: {
          // 200 is raw audio bytes. Fastify sends a Buffer without JSON-serializing it; the
          // binary schema is only for the reply type + Swagger docs.
          200: Type.Unsafe<Buffer>({ type: 'string', format: 'binary', description: 'MP3 audio (audio/mpeg).' }),
          400: ErrorResponse,
          502: ErrorResponse,
          503: ErrorResponse,
        },
      },
    },
    async (req, reply) => {
      if (!elevenlabs.isConfigured()) {
        throw app.httpErrors.serviceUnavailable(
          'ELEVENLABS_API_KEY is not set — the demo endpoint needs an ElevenLabs key (see .env.example).',
        );
      }

      let result;
      try {
        result = await getDemo(req.body, (err) =>
          req.log.warn({ err }, 'Claude script direction failed; using deterministic markup'),
        );
      } catch (err) {
        req.log.error({ err }, 'ElevenLabs synthesis failed');
        const reason = elevenLabsReason(err);
        throw app.httpErrors.badGateway(
          reason ? `Text-to-speech failed: ${reason}` : 'Text-to-speech generation failed. Please try again.',
        );
      }

      req.log.info(
        {
          attemptId: req.body.attemptId,
          bytes: result.audio.length,
          cached: result.cached,
          direction: result.directionSource,
        },
        'generated delivery demo',
      );
      return reply.type('audio/mpeg').send(result.audio);
    },
  );
};

/** Pull a concise, actionable reason out of an ElevenLabs SDK error (e.g. payment/voice issues). */
function elevenLabsReason(err: unknown): string | undefined {
  if (typeof err !== 'object' || err === null) return undefined;
  const body = (err as { body?: unknown }).body;
  if (typeof body === 'object' && body !== null) {
    const detail = (body as { detail?: unknown }).detail;
    if (typeof detail === 'object' && detail !== null && typeof (detail as { message?: unknown }).message === 'string') {
      return (detail as { message: string }).message;
    }
    if (typeof detail === 'string') return detail;
  }
  return undefined;
}

export default demoRoutes;
