import * as wav from 'node-wav';
import * as Pitchfinder from 'pitchfinder';

/**
 * Server-side audio feature extraction for POST /api/v1/analyze-delivery.
 *
 * Claude can't hear audio, so the backend does the DSP: decode the WAV, then per-frame estimate
 * pitch (F0, via YIN) and loudness (RMS), plus a voice-activity pass for speaking time. These raw
 * signals feed the objective scoring in deliveryAnalysis.ts. Pure functions, no framework imports.
 */

const FRAME = 1024; // ~64 ms @ 16 kHz — a couple of periods down to ~80 Hz F0
const HOP = 256; // ~16 ms
const MIN_HZ = 70; // speech F0 band; rejects YIN's occasional wild/octave errors
const MAX_HZ = 400;
const MIN_SAMPLE_RATE = 8000;
const MAX_SAMPLE_RATE = 48000;
const MAX_DURATION_MS = 60_000;

export interface AudioFeatures {
  sampleRate: number;
  durationMs: number;
  /** F0 (Hz) for each voiced, in-band frame (unvoiced/out-of-range frames dropped). */
  f0Contour: number[];
  /** Silence-trimmed speaking time — the denominator for words-per-minute. */
  voicedDurationMs: number;
  meanRms: number;
  /** Loudness dynamics (normalized variance of RMS) — a liveliness proxy. */
  rmsVariance: number;
  /** Melodic movement (normalized variance of F0) — a liveliness proxy. */
  pitchVariance: number;
}

/** Thrown when the buffer isn't decodable as WAV — the route maps this to 415. */
export class AudioDecodeError extends Error {}
/** Thrown when the audio is decodable but unusable (empty, too long, bad rate) — maps to 400. */
export class AudioValidationError extends Error {}

/** Decode a WAV buffer to mono Float32 PCM, validating format/rate/duration. */
export function decodeWav(buffer: Buffer): { sampleRate: number; samples: Float32Array } {
  let decoded: { sampleRate: number; channelData: readonly Float32Array[] };
  try {
    decoded = wav.decode(buffer);
  } catch {
    throw new AudioDecodeError('Could not decode audio — expected a WAV (RIFF/WAVE) file.');
  }

  const { sampleRate, channelData } = decoded;
  const first = channelData[0];
  if (!first || first.length === 0) {
    throw new AudioValidationError('Audio contains no samples.');
  }
  if (sampleRate < MIN_SAMPLE_RATE || sampleRate > MAX_SAMPLE_RATE) {
    throw new AudioValidationError(
      `Unsupported sample rate ${sampleRate} Hz (expected ${MIN_SAMPLE_RATE}–${MAX_SAMPLE_RATE}).`,
    );
  }

  const samples = channelData.length === 1 ? first : downmix(channelData);
  const durationMs = (samples.length / sampleRate) * 1000;
  if (durationMs > MAX_DURATION_MS) {
    throw new AudioValidationError(
      `Recording too long (${Math.round(durationMs / 1000)}s; max ${MAX_DURATION_MS / 1000}s).`,
    );
  }
  return { sampleRate, samples };
}

/** Extract F0/RMS/voiced-duration features from mono PCM. */
export function extractFeatures(samples: Float32Array, sampleRate: number): AudioFeatures {
  const detectPitch = Pitchfinder.YIN({ sampleRate });
  const hopMs = (HOP / sampleRate) * 1000;
  const durationMs = (samples.length / sampleRate) * 1000;

  const rmsFrames: number[] = [];
  const voicedF0: number[] = [];

  for (let start = 0; start + FRAME <= samples.length; start += HOP) {
    const frame = samples.subarray(start, start + FRAME);

    let sumSq = 0;
    for (let i = 0; i < frame.length; i++) sumSq += frame[i]! * frame[i]!;
    rmsFrames.push(Math.sqrt(sumSq / frame.length));

    const hz = detectPitch(frame);
    if (hz != null && hz >= MIN_HZ && hz <= MAX_HZ) voicedF0.push(hz);
  }

  if (rmsFrames.length === 0) {
    return { sampleRate, durationMs, f0Contour: [], voicedDurationMs: 0, meanRms: 0, rmsVariance: 0, pitchVariance: 0 };
  }

  // Voice-activity: a frame counts as speech if it's loud enough relative to the loudest frame.
  let maxRms = 0;
  for (const r of rmsFrames) if (r > maxRms) maxRms = r;
  const threshold = Math.max(1e-4, 0.1 * maxRms);
  let voicedFrames = 0;
  for (const r of rmsFrames) if (r > threshold) voicedFrames++;

  const f0Contour = medianFilter3(voicedF0);
  const meanRms = mean(rmsFrames);
  const meanF0 = mean(f0Contour);

  return {
    sampleRate,
    durationMs,
    f0Contour,
    voicedDurationMs: voicedFrames * hopMs,
    meanRms,
    // Normalized (coefficient-of-variation style) so louder/deeper voices aren't inherently "livelier".
    rmsVariance: meanRms > 0 ? variance(rmsFrames) / (meanRms * meanRms) : 0,
    pitchVariance: meanF0 > 0 ? variance(f0Contour) / (meanF0 * meanF0) : 0,
  };
}

function downmix(channels: readonly Float32Array[]): Float32Array {
  const length = channels[0]!.length;
  const out = new Float32Array(length);
  for (let i = 0; i < length; i++) {
    let sum = 0;
    for (const ch of channels) sum += ch[i] ?? 0;
    out[i] = sum / channels.length;
  }
  return out;
}

function mean(xs: number[]): number {
  return xs.length === 0 ? 0 : xs.reduce((a, b) => a + b, 0) / xs.length;
}

function variance(xs: number[]): number {
  if (xs.length === 0) return 0;
  const m = mean(xs);
  return xs.reduce((acc, x) => acc + (x - m) * (x - m), 0) / xs.length;
}

/** 3-tap median filter — suppresses isolated octave/spurious F0 spikes from YIN. */
function medianFilter3(xs: number[]): number[] {
  if (xs.length < 3) return xs.slice();
  const out: number[] = [];
  for (let i = 0; i < xs.length; i++) {
    const a = xs[Math.max(0, i - 1)]!;
    const b = xs[i]!;
    const c = xs[Math.min(xs.length - 1, i + 1)]!;
    out.push([a, b, c].sort((x, y) => x - y)[1]!);
  }
  return out;
}
