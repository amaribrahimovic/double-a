import type { Segment } from '../schemas/analyze.js';
import type { Intent } from '../schemas/intent.js';
import type { AnalyzeDeliveryResult } from '../schemas/deliveryAnalysis.js';
import { decodeWav, extractFeatures } from './audioFeatures.js';
import { round2, scorePace, scorePitch } from './scoring.js';
import type { Coaching, CoachingInput } from './deliveryCoaching.js';

/**
 * Orchestrates POST /api/v1/analyze-delivery: decode the audio, extract features, compute the
 * objective sub-metrics (pitch/pace, reusing src/lib/scoring.ts), then assemble the response. The
 * OVERALL delivery-match score, the coaching, and the per-segment breakdown are produced by the
 * injected `coach` callback (Claude, or the deterministic stub — the route decides, so it can log
 * the source). Claude judges the overall score holistically over the measured numbers; it never
 * sees the audio and never touches the pitch/pace sub-metrics. See docs/03/04/05.
 */

export async function computeDeliveryAnalysis(
  audio: Buffer,
  segments: Segment[],
  intent: Intent,
  coach: (input: CoachingInput) => Promise<Coaching>,
): Promise<AnalyzeDeliveryResult> {
  const { sampleRate, samples } = decodeWav(audio);
  const features = extractFeatures(samples, sampleRate);

  const totalWords = segments.reduce((n, s) => n + s.words.length, 0);
  // Target speaking time excludes pauseAfterMs — matching how the plan built segment durations.
  const targetSpeakingMs = segments.reduce((ms, s) => ms + Math.max(0, s.endMs - s.startMs), 0);

  const targetWpm = wordsPerMinute(totalWords, targetSpeakingMs);
  const actualWpm = wordsPerMinute(totalWords, features.voicedDurationMs);

  // The concatenated per-word target pitches are the reference contour; scorePitch handles the
  // length/timing mismatch (it normalizes each contour to its own mean and resamples).
  const targetContour = segments.flatMap((s) => s.words.map((w) => w.hz));
  const pitchScore = Math.round(scorePitch(targetContour, features.f0Contour));
  const paceScore = Math.round(scorePace(targetSpeakingMs, features.voicedDurationMs));
  const paceVerdict = describePace(actualWpm, targetWpm);

  const energyMeasured = measuredEnergy(features);
  const targetEnergyLabel = energyLabel(intent.energy);

  // Claude returns the overall score (holistic judgment); the server provides only the measurements.
  const coaching = await coach({
    pitchMatch: pitchScore,
    paceScore,
    actualWpm,
    targetWpm,
    paceVerdict,
    energyMeasured,
    targetEnergyLabel,
    intent,
    scriptSummary: segments.map((s) => s.text).join(' '),
    segments: segments.map((s) => ({ id: s.id, text: s.text, emphasis: s.emphasis })),
  });

  return {
    aiGeneratedData: {
      headline: {
        type: 'deliveryMatch',
        label: 'Delivery match',
        score: coaching.score,
        verdict: coaching.verdict,
        comparedTo: { deliveryEmotion: intent.deliveryEmotion, energy: targetEnergyLabel },
      },
      supportingStats: {
        pitchMatch: { score: pitchScore, label: 'Pitch match' },
        pace: { score: paceScore, label: 'Pace', actualWpm, targetWpm, verdict: paceVerdict },
      },
      coaching: { primary: coaching.primary, audienceNote: coaching.audienceNote },
      fullBreakdown: coaching.fullBreakdown,
    },
    previousData: { segments, intent },
  };
}

function wordsPerMinute(words: number, durationMs: number): number {
  if (words <= 0 || durationMs <= 0) return 0;
  return Math.round(words / (durationMs / 60_000));
}

function describePace(actualWpm: number, targetWpm: number): string {
  if (targetWpm <= 0 || actualWpm <= 0) return 'unknown';
  const ratio = actualWpm / targetWpm;
  if (ratio < 0.7) return 'much slower';
  if (ratio < 0.9) return 'slightly slow';
  if (ratio <= 1.1) return 'on pace';
  if (ratio <= 1.4) return 'a bit fast';
  return 'much faster';
}

/** Blend loudness dynamics, melodic movement, and pace into a 0-1 liveliness estimate. */
function measuredEnergy(features: { rmsVariance: number; pitchVariance: number; voicedDurationMs: number }): number {
  // rms/pitch variances are unbounded-ish; squash to 0-1 with saturating scales tuned for speech.
  const loudness = clamp01(features.rmsVariance / 0.5);
  const melody = clamp01(features.pitchVariance / 0.05);
  return round2(clamp01(0.5 * loudness + 0.5 * melody));
}

function energyLabel(energy: number): 'low' | 'medium' | 'high' {
  if (energy < 0.34) return 'low';
  if (energy <= 0.66) return 'medium';
  return 'high';
}

function clamp01(x: number): number {
  return Math.min(1, Math.max(0, x));
}
