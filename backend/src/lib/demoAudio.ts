import type { DeliveryPlan } from '../schemas/analyze.js';
import { elevenlabs, type VoiceSettings } from '../services/elevenlabs.js';
import { claude } from '../services/claude.js';
import { buildDirectedScript, generateDirectedScript } from './demoDirection.js';

/**
 * Orchestrates POST /api/v1/demo: direct the script (Claude, with a deterministic fallback),
 * derive voice settings from the plan, synthesize with ElevenLabs, and cache the audio by
 * attemptId so replays don't re-bill. The AI-vs-stub branch for the *text direction* lives here;
 * the *audio* has no stub (a missing ElevenLabs key is handled as a 503 in the route).
 */

// In-memory attemptId -> audio (mirrors attemptStore.ts; swap for Redis/DB + TTL in production).
const cache = new Map<string, Buffer>();

export interface DemoResult {
  audio: Buffer;
  cached: boolean;
  directionSource: 'claude' | 'stub' | 'cache';
}

export async function getDemo(
  plan: DeliveryPlan,
  onDirectionError?: (err: unknown) => void,
): Promise<DemoResult> {
  const hit = cache.get(plan.attemptId);
  if (hit) return { audio: hit, cached: true, directionSource: 'cache' };

  let directedText: string;
  let directionSource: 'claude' | 'stub' = 'stub';
  if (claude.isConfigured()) {
    try {
      directedText = await generateDirectedScript(plan);
      directionSource = 'claude';
    } catch (err) {
      onDirectionError?.(err);
      directedText = buildDirectedScript(plan);
    }
  } else {
    directedText = buildDirectedScript(plan);
  }

  const audio = await elevenlabs.synthesize({
    text: directedText,
    voiceSettings: voiceSettingsFor(plan),
  });

  cache.set(plan.attemptId, audio);
  return { audio, cached: false, directionSource };
}

/**
 * Map the plan to ElevenLabs voice settings (tunable starting values):
 * higher energy → lower stability (more expressive) + a touch more style; targetWpm → speed
 * (capped to the model's 0.7–1.2 range, so very high WPM is faster but not literal).
 */
function voiceSettingsFor(plan: DeliveryPlan): VoiceSettings {
  const { energy } = plan.intent;
  const { targetWpm } = plan.delivery;
  return {
    stability: round2(clamp(0.5 - (energy - 0.5) * 0.4, 0.2, 0.7)),
    similarityBoost: 0.75,
    style: round2(clamp(energy * 0.4, 0, 0.7)),
    useSpeakerBoost: true,
    speed: round2(clamp(targetWpm / 150, 0.7, 1.2)),
  };
}

function clamp(x: number, lo: number, hi: number): number {
  return Math.min(hi, Math.max(lo, x));
}

function round2(x: number): number {
  return Math.round(x * 100) / 100;
}
