import fp from 'fastify-plugin';
import swagger from '@fastify/swagger';
import swaggerUi from '@fastify/swagger-ui';
import { config } from '../config.js';

/**
 * Registers OpenAPI generation (@fastify/swagger) and the interactive UI (@fastify/swagger-ui).
 * Wrapped in fastify-plugin so it decorates the root instance (no encapsulation), which lets
 * routes registered afterward be picked up in the generated spec.
 *
 *   Interactive docs: GET /docs
 *   Raw OpenAPI JSON: GET /docs/json
 */
export default fp(
  async (app) => {
    await app.register(swagger, {
      openapi: {
        info: {
          title: 'Karaoke Delivery Coach API',
          description:
            'Transcript analysis and delivery scoring for the karaoke-style delivery-coaching app. ' +
            'See /docs in the repo for the design context.',
          version: '0.1.0',
        },
        servers: [{ url: `http://localhost:${config.port}` }],
        tags: [
          { name: 'system', description: 'Health and diagnostics.' },
          { name: 'scripting', description: 'Script grammar-check and delivery-intent suggestions.' },
          { name: 'analysis', description: 'Transcript analysis and delivery scoring.' },
          { name: 'demo', description: 'Text-to-speech demo of the delivery plan.' },
        ],
      },
    });

    await app.register(swaggerUi, {
      routePrefix: '/docs',
      uiConfig: { docExpansion: 'list', deepLinking: true },
    });
  },
  { name: 'swagger' },
);
