import fp from 'fastify-plugin';
import multipart from '@fastify/multipart';

/**
 * Registers @fastify/multipart so routes can accept `multipart/form-data` (used by
 * POST /api/v1/analyze-delivery for the audio upload).
 *
 * `attachFieldsToBody: 'keyValues'` populates `request.body` from the form: file fields arrive as
 * Buffers and text fields as strings, so a TypeBox body schema drives validation + Swagger like
 * every other route. The companion `ajvFilePlugin` (registered on the ajv instance in app.ts,
 * which must happen at construction) teaches ajv the `isFile` keyword.
 */
export default fp(
  async (app) => {
    await app.register(multipart, {
      attachFieldsToBody: 'keyValues',
      limits: {
        fileSize: 10 * 1024 * 1024, // 10 MB — TikTok-length clips are well under this
        files: 1,
        fields: 5,
        parts: 10,
      },
    });
  },
  { name: 'multipart' },
);
