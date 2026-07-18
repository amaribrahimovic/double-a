import { randomUUID } from 'node:crypto';
import type { AnalyzeBody, DeliveryPlan, Segment, Word } from '../schemas/analyze.js';
import { claude } from '../services/claude.js';

/**
 * Delivery-plan generation for POST /api/v1/analyze (docs/03-ai-response-schema.md).
 *
 * Input: the confirmed script + the creator's chosen intent (the first step's output).
 * Claude returns the "narrow" part — segment split, per-segment emphasis + pause, each segment
 * split into words with a target pitch (hz), plus overall targetWpm and pitch range. The SERVER
 * owns every millisecond: it computes segment AND word startMs/endMs from word counts and
 * targetWpm, mints the attemptId, and echoes back the script + intent.
 *
 * Two paths, one output schema:
 *   - generateDeliveryPlan(): real Claude call.
 *   - buildDeliveryPlan(): deterministic stub, used when AI_API_KEY is unset or the call fails.
 */

type Level = 'low' | 'medium' | 'high';

/**
 * Average speaking-pitch (F0) bands by gender. Claude is told to stay inside the speaker's band,
 * and the server clamps every word pitch to it so the plan always sits in a natural range.
 */
const GENDER_PITCH = {
  male: { minHz: 85, maxHz: 180 },
  female: { minHz: 165, maxHz: 255 },
} as const;

interface PitchRange {
  baseHz: number;
  minHz: number;
  maxHz: number;
}

function pitchRangeFor(gender: 'male' | 'female'): PitchRange {
  const { minHz, maxHz } = GENDER_PITCH[gender];
  return { baseHz: Math.round((minHz + maxHz) / 2), minHz, maxHz };
}

function clampHz(hz: number, range: PitchRange): number {
  return Math.min(range.maxHz, Math.max(range.minHz, hz));
}

/** What Claude returns; the server adds ids, all timing, the attemptId, and echoes script/intent. */
interface DeliveryPlanDraft {
  delivery: {
    targetWpm: number;
    pitch: { baseHz: number; minHz: number; maxHz: number };
  };
  segments: Array<{
    text: string;
    emphasis: Level;
    pauseAfterMs: number;
    words: Array<{ text: string; hz: number }>;
  }>;
}

/** JSON Schema for the structured Claude response (no timing — the server computes it). */
const DELIVERY_PLAN_SCHEMA = {
  type: 'object',
  additionalProperties: false,
  properties: {
    delivery: {
      type: 'object',
      additionalProperties: false,
      properties: {
        targetWpm: { type: 'integer' },
        pitch: {
          type: 'object',
          additionalProperties: false,
          properties: {
            baseHz: { type: 'number' },
            minHz: { type: 'number' },
            maxHz: { type: 'number' },
          },
          required: ['baseHz', 'minHz', 'maxHz'],
        },
      },
      required: ['targetWpm', 'pitch'],
    },
    segments: {
      type: 'array',
      items: {
        type: 'object',
        additionalProperties: false,
        properties: {
          text: { type: 'string' },
          emphasis: { type: 'string', enum: ['low', 'medium', 'high'] },
          pauseAfterMs: { type: 'integer' },
          words: {
            type: 'array',
            items: {
              type: 'object',
              additionalProperties: false,
              properties: {
                text: { type: 'string' },
                hz: { type: 'number', description: 'Target pitch (F0) for this word, in a natural speaking range.' },
              },
              required: ['text', 'hz'],
            },
          },
        },
        required: ['text', 'emphasis', 'pauseAfterMs', 'words'],
      },
    },
  },
  required: ['delivery', 'segments'],
} as const;

const SYSTEM_PROMPT = [
  'You are a delivery coach for a karaoke-style app that helps creators rehearse short spoken',
  'clips. You receive a finalized script and the intent the creator has chosen (how they want to',
  'deliver it, what they want the viewer to feel, the audience, and an energy level 0–1).',
  '',
  'Turn the script into a delivery plan:',
  '- Split the script into short, natural segments (a few words each) the way a teleprompter',
  '  chunks a line. The segment texts, concatenated in order, must reconstruct the script.',
  '- Split each segment into its individual words (in order).',
  '- For each WORD, give a target pitch "hz": the note the creator should hit, tracing the',
  "  intended melody of the line. Keep EVERY hz within the speaker's pitch range given in the",
  '  request (it depends on the speaker\'s gender).',
  '- For each SEGMENT, choose an emphasis (low | medium | high) and a pauseAfterMs (a short beat',
  '  after it). Let the chosen intent shape the melody, emphasis, and pacing (higher energy →',
  '  faster targetWpm and a wider pitch range).',
  '- Give an overall targetWpm and a pitch range (baseHz, minHz, maxHz).',
  '',
  'Do NOT compute any timing (startMs / endMs) — the server derives that from word counts and',
  'targetWpm. Return only the JSON described by the schema.',
].join('\n');

/**
 * Real path: ask Claude for the segment/word draft, then apply server-side timing + ids and
 * echo the request's script + intent. Throws on failure; the route decides whether to fall back.
 */
export async function generateDeliveryPlan(body: AnalyzeBody): Promise<DeliveryPlan> {
  const range = pitchRangeFor(body.gender);
  const draft = await claude.generateJSON<DeliveryPlanDraft>({
    system: SYSTEM_PROMPT,
    prompt: buildUserPrompt(body, range),
    schema: DELIVERY_PLAN_SCHEMA,
  });

  // The creator's requested pace wins; otherwise use Claude's suggestion, then a default.
  const targetWpm = body.targetWpm ?? draft.delivery.targetWpm ?? 150;

  return {
    attemptId: randomUUID(),
    script: body.script,
    language: body.language ?? 'en',
    // Pitch band comes from the speaker's gender (not Claude); word pitches are clamped to it.
    delivery: { targetWpm, pitch: range },
    intent: body.intent,
    segments: withServerTiming(draft.segments, targetWpm, range),
  };
}

/**
 * STUB. Produces a plausible, deterministic plan (segments → words with pitch), so the endpoint
 * is runnable without an API key. Same output schema as generateDeliveryPlan().
 */
export function buildDeliveryPlan(body: AnalyzeBody): DeliveryPlan {
  const targetWpm = body.targetWpm ?? 150;
  const range = pitchRangeFor(body.gender);
  const script = normalizeScript(body.script);

  const rawSegments = splitIntoSegments(script).map((chunk, i) => {
    const text = chunk.trim();
    const wordTexts = text.split(/\s+/).filter(Boolean);
    const pitches = wordPitches(range.baseHz, wordTexts.length);
    return {
      text,
      emphasis: (i === 0 ? 'medium' : 'low') as Level,
      pauseAfterMs: /[.!?]$/.test(text) ? 250 : 120,
      words: wordTexts.map((wt, j) => ({ text: wt, hz: pitches[j] ?? range.baseHz })),
    };
  });

  return {
    attemptId: randomUUID(),
    script,
    language: body.language ?? 'en',
    delivery: { targetWpm, pitch: range },
    intent: body.intent,
    segments: withServerTiming(rawSegments, targetWpm, range),
  };
}

/**
 * Server-owned timing. Assigns segment ids, computes segment startMs/endMs from word count and
 * targetWpm — segmentDurationMs = (words / wpm) * 60000 — then distributes that duration across
 * the segment's words (contiguous, weighted by syllable estimate; the last word ends exactly at
 * the segment end).
 */
function withServerTiming(
  rawSegments: DeliveryPlanDraft['segments'],
  targetWpm: number,
  range: PitchRange,
): Segment[] {
  let cursorMs = 0;

  return rawSegments.map((seg, i) => {
    const text = seg.text.trim();
    const rawWords = seg.words.length > 0 ? seg.words : [{ text, hz: range.baseHz }];

    const segmentDurationMs = Math.max(300, Math.round((rawWords.length / targetWpm) * 60_000));
    const startMs = cursorMs;
    const endMs = startMs + segmentDurationMs;

    const weights = rawWords.map((w) => Math.max(1, estimateSyllables(w.text)));
    const totalWeight = weights.reduce((a, b) => a + b, 0);

    let cumWeight = 0;
    const words: Word[] = rawWords.map((w, j) => {
      const wordStart = startMs + Math.round(segmentDurationMs * (cumWeight / totalWeight));
      cumWeight += weights[j] as number;
      const wordEnd =
        j === rawWords.length - 1 ? endMs : startMs + Math.round(segmentDurationMs * (cumWeight / totalWeight));
      // Clamp to the speaker's gender pitch band (the AI is asked to stay in it; this guarantees it).
      return { text: w.text, startMs: wordStart, endMs: wordEnd, hz: clampHz(Math.round(w.hz), range) };
    });

    const pauseAfterMs = seg.pauseAfterMs ?? (/[.!?]$/.test(text) ? 250 : 120);
    cursorMs = endMs + pauseAfterMs;

    return { id: i, text, startMs, endMs, emphasis: seg.emphasis, pauseAfterMs, words };
  });
}

function buildUserPrompt(body: AnalyzeBody, range: PitchRange): string {
  const lines = [
    'Script:',
    '"""',
    body.script,
    '"""',
    `Chosen intent (JSON): ${JSON.stringify(body.intent)}`,
    `Speaker gender: ${body.gender}. Keep every word pitch (hz) within ${range.minHz}–${range.maxHz} Hz.`,
    `Language: ${body.language ?? 'en'}.`,
  ];
  if (body.targetWpm) {
    lines.push(`The creator wants to pace this at roughly ${body.targetWpm} words per minute.`);
  }
  return lines.join('\n');
}

function normalizeScript(input: string): string {
  return input.replace(/\s+/g, ' ').trim();
}

/** Split on sentence enders and commas, keeping the delimiter with its chunk. */
function splitIntoSegments(text: string): string[] {
  const parts = text
    .split(/(?<=[.!?,])\s+/)
    .map((p) => p.trim())
    .filter(Boolean);
  return parts.length > 0 ? parts : [text];
}

/** Rough syllable estimate (vowel groups); a heavier word gets a longer slice of the segment. */
function estimateSyllables(word: string): number {
  const groups = word.toLowerCase().replace(/[^a-z]/g, '').match(/[aeiouy]+/g);
  return groups ? groups.length : 1;
}

/** A coarse rise-and-settle Hz shape with one point per word (used by the stub). */
function wordPitches(baseHz: number, count: number): number[] {
  if (count <= 1) return [baseHz + 15];
  const out: number[] = [];
  for (let i = 0; i < count; i++) {
    const t = i / (count - 1);
    out.push(Math.round(baseHz + Math.sin(t * Math.PI) * 30 + (1 - t) * 10));
  }
  return out;
}
