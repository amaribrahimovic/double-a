import type { DeliveryPlan } from '../schemas/analyze.js';
import { claude } from '../services/claude.js';

/**
 * Turns a delivery plan into a performance-*directed* script for ElevenLabs multilingual_v2:
 * the same words, marked up with SSML `<break>` pauses, CAPS emphasis, and ellipses so the TTS
 * read matches the intended energy and pacing. Mirrors deliveryPlan.ts — a real Claude path plus
 * a deterministic fallback for when AI_API_KEY is unset or the call fails.
 *
 * Only the SDK text markup is added here; the numeric voice settings (stability/style/speed) are
 * computed in deliveryAnalysis-style fashion in demoAudio.ts.
 */

const MAX_FALLBACK_BREAKS = 6;

interface DirectionDraft {
  directedText: string;
}

const DIRECTION_SCHEMA = {
  type: 'object',
  additionalProperties: false,
  properties: {
    directedText: { type: 'string' },
  },
  required: ['directedText'],
} as const;

const SYSTEM_PROMPT = [
  'You are a voice director preparing a script for a text-to-speech read (ElevenLabs',
  'multilingual_v2) for a short-form video. Given the script and the creator\'s intended delivery,',
  'mark it up so the TTS performs it with the right energy and pacing — WITHOUT changing any words.',
  '',
  'Rules:',
  '- Keep the EXACT wording. Do not add, remove, reorder, or reword anything. You may ONLY add',
  '  markup and change capitalization.',
  '- CAPITALIZE the words that should be punched (use the per-segment emphasis and the intent as a',
  '  guide). Don\'t overdo it — a few key words per sentence.',
  '- Insert SSML break tags like `<break time="0.4s"/>` at the most impactful pauses (use the',
  '  segment pauses as a guide). Be SPARING: at most ~8 breaks total, each ≤ 1.5s. Too many breaks',
  '  make the read unstable.',
  '- Use ellipses (...) for suspense where it fits naturally.',
  '- Do NOT use bracketed audio tags like [excited] — this model ignores them.',
  '',
  'Return only the JSON described by the schema.',
].join('\n');

/** Real path: Claude marks up the script. Throws on failure; the caller decides whether to fall back. */
export async function generateDirectedScript(plan: DeliveryPlan): Promise<string> {
  const draft = await claude.generateJSON<DirectionDraft>({
    system: SYSTEM_PROMPT,
    prompt: buildUserPrompt(plan),
    schema: DIRECTION_SCHEMA,
  });
  return draft.directedText.trim();
}

/**
 * STUB: light deterministic direction — reconstructs the script from segments and inserts a few
 * SSML breaks at the biggest pauses. Keeps the wording as-is (the script's own capitalization
 * carries emphasis). Used when AI_API_KEY is unset or the Claude call fails.
 */
export function buildDirectedScript(plan: DeliveryPlan): string {
  const breakAfter = new Set(
    plan.segments
      .map((s, i) => ({ i, pause: s.pauseAfterMs }))
      .filter((x) => x.pause >= 180)
      .sort((a, b) => b.pause - a.pause)
      .slice(0, MAX_FALLBACK_BREAKS)
      .map((x) => x.i),
  );

  return plan.segments
    .map((s, i) => {
      if (!breakAfter.has(i)) return s.text;
      const seconds = Math.min(1.5, s.pauseAfterMs / 1000).toFixed(1);
      return `${s.text} <break time="${seconds}s"/>`;
    })
    .join(' ')
    .replace(/\s+/g, ' ')
    .trim();
}

function buildUserPrompt(plan: DeliveryPlan): string {
  const segments = plan.segments.map((s) => ({
    text: s.text,
    emphasis: s.emphasis,
    pauseAfterMs: s.pauseAfterMs,
  }));
  return [
    'Script:',
    '"""',
    plan.script,
    '"""',
    `Intended delivery (JSON): ${JSON.stringify(plan.intent)}`,
    `Segments (text / emphasis / pauseAfterMs): ${JSON.stringify(segments)}`,
  ].join('\n');
}
