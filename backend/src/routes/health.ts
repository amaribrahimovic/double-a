import { Type } from '@sinclair/typebox';
import type { FastifyPluginAsyncTypebox } from '@fastify/type-provider-typebox';

const healthRoutes: FastifyPluginAsyncTypebox = async (app) => {
  app.get(
    '/health',
    {
      schema: {
        tags: ['system'],
        summary: 'Liveness probe.',
        response: {
          200: Type.Object({
            status: Type.Literal('ok'),
            uptime: Type.Number({ description: 'Process uptime in seconds.' }),
            timestamp: Type.String(),
          }),
        },
      },
    },
    async () => ({
      status: 'ok' as const,
      uptime: process.uptime(),
      timestamp: new Date().toISOString(),
    }),
  );

  app.get(
    '/health/db',
    {
      schema: {
        tags: ['system'],
        summary: 'Postgres connectivity check.',
        description: 'Runs `SELECT now()` against Neon to confirm the database is reachable.',
        response: {
          200: Type.Object({
            status: Type.Literal('ok'),
            now: Type.String({ description: 'Database server time.' }),
          }),
          503: Type.Object({
            status: Type.Literal('error'),
            message: Type.String(),
          }),
        },
      },
    },
    async (_req, reply) => {
      try {
        const { rows } = await app.pg.query<{ now: Date }>('select now() as now');
        return { status: 'ok' as const, now: rows[0].now.toISOString() };
      } catch (err) {
        app.log.error(err, 'database health check failed');
        return reply.code(503).send({
          status: 'error' as const,
          message: 'Database unreachable.',
        });
      }
    },
  );
};

export default healthRoutes;
