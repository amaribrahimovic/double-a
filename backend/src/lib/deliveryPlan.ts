import { randomUUID } from 'node:crypto';
import type { AnalyzeBody, DeliveryPlan, IntendedDelivery, Segment } from '../schemas/analyze.js';
import { claude } from '../services/claude.js';

/**
 * Delivery-plan generation for POST /api/v1/analyze.
 *
 * Two paths, one output schema (docs/03-ai-response-schema.md):
 *   - generateDeliveryPlan(): real Claude call. Claude returns the "narrow" part —
 *     corrected transcript, per-segment text + emphasis + coarse pitch, and the
 *     intendedDelivery profile. The server owns the rest.
 *   - buildDeliveryPlan(): deterministic stub, used when AI_API_KEY is unset or the
 *     Claude call fails, so the endpoint stays runnable end-to-end.
 *
 * In BOTH paths the server computes startMs/endMs from word counts + targetWpm and mints
 * the attemptId — timing is never asked of the model (see docs/02-architecture-and-flow.md).
 */

type Level = 'low' | 'medium' | 'high';

const DEFAULT_BASE_HZ = 180;

/** The part Claude is responsible for; the server adds ids, timing, and the attemptId. */
interface DeliveryPlanDraft {
  correctedTranscript: string;
  delivery: {
    targetWpm: number;
    toneLabel: string;
    pitch: { baseHz: number; minHz: number; maxHz: number };
  };
  intendedDelivery: IntendedDelivery;
  segments: Array<{
    text: string;
    emphasis: Level;
    targetPitchContour: number[];
    pauseAfterMs: number;
  }>;
}

/** JSON Schema for the structured Claude response (the draft above). */
const DELIVERY_PLAN_SCHEMA = {
  type: 'object',
  additionalProperties: false,
  properties: {
    correctedTranscript: { type: 'string' },
    delivery: {
      type: 'object',
      additionalProperties: false,
      properties: {
        targetWpm: { type: 'integer' },
        toneLabel: { type: 'string' },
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
      required: ['targetWpm', 'toneLabel', 'pitch'],
    },
    intendedDelivery: {
      type: 'object',
      additionalProperties: false,
      properties: {
        primaryEmotion: { type: 'string' },
        energy: { type: 'string', enum: ['low', 'medium', 'high'] },
        notes: { type: 'string' },
        emphasisSegments: { type: 'array', items: { type: 'integer' } },
      },
      required: ['primaryEmotion', 'energy', 'notes', 'emphasisSegments'],
    },
    segments: {
      type: 'array',
      items: {
        type: 'object',
        additionalProperties: false,
        properties: {
          text: { type: 'string' },
          emphasis: { type: 'string', enum: ['low', 'medium', 'high'] },
          targetPitchContour: {
            type: 'array',
            items: { type: 'number' },
            description: 'Coarse Hz shape (3–5 points) tracing the intended melody of the line.',
          },
          pauseAfterMs: { type: 'integer' },
        },
        required: ['text', 'emphasis', 'targetPitchContour', 'pauseAfterMs'],
      },
    },
  },
  required: ['correctedTranscript', 'delivery', 'intendedDelivery', 'segments'],
} as const;

const SYSTEM_PROMPT = [
  'You are a delivery coach for a karaoke-style app that helps creators rehearse short',
  'spoken clips — hooks, product reveals, elevator pitches. Given a raw (often ASR-generated)',
  'transcript, produce a delivery plan the app turns into a guided, sing-along-style rehearsal.',
  '',
  'Rules:',
  '- Lightly correct the transcript: fix obvious speech-to-text errors and punctuation, but',
  '  keep the wording and voice. Do not rewrite or add content.',
  '- Split it into short, natural segments (a few words each) the way a teleprompter chunks a',
  '  line, so words can be highlighted in time.',
  '- For each segment choose an emphasis (low | medium | high) and a coarse targetPitchContour:',
  '  3–5 Hz points tracing the intended melody of that line, in a natural speaking range',
  '  (roughly 120–220 Hz). Give pauseAfterMs — a short beat after the segment.',
  '- Provide an intendedDelivery profile: the emotional target the performance is scored',
  '  against (primaryEmotion, energy, coaching notes, and the segment ids to punch hardest).',
  '- Do NOT compute per-word or per-segment timing (startMs/endMs) — the server derives that.',
  '',
  'Return only the JSON described by the schema.',
].join('\n');

/**
 * Real path: ask Claude for the delivery-plan draft, then apply server-side timing + ids.
 * Throws if the Claude call fails; the route decides whether to fall back to the stub.
 */
export async function generateDeliveryPlan(body: AnalyzeBody): Promise<DeliveryPlan> {
  const language = body.language ?? 'en';

  const draft = await claude.generateJSON<DeliveryPlanDraft>({
    system: SYSTEM_PROMPT,
    prompt: buildUserPrompt(body),
    schema: DELIVERY_PLAN_SCHEMA,
  });

  // The creator's requested pace wins; otherwise use Claude's suggestion, then a default.
  const targetWpm = body.targetWpm ?? draft.delivery.targetWpm ?? 150;
  const segments = withServerTiming(draft.segments, targetWpm);

  return {
    attemptId: randomUUID(),
    correctedTranscript: draft.correctedTranscript,
    language,
    delivery: { ...draft.delivery, targetWpm },
    intendedDelivery: draft.intendedDelivery,
    segments,
  };
}

/**
 * STUB "backend AI". Produces a plausible, deterministic delivery plan from the transcript so
 * the endpoint is runnable without an API key. Same output schema as generateDeliveryPlan().
 */
export function buildDeliveryPlan(body: AnalyzeBody): DeliveryPlan {
  const language = body.language ?? 'en';
  const targetWpm = body.targetWpm ?? 150;
  const correctedTranscript = normalizeTranscript(body.transcript);

  const rawSegments = splitIntoSegments(correctedTranscript).map((chunk, i) => {
    const text = chunk.trim();
    return {
      text,
      emphasis: (i === 0 ? 'medium' : 'low') as Level,
      targetPitchContour: pitchContour(DEFAULT_BASE_HZ, countWords(text)),
      pauseAfterMs: /[.!?]$/.test(text) ? 250 : 120,
    };
  });

  const segments = withServerTiming(rawSegments, targetWpm);
  const emphasisSegments = segments.filter((s) => s.emphasis !== 'low').map((s) => s.id);

  return {
    attemptId: randomUUID(),
    correctedTranscript,
    language,
    delivery: {
      targetWpm,
      toneLabel: 'energetic-conversational',
      pitch: { baseHz: DEFAULT_BASE_HZ, minHz: DEFAULT_BASE_HZ - 40, maxHz: DEFAULT_BASE_HZ + 60 },
    },
    intendedDelivery: {
      primaryEmotion: 'excited',
      energy: 'high',
      notes: 'Placeholder profile — replace with an LLM-generated intended-delivery plan.',
      emphasisSegments,
    },
    segments,
  };
}

/**
 * Server-owned timing. Turns draft segments into full Segments: assigns ids and computes
 * startMs/endMs from word count and targetWpm — segmentDurationMs = (words / wpm) * 60000.
 */
function withServerTiming(
  raw: Array<{ text: string; emphasis: Level; targetPitchContour: number[]; pauseAfterMs?: number }>,
  targetWpm: number,
): Segment[] {
  let cursorMs = 0;
  return raw.map((seg, i) => {
    const text = seg.text.trim();
    const wordCount = countWords(text);
    const durationMs = Math.max(300, Math.round((wordCount / targetWpm) * 60_000));
    const startMs = cursorMs;
    const endMs = startMs + durationMs;
    const pauseAfterMs = seg.pauseAfterMs ?? (/[.!?]$/.test(text) ? 250 : 120);
    cursorMs = endMs + pauseAfterMs;

    return {
      id: i,
      text,
      startMs,
      endMs,
      emphasis: seg.emphasis,
      targetPitchContour: seg.targetPitchContour,
      pauseAfterMs,
    };
  });
}

function buildUserPrompt(body: AnalyzeBody): string {
  const lines = ['Transcript to turn into a delivery plan:', '"""', body.transcript, '"""', `Language: ${body.language ?? 'en'}.`];
  if (body.targetWpm) {
    lines.push(`The creator wants to pace this at roughly ${body.targetWpm} words per minute.`);
  }
  return lines.join('\n');
}

function normalizeTranscript(input: string): string {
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

function countWords(text: string): number {
  const n = text.split(/\s+/).filter(Boolean).length;
  return Math.max(1, n);
}

/** A coarse rise-and-settle Hz shape, scaled loosely by segment length. */
function pitchContour(baseHz: number, wordCount: number): number[] {
  const points = Math.min(5, Math.max(3, wordCount));
  const contour: number[] = [];
  for (let i = 0; i < points; i++) {
    const t = points === 1 ? 0 : i / (points - 1);
    // rise to ~+30 Hz around the middle, settle back near base
    const shape = Math.sin(t * Math.PI) * 30 + (1 - t) * 10;
    contour.push(Math.round(baseHz + shape));
  }
  return contour;
}
