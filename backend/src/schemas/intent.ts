import { Type, type Static } from '@sinclair/typebox';

/**
 * Schemas for POST /api/v1/intent — the FIRST step called from the app.
 *
 * The creator submits a script and a shouldModify flag. When shouldModify is true, Claude
 * fixes only the grammar (never the content); when false, the script is returned unchanged.
 * Claude then suggests a delivery "intent" profile the creator picks from. See
 * docs/05-backend-api-design.md.
 *
 * As with the other schemas here: no $id (inlined into the route), TypeBox doing
 * validation + OpenAPI + TS types via Static<>.
 */

/**
 * A ranked list of AI suggestions. Index 0 is the single best recommendation; the rest are
 * ordered most- to least-recommended. The AI returns up to 4 options.
 */
const IntentOptions = Type.Array(Type.String(), {
  minItems: 1,
  maxItems: 4,
  description: 'AI-suggested options, best-first (index 0 is the top recommendation).',
});

export const Intent = Type.Object({
  deliveryEmotion: IntentOptions,
  evokedEmotion: IntentOptions,
  audience: IntentOptions,
  energy: Type.Number({
    minimum: 0,
    maximum: 1,
    description: 'Overall energy of the delivery, from 0 (calm/low) to 1 (high/intense).',
  }),
});
export type Intent = Static<typeof Intent>;

export const IntentBody = Type.Object({
  script: Type.String({ minLength: 1, maxLength: 5000, description: "The creator's script." }),
  shouldModify: Type.Boolean({
    description:
      'If true, AI corrects ONLY the grammar of the script (not the wording or content). ' +
      'If false, the script is returned exactly as submitted.',
  }),
});
export type IntentBody = Static<typeof IntentBody>;

export const IntentResult = Type.Object({
  script: Type.String({
    description: 'The script — grammar-corrected when shouldModify is true, otherwise unchanged.',
  }),
  intent: Intent,
});
export type IntentResult = Static<typeof IntentResult>;
