/// Lifecycle of a recording take.
enum RecordingPhase {
  /// Not started — the big Start button is shown.
  idle,

  /// 3 · 2 · 1 · GO countdown before capture begins.
  countdown,

  /// Actively recording; playhead sweeps the pitch track.
  recording,

  /// The whole script was read to the end — Continue is available.
  completed,
}
