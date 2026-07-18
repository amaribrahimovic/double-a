import type { Intent } from '../schemas/intent.js';
import { claude } from '../services/claude.js';

/**
 * Natural-language delivery coaching for POST /api/v1/analyze-delivery.
 *
 * This is the ONLY place Claude is involved in the audio-analysis endpoint, and it is strictly
 * text: the server hands Claude the measured numbers (Claude never sees the audio) + the chosen
 * intent + the segments. Claude returns the **overall delivery-match score** (a holistic judgment
 * over those measurements) plus the verdict, coaching prose, and per-segment breakdown. The
 * objective sub-metrics (pitch/pace) stay server-measured. Mirrors deliveryPlan.ts: a real Claude
 * path plus a deterministic stub for the no-key/failure case.
 */

export interface CoachingInput {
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
  /** The plan segments (for the per-segment breakdown). */
  segments: Array<{ id: number; text: string; emphasis: 'low' | 'medium' | 'high' }>;
}

export interface SegmentBreakdown {
  id: number;
  text: string;
  mistakes: string[];
  note: string;
}

export interface Coaching {
  /** Overall delivery-match score 0-100 — Claude's holistic judgment (see the system prompt). */
  score: number;
  verdict: string;
  primary: string;
  audienceNote: string;
  fullBreakdown: SegmentBreakdown[];
}

const COACHING_SCHEMA = {
  type: 'object',
  additionalProperties: false,
  properties: {
    score: {
      type: 'integer',
      description: 'Overall delivery-match score, 0-100 — your holistic judgment of voice vs. intent.',
    },
    verdict: { type: 'string', description: 'One punchy sentence: how the delivery compared to what they wanted.' },
    primary: { type: 'string', description: 'The single most useful, specific coaching cue.' },
    audienceNote: { type: 'string', description: 'One line tying the delivery to the target audience.' },
    fullBreakdown: {
      type: 'array',
      description: 'One entry per segment (same id + text, in order): the mistakes made in it.',
      items: {
        type: 'object',
        additionalProperties: false,
        properties: {
          id: { type: 'integer' },
          text: { type: 'string' },
          mistakes: { type: 'array', items: { type: 'string' } },
          note: { type: 'string' },
        },
        required: ['id', 'text', 'mistakes', 'note'],
      },
    },
  },
  required: ['score', 'verdict', 'primary', 'audienceNote', 'fullBreakdown'],
} as const;

const SYSTEM_PROMPT = [
  'You are a delivery coach for a karaoke-style short-form video app. The creator recorded',
  'themselves performing a script; the app measured the delivery FROM THE AUDIO and gives you those',
  'measurements: a pitch-match score (0-100, how well the pitch contour matched the target), a pace',
  'score with the actual vs. target words-per-minute, and a measured energy/expressiveness value',
  '(0-1) alongside the energy the creator INTENDED. You also get the chosen intent and the segments.',
  '',
  'Produce:',
  '- score: the OVERALL delivery-match, an integer 0-100 — your honest, holistic judgment of how well',
  '  the delivered VOICE matched the INTENDED delivery (the chosen emotion and energy). Weigh the',
  '  energy/expressiveness match against the intent MOST heavily; pitch and pace matter less. A',
  '  technically-accurate but flat, low-energy read must NOT score high. Be discriminating and',
  '  realistic: most attempts land 40-75; reserve 85+ for a delivery that clearly nails the intended',
  '  energy and emotion; a flat or low-energy read against a high-energy intent belongs around 25-50',
  '  even when the pitch-match score is high.',
  '- verdict: one punchy sentence (the headline reaction).',
  '- primary: the single most useful cue — reference concrete words/moments from the script.',
  '- audienceNote: one line connecting the delivery to the target audience.',
  '- fullBreakdown: ONE entry per segment, in order, echoing that segment\'s exact id and text. For',
  '  each, list the specific mistakes made ("mistakes") and a one-line "note"; empty mistakes means',
  '  it was delivered well. Ground observations in the measurements and what the segment demanded',
  '  (its emphasis, and where it sits — hook, reveal, close). Do NOT invent per-segment numbers.',
  '',
  'Do NOT restate the raw pitch/pace sub-scores or WPM in your prose — the app shows those',
  'separately. Keep the coaching directional and motivating, never harsh. Return only the JSON.',
].join('\n');

/** Real path: Claude writes the prose from the measured numbers + intent + script. */
export async function generateDeliveryCoaching(input: CoachingInput): Promise<Coaching> {
  return claude.generateJSON<Coaching>({
    system: SYSTEM_PROMPT,
    prompt: buildUserPrompt(input),
    schema: COACHING_SCHEMA,
    // Extra headroom: the per-segment breakdown scales with the number of segments.
    maxTokens: 16000,
  });
}

/**
 * STUB: deterministic result for the no-key/failure path. Computes its own overall score
 * (energy-match dominant, so it doesn't over-reward a flat read) plus templated prose.
 */
export function buildDeliveryCoaching(input: CoachingInput): Coaching {
  const emotions = input.intent.deliveryEmotion.join(' and ');
  const audience = input.intent.audience[0] ?? 'your audience';

  // Voice-vs-intent (energy) match dominates; pitch/pace matter less — mirrors the Claude rubric.
  const energyMatch = Math.max(0, 1 - Math.abs(input.energyMeasured - input.intent.energy)) * 100;
  const score = Math.round(
    Math.min(100, Math.max(0, 0.6 * energyMatch + 0.25 * input.pitchMatch + 0.15 * input.paceScore)),
  );

  const verdict =
    score >= 80
      ? `Landed close to the ${emotions} delivery you wanted`
      : score >= 55
        ? `Came out flatter than the ${emotions} delivery you wanted`
        : `Didn't quite match the ${emotions} energy you were going for`;

  const paceCue = input.paceVerdict.includes('slow')
    ? 'Pick the pace up, especially into the hook.'
    : input.paceVerdict.includes('fast')
      ? 'Ease off the pace so the key lines land.'
      : 'Your pace was on target — keep that.';

  const fullBreakdown: SegmentBreakdown[] = input.segments.map((s) => {
    const mistakes: string[] = [];
    if (score < 70 && s.emphasis === 'high') {
      mistakes.push('This high-emphasis line needed more punch than the overall delivery showed.');
    }
    return {
      id: s.id,
      text: s.text,
      mistakes,
      note: mistakes.length > 0 ? 'Give this line more energy and pitch movement.' : 'Delivered well — keep it.',
    };
  });

  return {
    score,
    verdict,
    primary: `You picked ${emotions} for this one. ${paceCue} Lift your pitch on the moments that carry the message.`,
    audienceNote: `For a ${audience} audience, a confident, punchy delivery into the hook usually lands best.`,
    fullBreakdown,
  };
}

function buildUserPrompt(input: CoachingInput): string {
  const payload = {
    measurements: {
      pitchMatch: input.pitchMatch,
      pace: input.paceScore,
      actualWpm: input.actualWpm,
      targetWpm: input.targetWpm,
      paceVerdict: input.paceVerdict,
      measuredEnergy: input.energyMeasured,
      intendedEnergy: input.intent.energy,
      intendedEnergyLabel: input.targetEnergyLabel,
    },
    intent: input.intent,
    script: input.scriptSummary,
    segments: input.segments,
  };
  return `Measured delivery + chosen intent + segments (JSON):\n${JSON.stringify(payload)}`;
}
