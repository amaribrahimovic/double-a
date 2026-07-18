import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' show Offset;

import 'package:get/get.dart';

import '../../../domain/delivery/entities/delivery_plan.dart';
import '../../../services/delivery_session_service.dart';
import '../../../services/pitch_service.dart';
import 'recording_phase.dart';

/// Drives the karaoke recording take: a countdown, a stopwatch-based timeline
/// that sweeps the playhead across the plan's segments/words, live pitch capture
/// (compared against each word's target), and completion detection.
///
/// Timing comes from a [Stopwatch] (accurate elapsed) refreshed by a ~60fps
/// [Timer]; the audio itself streams through [PitchService].
class RecordingController extends GetxController {
  RecordingController(this._session, this._pitch);

  final DeliverySessionService _session;
  final PitchService _pitch;

  static const int _countdownBeats = 4; // 3 · 2 · 1 · GO
  static const Duration _beat = Duration(milliseconds: 700);
  // How close (in semitones) a live pitch must be to count as "landed".
  static const double _landToleranceSemitones = 1.5;

  late final DeliveryPlan plan;

  // Reactive UI state ---------------------------------------------------------
  final Rx<RecordingPhase> phase = RecordingPhase.idle.obs;
  final RxInt elapsedMs = 0.obs;

  /// Countdown text: '3' | '2' | '1' | 'GO' | '' (only during countdown).
  final RxString countdownLabel = ''.obs;
  final RxDouble livePitchHz = 0.0.obs;

  /// Per-word "did the singer land the target pitch" flags, indexed like [notes].
  final List<bool> landed = <bool>[];

  /// Flattened timeline of every word across all segments (for the pitch track).
  final List<NoteSpec> notes = <NoteSpec>[];

  /// The intended pitch as a flowing contour: [_contourSamples] lane values
  /// (0..1) evenly spaced across the whole take. Drawn as the dashed "FLOW"
  /// line the singer traces (see the viewfinder pitch line in DESIGN.md).
  final List<double> targetContour = <double>[];
  static const int _contourSamples = 128;

  /// The singer's live pitch as it is captured — points of `(progressFrac,
  /// lane)` appended each tick while voiced. Drawn as the solid coral "YOU"
  /// line up to the playhead.
  final List<Offset> livePitchTrace = <Offset>[];

  /// Exponentially-smoothed live lane (0..1), so the pointer glides toward each
  /// noisy pitch reading instead of snapping. `null` until the first voiced
  /// sample so the line starts on-pitch rather than sweeping up from 0.
  double? _liveLaneSmoothed;
  // Per-tick smoothing factor (~16ms ticks → ~110ms glide). Lower = smoother.
  static const double _pitchSmoothing = 0.14;

  /// Path to the saved take once completed (WAV). Sent onward with the plan.
  String? takeFilePath;

  Stopwatch? _watch;
  Timer? _ticker;
  Timer? _countdownTimer;
  StreamSubscription<double>? _pitchSub;

  int get totalMs => plan.totalDurationMs;
  double get progress =>
      totalMs == 0 ? 0 : (elapsedMs.value / totalMs).clamp(0.0, 1.0);

  bool get isRecording => phase.value == RecordingPhase.recording;
  bool get isCompleted => phase.value == RecordingPhase.completed;
  bool get isCountingDown => phase.value == RecordingPhase.countdown;

  @override
  void onInit() {
    super.onInit();
    plan = _session.plan ??
        (throw StateError('No delivery plan in session — reached recording '
            'without analyzing.'));
    _buildNotes();
  }

  void _buildNotes() {
    notes.clear();
    landed.clear();
    final t = totalMs == 0 ? 1 : totalMs;
    for (final segment in plan.segments) {
      for (final word in segment.words) {
        notes.add(NoteSpec(
          startFrac: word.startMs / t,
          endFrac: word.endMs / t,
          lane: plan.delivery.pitch.normalise(word.hz),
          targetHz: word.hz,
          segmentId: segment.id,
        ));
        landed.add(false);
      }
    }
    _buildTargetContour();
  }

  /// Resample the per-word target lanes into a smooth contour by interpolating
  /// between each note's mid-point, so the "FLOW" line reads as one gliding
  /// curve rather than a staircase of blocks.
  void _buildTargetContour() {
    targetContour.clear();
    if (notes.isEmpty) {
      for (var i = 0; i < _contourSamples; i++) {
        targetContour.add(0.5);
      }
      return;
    }
    final centres = notes
        .map((n) => Offset((n.startFrac + n.endFrac) / 2, n.lane))
        .toList();
    for (var i = 0; i < _contourSamples; i++) {
      final f = i / (_contourSamples - 1);
      targetContour.add(_laneAt(centres, f));
    }
  }

  /// Linear-interpolate a lane value at fraction [f] across the note centres,
  /// holding flat before the first and after the last.
  double _laneAt(List<Offset> centres, double f) {
    if (f <= centres.first.dx) return centres.first.dy;
    if (f >= centres.last.dx) return centres.last.dy;
    for (var i = 0; i < centres.length - 1; i++) {
      final a = centres[i];
      final b = centres[i + 1];
      if (f >= a.dx && f <= b.dx) {
        final span = b.dx - a.dx;
        final t = span == 0 ? 0.0 : (f - a.dx) / span;
        return a.dy + (b.dy - a.dy) * t;
      }
    }
    return centres.last.dy;
  }

  // Active-position helpers (derived from elapsedMs) ---------------------------

  /// Index into [plan.segments] currently being spoken (clamped).
  int get activeSegmentIndex {
    final ms = elapsedMs.value;
    for (var i = 0; i < plan.segments.length; i++) {
      final s = plan.segments[i];
      if (ms < s.endMs + s.pauseAfterMs) return i;
    }
    return math.max(0, plan.segments.length - 1);
  }

  /// Index of the active word within [activeSegmentIndex]'s word list.
  int activeWordIndexIn(int segmentIndex) {
    final words = plan.segments[segmentIndex].words;
    final ms = elapsedMs.value;
    for (var i = 0; i < words.length; i++) {
      if (ms < words[i].endMs) return i;
    }
    return math.max(0, words.length - 1);
  }

  // Controls ------------------------------------------------------------------

  /// Start (or, from [reset], restart) the take with a fresh countdown.
  Future<void> start() async {
    _cancelTimers();
    elapsedMs.value = 0;
    livePitchHz.value = 0;
    livePitchTrace.clear();
    _liveLaneSmoothed = null;
    for (var i = 0; i < landed.length; i++) {
      landed[i] = false;
    }
    phase.value = RecordingPhase.countdown;

    var beat = 0;
    void showBeat() {
      countdownLabel.value = beat < 3 ? '${3 - beat}' : 'GO';
    }

    showBeat();
    _countdownTimer = Timer.periodic(_beat, (timer) {
      beat++;
      if (beat >= _countdownBeats) {
        timer.cancel();
        _beginCapture();
      } else {
        showBeat();
      }
    });
  }

  Future<void> _beginCapture() async {
    countdownLabel.value = '';
    phase.value = RecordingPhase.recording;

    _pitchSub = _pitch.pitchStream.listen(_onPitch);
    await _pitch.start(); // best-effort; timeline runs regardless.

    _watch = Stopwatch()..start();
    _ticker = Timer.periodic(const Duration(milliseconds: 16), (_) => _tick());
  }

  void _tick() {
    final ms = _watch?.elapsedMilliseconds ?? 0;
    elapsedMs.value = ms;
    // Sample the live pitch into the trace so the "YOU" line grows with time.
    // Smooth it toward the raw reading so the pointer glides instead of jumping.
    final hz = livePitchHz.value;
    if (hz > 0) {
      final lane = plan.delivery.pitch.normalise(hz);
      final prev = _liveLaneSmoothed;
      final smoothed =
          prev == null ? lane : prev + (lane - prev) * _pitchSmoothing;
      _liveLaneSmoothed = smoothed;
      livePitchTrace.add(Offset(progress, smoothed));
    }
    if (ms >= totalMs) {
      _complete();
    }
  }

  void _onPitch(double hz) {
    livePitchHz.value = hz;
    if (hz <= 0 || !isRecording) return;
    // Mark the currently-active note as landed if the pitch is close enough.
    final ms = elapsedMs.value;
    final t = totalMs == 0 ? 1 : totalMs;
    final frac = ms / t;
    for (var i = 0; i < notes.length; i++) {
      final n = notes[i];
      if (frac >= n.startFrac && frac < n.endFrac) {
        final semis = (12 * (math.log(hz / n.targetHz) / math.ln2)).abs();
        if (semis <= _landToleranceSemitones) landed[i] = true;
        break;
      }
    }
  }

  /// Restart the take from the beginning (fresh countdown + capture).
  Future<void> reset() async {
    await _stopAudio();
    await start();
  }

  /// Stop the take. Per the flow this fully resets to idle (Start reappears);
  /// a partial take cannot be continued.
  Future<void> stop() async {
    _cancelTimers();
    await _stopAudio();
    elapsedMs.value = 0;
    livePitchHz.value = 0;
    countdownLabel.value = '';
    phase.value = RecordingPhase.idle;
  }

  Future<void> _complete() async {
    _cancelTimers();
    elapsedMs.value = totalMs;
    takeFilePath = await _pitch.stop();
    // Hand the recording to the session so the Results step can upload it.
    _session.recordingPath = takeFilePath;
    await _pitchSub?.cancel();
    _pitchSub = null;
    phase.value = RecordingPhase.completed;
  }

  Future<void> _stopAudio() async {
    await _pitchSub?.cancel();
    _pitchSub = null;
    await _pitch.stop();
  }

  void _cancelTimers() {
    _ticker?.cancel();
    _ticker = null;
    _countdownTimer?.cancel();
    _countdownTimer = null;
    _watch?.stop();
    _watch = null;
  }

  @override
  void onClose() {
    _cancelTimers();
    _pitchSub?.cancel();
    _pitch.dispose();
    super.onClose();
  }
}

/// A single word's slot on the pitch track: normalised time span [0..1] and
/// target pitch lane [0..1].
class NoteSpec {
  const NoteSpec({
    required this.startFrac,
    required this.endFrac,
    required this.lane,
    required this.targetHz,
    required this.segmentId,
  });

  final double startFrac;
  final double endFrac;
  final double lane;
  final double targetHz;
  final int segmentId;
}
