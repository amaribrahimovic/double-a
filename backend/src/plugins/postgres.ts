import fp from 'fastify-plugin';
import fastifyPostgres from '@fastify/postgres';
import { DATABASE_URL } from '../db/connection.js';

/**
 * Registers @fastify/postgres, which manages a pooled `pg` connection to Neon and decorates
 * the instance with `fastify.pg` (`fastify.pg.query`, `fastify.pg.pool`, `fastify.pg.connect`).
 * The pool is closed automatically on app shutdown.
 *
 * SSL: the connection string carries `sslmode=require`, which `pg` verifies against the system
 * CA store (Neon uses publicly-trusted certs), so no extra ssl config is needed.
 */
export default fp(
  async (app) => {
    await app.register(fastifyPostgres, {
      connectionString: DATABASE_URL,
    });
  },
  { name: 'postgres' },
);
