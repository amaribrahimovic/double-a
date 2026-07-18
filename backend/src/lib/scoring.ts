/**
 * Objective pitch/pace scoring. Illustrative but real: it compares the SHAPE of the pitch
 * contour (normalized to each speaker's own mean, so a deep voice isn't penalized) and how
 * close the segment duration was to target. See docs/04-voice-analysis.md.
 */

const clamp = (x: number, lo: number, hi: number): number => Math.min(hi, Math.max(lo, x));

export const round2 = (x: number): number => Math.round(x * 100) / 100;

export const average = (xs: number[]): number =>
  xs.length === 0 ? 0 : xs.reduce((a, b) => a + b, 0) / xs.length;

/** Normalize a contour to its own mean → compares shape, ignores absolute Hz. */
function normalizeShape(xs: number[]): number[] {
  const m = average(xs);
  if (m === 0) return xs.map(() => 0);
  return xs.map((x) => x / m);
}

/** Linear resample to length n so two contours of different lengths can be compared point-wise. */
function resample(xs: number[], n: number): number[] {
  if (xs.length === 0 || n <= 0) return [];
  if (xs.length === n) return xs;
  if (xs.length === 1) return Array<number>(n).fill(xs[0] as number);
  const out: number[] = [];
  for (let i = 0; i < n; i++) {
    const pos = (i / (n - 1)) * (xs.length - 1);
    const lo = Math.floor(pos);
    const hi = Math.min(lo + 1, xs.length - 1);
    const frac = pos - lo;
    out.push((xs[lo] as number) * (1 - frac) + (xs[hi] as number) * frac);
  }
  return out;
}

/** 0-100: how well the measured pitch shape matched the target shape. */
export function scorePitch(target: number[], measured: number[]): number {
  if (target.length === 0 || measured.length === 0) return 0;
  const t = normalizeShape(target);
  const m = resample(normalizeShape(measured), t.length);
  let err = 0;
  for (let i = 0; i < t.length; i++) err += Math.abs((t[i] as number) - (m[i] as number));
  const meanErr = err / t.length; // ~0 = perfect, ~1 = badly off
  return round2(clamp(100 * (1 - meanErr), 0, 100));
}

/** 0-100: how close the actual duration was to the target duration (symmetric in log space). */
export function scorePace(targetMs: number, actualMs: number): number {
  if (targetMs <= 0 || actualMs <= 0) return 0;
  const deviation = Math.abs(Math.log2(actualMs / targetMs)); // 0 at perfect, 1 at 2x/half
  return round2(clamp(100 * (1 - deviation), 0, 100));
}
