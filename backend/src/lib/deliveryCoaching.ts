import type { Intent } from '../schemas/intent.js';
import { claude } from '../services/claude.js';

/**
 * Natural-language delivery coaching for POST /api/v1/analyze-delivery.
 *
 * This is the ONLY place Claude is involved in the audio-analysis endpoint, and it is strictly
 * text: the server hands Claude the already-computed numbers (Claude never sees the audio) + the
 * chosen intent + the script, and Claude writes the verdict and coaching prose. It never produces
 * or restates numbers — those are the server's job. Mirrors deliveryPlan.ts: a real Claude path
 * plus a deterministic stub for the no-key/failure case.
 */

export interface CoachingInput {
  /** Overall delivery-match score (0-100), server-computed. */
  score: number;
  pitchMatch: number;
  paceScore: number;
  actualWpm: number;
  targetWpm: number;
  paceVerdict: string;
  /** Measured liveliness, 0-1. */
  energyMeasured: number;
  targetEnergyLabel: 'low' | 'medium' | 'high';
  intent: Intent;
  /** The script text (segment texts joined), for context. */
  scriptSummary: string;
}

export interface Coaching {
  verdict: string;
  primary: string;
  audienceNote: string;
}

const COACHING_SCHEMA = {
  type: 'object',
  additionalProperties: false,
  properties: {
    verdict: { type: 'string', description: 'One punchy sentence: how the delivery compared to what they wanted.' },
    primary: { type: 'string', description: 'The single most useful, specific coaching cue.' },
    audienceNote: { type: 'string', description: 'One line tying the delivery to the target audience.' },
  },
  required: ['verdict', 'primary', 'audienceNote'],
} as const;

const SYSTEM_PROMPT = [
  'You are a delivery coach for a karaoke-style short-form video app. The creator recorded',
  'themselves performing a script, and the app has ALREADY measured their delivery: a pitch-match',
  'score, a pace score with actual vs. target words-per-minute, and an energy estimate. You are',
  'given those numbers plus the delivery intent the creator chose and the script.',
  '',
  'Write short, specific, encouraging coaching that compares what they did to what they wanted:',
  '- verdict: one punchy sentence (the headline reaction).',
  '- primary: the single most useful cue — reference concrete words/moments from the script.',
  '- audienceNote: one line connecting the delivery to the target audience.',
  '',
  "Do NOT restate or invent any numeric scores or WPM — the app already shows those. Keep it",
  'directional and motivating, never harsh. Return only the JSON described by the schema.',
].join('\n');

/** Real path: Claude writes the prose from the measured numbers + intent + script. */
export async function generateDeliveryCoaching(input: CoachingInput): Promise<Coaching> {
  return claude.generateJSON<Coaching>({
    system: SYSTEM_PROMPT,
    prompt: buildUserPrompt(input),
    schema: COACHING_SCHEMA,
  });
}

/** STUB: deterministic prose templated from the numbers, so the endpoint runs without an API key. */
export function buildDeliveryCoaching(input: CoachingInput): Coaching {
  const emotions = input.intent.deliveryEmotion.join(' and ');
  const audience = input.intent.audience[0] ?? 'your audience';

  const verdict =
    input.score >= 80
      ? `Landed close to the ${emotions} delivery you wanted`
      : input.score >= 60
        ? `Came out flatter than the ${emotions} delivery you wanted`
        : `Didn't quite match the ${emotions} energy you were going for`;

  const paceCue = input.paceVerdict.includes('slow')
    ? 'Pick the pace up, especially into the hook.'
    : input.paceVerdict.includes('fast')
      ? 'Ease off the pace so the key lines land.'
      : 'Your pace was on target — keep that.';

  return {
    verdict,
    primary: `You picked ${emotions} for this one. ${paceCue} Lift your pitch on the moments that carry the message.`,
    audienceNote: `For a ${audience} audience, a confident, punchy delivery into the hook usually lands best.`,
  };
}

function buildUserPrompt(input: CoachingInput): string {
  const payload = {
    scores: {
      overall: input.score,
      pitchMatch: input.pitchMatch,
      pace: input.paceScore,
      actualWpm: input.actualWpm,
      targetWpm: input.targetWpm,
      paceVerdict: input.paceVerdict,
      measuredEnergy: input.energyMeasured,
      targetEnergy: input.targetEnergyLabel,
    },
    intent: input.intent,
    script: input.scriptSummary,
  };
  return `Measured delivery + chosen intent (JSON):\n${JSON.stringify(payload)}`;
}
