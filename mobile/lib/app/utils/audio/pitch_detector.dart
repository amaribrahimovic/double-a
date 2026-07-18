import 'dart:math' as math;
import 'dart:typed_data';

/// A tiny, dependency-free fundamental-frequency (F0) estimator using
/// normalised autocorrelation over 16-bit PCM samples. Good enough to trace a
/// voice's pitch against the karaoke target; not a full YIN implementation.
///
/// Pure Dart, no Flutter — lives in `utils/` and is unit-testable.
class PitchDetector {
  const PitchDetector({
    this.sampleRate = 16000,
    this.minHz = 70,
    this.maxHz = 500,
    this.rmsThreshold = 0.01,
  });

  final int sampleRate;
  final double minHz;
  final double maxHz;

  /// Below this RMS the frame is treated as silence/unvoiced → returns 0.
  final double rmsThreshold;

  /// Estimate F0 (Hz) for a chunk of little-endian PCM16 bytes. Returns 0 when
  /// the frame is unvoiced or no clear period is found.
  double detectFromPcm16(Uint8List bytes) {
    final samples = _toFloat(bytes);
    return detect(samples);
  }

  double detect(Float64List samples) {
    final n = samples.length;
    if (n < 2) return 0;

    // Voicing gate via RMS.
    var sumSq = 0.0;
    for (final s in samples) {
      sumSq += s * s;
    }
    final rms = math.sqrt(sumSq / n);
    if (rms < rmsThreshold) return 0;

    final minLag = (sampleRate / maxHz).floor().clamp(1, n - 1);
    final maxLag = (sampleRate / minHz).ceil().clamp(1, n - 1);

    var bestLag = -1;
    var bestCorr = 0.0;
    for (var lag = minLag; lag <= maxLag; lag++) {
      var corr = 0.0;
      for (var i = 0; i < n - lag; i++) {
        corr += samples[i] * samples[i + lag];
      }
      if (corr > bestCorr) {
        bestCorr = corr;
        bestLag = lag;
      }
    }

    if (bestLag <= 0) return 0;
    // Require the peak to be reasonably strong relative to energy at lag 0.
    if (bestCorr < sumSq * 0.3) return 0;

    return sampleRate / bestLag;
  }

  Float64List _toFloat(Uint8List bytes) {
    final count = bytes.length ~/ 2;
    final out = Float64List(count);
    final data = ByteData.sublistView(bytes);
    for (var i = 0; i < count; i++) {
      out[i] = data.getInt16(i * 2, Endian.little) / 32768.0;
    }
    return out;
  }
}
