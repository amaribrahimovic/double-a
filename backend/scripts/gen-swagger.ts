import { writeFileSync } from 'node:fs';
import { fileURLToPath } from 'node:url';
import { dirname, resolve } from 'node:path';
import { buildApp } from '../src/app.js';

/**
 * Generates a static swagger.json from the live Fastify instance so it always matches the
 * actual route/TypeBox schemas. Run: `npx tsx scripts/gen-swagger.ts`.
 */
const app = await buildApp();
await app.ready();

const spec = app.swagger();
const outPath = resolve(dirname(fileURLToPath(import.meta.url)), '..', 'swagger.json');
writeFileSync(outPath, JSON.stringify(spec, null, 2) + '\n');

await app.close();
console.log(`Wrote ${outPath}`);
