import Fastify, { type FastifyInstance } from 'fastify';
import type { TypeBoxTypeProvider } from '@fastify/type-provider-typebox';
import sensible from '@fastify/sensible';
import cors from '@fastify/cors';
import { config } from './config.js';
import swaggerPlugin from './plugins/swagger.js';
import postgresPlugin from './plugins/postgres.js';
import multipartPlugin from './plugins/multipart.js';
import healthRoutes from './routes/health.js';
import intentRoutes from './routes/intent.js';
import analyzeRoutes from './routes/analyze.js';
import analyzeDeliveryRoutes from './routes/analyzeDelivery.js';
import demoRoutes from './routes/demo.js';
import scoreRoutes from './routes/score.js';

/**
 * Builds the Fastify app (plugins + routes) without starting the listener, so it can be
 * reused by server.ts and by tests. TypeBox type provider gives us schema-derived types
 * on req.body / req.params.
 */
export async function buildApp(): Promise<FastifyInstance> {
  const app = Fastify({
    logger: config.isDev
      ? { level: config.logLevel, transport: { target: 'pino-pretty' } }
      : { level: config.logLevel },
    // The multipart `audio` field is deliberately `format: 'binary'` with no `type` (see
    // schemas/deliveryAnalysis.ts) so ajv accepts the uploaded Buffer. That trips ajv's
    // strictTypes lint ("missing type for keyword format"); disable just that one check.
    ajv: { customOptions: { strictTypes: false } },
  }).withTypeProvider<TypeBoxTypeProvider>();

  // Cross-cutting plugins.
  await app.register(sensible); // reply.notFound(), httpErrors, etc.
  await app.register(cors, { origin: true });
  await app.register(swaggerPlugin);
  await app.register(multipartPlugin); // multipart/form-data body parsing (audio upload)
  await app.register(postgresPlugin); // decorates app.pg (pooled connection to Neon)

  // Routes.
  await app.register(healthRoutes);
  await app.register(
    async (api) => {
      await api.register(intentRoutes);
      await api.register(analyzeRoutes);
      await api.register(analyzeDeliveryRoutes);
      await api.register(demoRoutes);
      await api.register(scoreRoutes);
    },
    { prefix: '/api/v1' },
  );

  return app;
}
