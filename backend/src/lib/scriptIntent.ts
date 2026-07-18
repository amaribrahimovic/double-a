import type { Intent, IntentBody, IntentResult } from '../schemas/intent.js';
import { claude } from '../services/claude.js';

/**
 * Script grammar-check + delivery-intent suggestion for POST /api/v1/intent (docs/05).
 *
 * Two paths, one output schema:
 *   - generateScriptIntent(): real Claude call. Optionally grammar-corrects the script (never
 *     the content) and suggests up to 4 ranked options per intent field, best-first.
 *   - buildScriptIntent(): deterministic stub, used when AI_API_KEY is unset or the Claude
 *     call fails, so the endpoint stays runnable.
 */

const MAX_OPTIONS = 4;

/** What Claude returns; the server then enforces the flag, the option cap, and the energy range. */
interface IntentDraft {
  script: string;
  intent: Intent;
}

/** JSON Schema for the structured Claude response. */
const INTENT_SCHEMA = {
  type: 'object',
  additionalProperties: false,
  properties: {
    script: { type: 'string' },
    intent: {
      type: 'object',
      additionalProperties: false,
      properties: {
        deliveryEmotion: { type: 'array', items: { type: 'string' } },
        evokedEmotion: { type: 'array', items: { type: 'string' } },
        audience: { type: 'array', items: { type: 'string' } },
        energy: { type: 'number' },
      },
      required: ['deliveryEmotion', 'evokedEmotion', 'audience', 'energy'],
    },
  },
  required: ['script', 'intent'],
} as const;

const SYSTEM_PROMPT = [
  'You are a scripting and delivery assistant for a short-form video app (TikTok / Reels /',
  'Shorts). You receive a creator\'s spoken-word script.',
  '',
  'Task 1 — script:',
  '- If correctGrammar is true: fix ONLY grammar, spelling, and punctuation. Do NOT change the',
  '  wording, meaning, tone, slang, structure, or content — preserve the creator\'s voice exactly.',
  '- If correctGrammar is false: return the script exactly as provided, unchanged.',
  '',
  'Task 2 — intent: analyze the script and suggest a delivery-intent profile:',
  '- deliveryEmotion: how the creator should perform it (their delivered emotion).',
  '- evokedEmotion: what the viewer should feel while watching.',
  '- audience: who this content is for.',
  '- energy: the overall energy of the delivery, a float from 0 (calm/low) to 1 (high/intense).',
  '',
  'For deliveryEmotion, evokedEmotion, and audience, return EXACTLY 4 options each, ordered from',
  'most- to least-recommended — the single best fit MUST be first. Use short, lowercase labels',
  '(e.g. "playful", "confident", "curious", "gen-z", "millennials").',
  '',
  'Return only the JSON described by the schema.',
].join('\n');

/**
 * Real path: ask Claude for the grammar pass + intent, then enforce the flag, cap options at 4,
 * and clamp energy. Throws if the Claude call fails; the route decides whether to fall back.
 */
export async function generateScriptIntent(body: IntentBody): Promise<IntentResult> {
  const draft = await claude.generateJSON<IntentDraft>({
    system: SYSTEM_PROMPT,
    prompt: buildUserPrompt(body),
    schema: INTENT_SCHEMA,
  });
  return finalize(body, draft);
}

/**
 * STUB. Deterministic grammar tidy + fixed intent suggestions, so the endpoint runs without an
 * API key. Same output schema as generateScriptIntent().
 */
export function buildScriptIntent(body: IntentBody): IntentResult {
  return {
    script: body.shouldModify ? tidyGrammar(body.script) : body.script,
    intent: {
      deliveryEmotion: ['confident', 'playful', 'warm', 'energetic'],
      evokedEmotion: ['curious', 'amused', 'inspired', 'entertained'],
      audience: ['gen-z', 'millennials', 'general', 'creators'],
      energy: 0.7,
    },
  };
}

/** Enforce the shouldModify flag, cap each option list at 4 (best-first preserved), clamp energy. */
function finalize(body: IntentBody, draft: IntentDraft): IntentResult {
  return {
    script: body.shouldModify ? draft.script.trim() : body.script,
    intent: {
      deliveryEmotion: draft.intent.deliveryEmotion.slice(0, MAX_OPTIONS),
      evokedEmotion: draft.intent.evokedEmotion.slice(0, MAX_OPTIONS),
      audience: draft.intent.audience.slice(0, MAX_OPTIONS),
      energy: clampEnergy(draft.intent.energy),
    },
  };
}

function buildUserPrompt(body: IntentBody): string {
  return [`correctGrammar: ${body.shouldModify}`, 'Script:', '"""', body.script, '"""'].join('\n');
}

/** Keep energy a sane 0–1 value with 2-decimal precision; fall back to 0.7 if the model drifts. */
function clampEnergy(value: number): number {
  if (!Number.isFinite(value)) return 0.7;
  return Math.round(Math.min(1, Math.max(0, value)) * 100) / 100;
}

/** Trivial deterministic "grammar" pass for the stub: collapse whitespace, capitalize, end-stop. */
function tidyGrammar(script: string): string {
  const trimmed = script.replace(/\s+/g, ' ').trim();
  if (!trimmed) return trimmed;
  const capitalized = trimmed[0].toUpperCase() + trimmed.slice(1);
  return /[.!?]$/.test(capitalized) ? capitalized : `${capitalized}.`;
}
