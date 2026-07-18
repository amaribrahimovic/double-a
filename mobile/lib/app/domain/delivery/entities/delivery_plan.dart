import 'delivery_intent.dart';
import 'emphasis.dart';

/// The full karaoke delivery plan returned by `POST /analyze`. The [attemptId]
/// ties this plan to the later scoring call. Everything the recording screen
/// needs — segments, per-word target pitch, timing and the pitch range — lives
/// here.
class DeliveryPlan {
  const DeliveryPlan({
    required this.attemptId,
    required this.script,
    required this.language,
    required this.delivery,
    required this.intent,
    required this.segments,
  });

  final String attemptId;
  final String script;
  final String language;
  final DeliverySpec delivery;
  final DeliveryIntent intent;
  final List<Segment> segments;

  /// Total planned duration in ms (end of the last segment, including its
  /// trailing pause). Used to know when a take is "complete".
  int get totalDurationMs =>
      segments.isEmpty ? 0 : segments.last.endMs + segments.last.pauseAfterMs;
}

/// Global delivery targets: pace and pitch range.
class DeliverySpec {
  const DeliverySpec({required this.targetWpm, required this.pitch});

  final int targetWpm;
  final PitchRange pitch;
}

/// The pitch envelope the user traces — used to normalise word pitch into a
/// 0–1 lane on the meter.
class PitchRange {
  const PitchRange({
    required this.baseHz,
    required this.minHz,
    required this.maxHz,
  });

  final double baseHz;
  final double minHz;
  final double maxHz;

  /// Map an absolute pitch (Hz) into a 0–1 position within [minHz, maxHz].
  double normalise(double hz) {
    if (maxHz <= minHz) return 0.5;
    return ((hz - minHz) / (maxHz - minHz)).clamp(0.0, 1.0);
  }
}

/// One karaoke line: its text, timing, emphasis and constituent words.
class Segment {
  const Segment({
    required this.id,
    required this.text,
    required this.startMs,
    required this.endMs,
    required this.emphasis,
    required this.pauseAfterMs,
    required this.words,
  });

  final int id;
  final String text;
  final int startMs;
  final int endMs;
  final Emphasis emphasis;
  final int pauseAfterMs;
  final List<Word> words;

  int get durationMs => endMs - startMs;
}

/// One word with server-computed timing and a target pitch (the note traced).
class Word {
  const Word({
    required this.text,
    required this.startMs,
    required this.endMs,
    required this.hz,
  });

  final String text;
  final int startMs;
  final int endMs;
  final double hz;
}
