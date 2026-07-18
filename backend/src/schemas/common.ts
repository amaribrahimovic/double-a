import { Type, type Static } from '@sinclair/typebox';

/**
 * Error body shape produced by @fastify/sensible (reply.notFound(), etc.) and by
 * Fastify's default error handler. Declared so Swagger can document error responses.
 */
export const ErrorResponse = Type.Object({
  statusCode: Type.Integer(),
  error: Type.String(),
  message: Type.String(),
});
export type ErrorResponse = Static<typeof ErrorResponse>;
